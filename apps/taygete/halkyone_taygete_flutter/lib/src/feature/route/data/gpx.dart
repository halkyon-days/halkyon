import 'dart:math';

import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_analysis.dart'
    show climbThresholdMetres;
import 'package:latlong2/latlong.dart';
import 'package:xml/xml.dart';

/// What a GPX file holds of a route (ADR 0030, D45): its name, its way's
/// points with their elevations where it has them, and the waypoints it was
/// planned through where it says (Taygete's own files, a route's `rtept`).
final class const GpxRoute({
  required final String name,
  required final List<LatLng> points,
  final List<double> elevations = const [],
  final List<LatLng> waypoints = const [],
});

/// A route as GPX 1.1 (D45), for CoMaps or anything that reads it: its way
/// as a track with the elevations, its waypoints as `wpt` of the type
/// `waypoint` and its turns as `wpt` of the type `turn`, each named by
/// [turnName] (null: left out).
String gpxOf(
  RouteContent route, {
  required String? Function(TurnHint) turnName,
}) {
  final planned = route.planned;
  final builder = XmlBuilder()
    ..processing('xml', 'version="1.0" encoding="UTF-8"');
  void point(
    String tag,
    LatLng at, {
    double? elevation,
    String? name,
    String? type,
  }) {
    builder.element(
      tag,
      attributes: {
        'lat': at.latitude.toStringAsFixed(6),
        'lon': at.longitude.toStringAsFixed(6),
      },
      nest: () {
        if (elevation != null) {
          builder.element('ele', nest: elevation.toStringAsFixed(1));
        }
        if (name != null) {
          builder.element('name', nest: name);
        }
        if (type != null) {
          builder.element('type', nest: type);
        }
      },
    );
  }

  builder.element(
    'gpx',
    attributes: {
      'version': '1.1',
      'creator': 'Taygete',
      'xmlns': 'http://www.topografix.com/GPX/1/1',
    },
    nest: () {
      builder.element(
        'metadata',
        nest: () => builder.element('name', nest: route.name),
      );
      for (final (index, waypoint) in route.waypoints.indexed) {
        point('wpt', waypoint, name: '${index + 1}', type: 'waypoint');
      }
      if (planned != null) {
        for (final hint in planned.hints) {
          final name = turnName(hint);
          if (name != null && hint.index < planned.points.length) {
            point('wpt', planned.points[hint.index], name: name, type: 'turn');
          }
        }
      }
      builder.element(
        'trk',
        nest: () {
          builder
            ..element('name', nest: route.name)
            ..element(
              'trkseg',
              nest: () {
                final points = planned?.points ?? route.waypoints;
                for (final (index, at) in points.indexed) {
                  point(
                    'trkpt',
                    at,
                    elevation: planned?.elevations.elementAtOrNull(index),
                  );
                }
              },
            );
        },
      );
    },
  );
  return builder.buildDocument().toXmlString(pretty: true);
}

/// The route in [text], a GPX file of any version: the way of its first
/// track (its segments joined), else of its first route; the waypoints of
/// Taygete's own (`wpt` of the type `waypoint`), else a route's points where
/// a track is the way. Null where [text] isn't GPX or has no way of two
/// points or more; [fallbackName] names one without a name.
GpxRoute? readGpx(String text, {required String fallbackName}) {
  final XmlDocument document;
  try {
    document = XmlDocument.parse(text);
  } on XmlException {
    return null;
  }
  final gpx = document.rootElement;
  if (gpx.localName != 'gpx') {
    return null;
  }
  Iterable<XmlElement> all(XmlElement parent, String name) =>
      parent.childElements.where((child) => child.localName == name);
  String? textOf(XmlElement parent, String name) =>
      all(parent, name).firstOrNull?.innerText.trim();
  LatLng? at(XmlElement element) {
    final lat = double.tryParse(element.getAttribute('lat') ?? '');
    final lon = double.tryParse(element.getAttribute('lon') ?? '');
    if (lat == null || lon == null || lat.abs() > 90 || lon.abs() > 180) {
      return null;
    }
    return LatLng(lat, lon);
  }

  final track = all(gpx, 'trk').firstOrNull;
  final route = all(gpx, 'rte').firstOrNull;
  final wayPoints = [
    if (track != null)
      for (final segment in all(track, 'trkseg')) ...all(segment, 'trkpt')
    else if (route != null)
      ...all(route, 'rtept'),
  ];
  final points = <LatLng>[];
  final elevations = <double>[];
  var everyElevation = true;
  for (final element in wayPoints) {
    final point = at(element);
    if (point == null) {
      continue;
    }
    points.add(point);
    final elevation = double.tryParse(textOf(element, 'ele') ?? '');
    if (elevation == null) {
      everyElevation = false;
    } else {
      elevations.add(elevation);
    }
  }
  if (points.length < 2) {
    return null;
  }
  final ours = [
    for (final element in all(gpx, 'wpt'))
      if (textOf(element, 'type') == 'waypoint') ?at(element),
  ];
  final metadata = all(gpx, 'metadata').firstOrNull;
  final name = [
    if (metadata != null) textOf(metadata, 'name'),
    if (track != null) textOf(track, 'name'),
    if (route != null) textOf(route, 'name'),
  ].nonNulls.where((name) => name.isNotEmpty).firstOrNull;
  return GpxRoute(
    name: name ?? fallbackName,
    points: points,
    elevations: everyElevation ? elevations : const [],
    waypoints: ours.length > 1
        ? ours
        : track != null && route != null
        ? [for (final element in all(route, 'rtept')) ?at(element)]
        : const [],
  );
}

/// How many waypoints the instance plans through at most (D44).
const maxWaypoints = 50;

/// [gpx] as a route kept as drawn (D45): its way the file's, its distance
/// and climb worked out here, no turns told; its waypoints the file's, else
/// the way's ends.
RouteContent drawnRoute(GpxRoute gpx, RouteProfile profile) {
  const distance = Distance();
  var metres = 0.0;
  for (var i = 1; i < gpx.points.length; i++) {
    metres += distance.as(LengthUnit.Meter, gpx.points[i - 1], gpx.points[i]);
  }
  return RouteContent(
    name: gpx.name,
    profile: profile,
    waypoints: gpx.waypoints.length > 1 && gpx.waypoints.length <= maxWaypoints
        ? gpx.waypoints
        : [gpx.points.first, gpx.points.last],
    planned: RouteGeometry(
      points: gpx.points,
      elevations: gpx.elevations,
      distanceMetres: metres.round(),
      ascentMetres: _climb(gpx.elevations),
      descentMetres: _climb([...gpx.elevations.reversed]),
    ),
  );
}

/// [gpx] as a route the instance plans along the paths (D45): through the
/// file's waypoints, else through points of its way spread along it (at most
/// [maxWaypoints], none closer than a kilometre but the ends).
RouteContent snappedRoute(GpxRoute gpx, RouteProfile profile) => RouteContent(
  name: gpx.name,
  profile: profile,
  waypoints: gpx.waypoints.length > 1 && gpx.waypoints.length <= maxWaypoints
      ? gpx.waypoints
      : _spread(gpx.points),
);

List<LatLng> _spread(List<LatLng> points) {
  const distance = Distance();
  final along = <double>[0];
  for (var i = 1; i < points.length; i++) {
    along.add(
      along.last + distance.as(LengthUnit.Meter, points[i - 1], points[i]),
    );
  }
  final step = max<double>(1000, along.last / (maxWaypoints - 1));
  final chosen = <LatLng>[points.first];
  var next = step;
  for (var i = 1; i < points.length - 1; i++) {
    if (along[i] >= next && along.last - along[i] >= step / 2) {
      chosen.add(points[i]);
      next = along[i] + step;
    }
  }
  return chosen..add(points.last);
}

/// The climbs above [climbThresholdMetres] along [elevations], added up, as
/// a recorded workout's are.
int _climb(List<double> elevations) {
  if (elevations.isEmpty) {
    return 0;
  }
  var reference = elevations.first;
  var gain = 0.0;
  for (final elevation in elevations.skip(1)) {
    if (elevation > reference + climbThresholdMetres) {
      gain += elevation - reference;
      reference = elevation;
    } else if (elevation < reference - climbThresholdMetres) {
      reference = elevation;
    }
  }
  return gain.round();
}
