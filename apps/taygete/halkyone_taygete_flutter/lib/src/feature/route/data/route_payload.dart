import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:latlong2/latlong.dart';

/// The schema of a route's payload this app writes and reads.
const routeSchemaVersion = 1;

/// [content] as its row's payload, before sealing (ADR 0030, D44): JSON,
/// the points' latitudes and longitudes in micro-degrees and their
/// elevations in decimetres, each as differences from the one before, and
/// gzipped, since a planned route has thousands of points and sealed bytes
/// compress no more.
ByteData encodeRoute(RouteContent content) => ByteData.sublistView(
  Uint8List.fromList(
    GZipCodec(level: 9).encode(utf8.encode(jsonEncode(_routeJson(content)))),
  ),
);

/// [content] as an archive's record (ADR 0075, D3): [encodeRoute]'s JSON,
/// not gzipped, as the archive is a ZIP file itself.
ByteData encodeRouteRecord(RouteContent content) => ByteData.sublistView(
  Uint8List.fromList(utf8.encode(jsonEncode(_routeJson(content)))),
);

Map<String, Object?> _routeJson(RouteContent content) {
  final json = {
    'schemaVersion': routeSchemaVersion,
    'name': content.name,
    'activity': ?content.activity?.name,
    'profile': content.profile.name,
    'waypoints': _pointsJson(content.waypoints),
    if (content.planned case final planned?)
      'planned': {
        ..._pointsJson(planned.points),
        'ele': _differences([
          for (final metres in planned.elevations) (metres * 10).round(),
        ]),
        'distance': planned.distanceMetres,
        'ascent': planned.ascentMetres,
        'descent': planned.descentMetres,
        'hints': [
          for (final hint in planned.hints)
            {
              'index': hint.index,
              'kind': hint.kind.name,
              if (hint.exit != 0) 'exit': hint.exit,
              'metres': hint.metres,
              if (hint.angle != 0) 'angle': hint.angle,
            },
        ],
        'stretches': [
          for (final stretch in planned.stretches)
            {
              'metres': stretch.metres,
              'surface': ?stretch.surface,
              'highway': ?stretch.highway,
            },
        ],
      },
  };
  return json;
}

/// The route [payload] holds, opened; null for a blank one (a row being
/// deleted), one of a newer schema, or one it can't read. A profile it
/// doesn't know is the activity's; a turn it doesn't know is left out.
RouteContent? decodeRoute(ByteData payload) {
  if (payload.lengthInBytes == 0) {
    return null;
  }
  return _routeOf(
    () => utf8.decode(GZipCodec().decode(Uint8List.sublistView(payload))),
  );
}

/// The route an archive's record holds ([encodeRouteRecord]),
/// read as [decodeRoute] reads a row's.
RouteContent? decodeRouteRecord(ByteData payload) =>
    _routeOf(() => utf8.decode(Uint8List.sublistView(payload)));

RouteContent? _routeOf(String Function() text) {
  try {
    final json = jsonDecode(text()) as Map<String, Object?>;
    final version = json['schemaVersion']! as int;
    if (version > routeSchemaVersion) {
      log('A route of schema $version skipped', name: 'Routes');
      return null;
    }
    final activity = Activity.values.asNameMap()[json['activity']];
    return RouteContent(
      name: json['name']! as String,
      activity: activity,
      profile:
          RouteProfile.values.asNameMap()[json['profile']] ??
          RouteProfile.of(activity),
      waypoints: _pointsOf(json['waypoints']! as Map<String, Object?>),
      planned: switch (json['planned']) {
        final Map<String, Object?> planned => _plannedOf(planned),
        _ => null,
      },
    );
  } on Object catch (error) {
    log('A route not read: ${error.runtimeType}', name: 'Routes');
    return null;
  }
}

RouteGeometry _plannedOf(Map<String, Object?> json) => RouteGeometry(
  points: _pointsOf(json),
  elevations: [
    for (final decimetres in _sums((json['ele']! as List).cast<int>()))
      decimetres / 10,
  ],
  distanceMetres: json['distance']! as int,
  ascentMetres: json['ascent'] as int? ?? 0,
  descentMetres: json['descent'] as int? ?? 0,
  hints: [
    for (final hint in json['hints'] as List<Object?>? ?? const [])
      if (hint
          case final Map<String, Object?> json &&
              {
                'index': final int index,
                'kind': final String name,
                'metres': final int metres,
              })
        if (TurnKind.values.asNameMap()[name] case final kind?)
          TurnHint(
            index: index,
            kind: kind,
            exit: json['exit'] as int? ?? 0,
            metres: metres,
            angle: json['angle'] as int? ?? 0,
          ),
  ],
  stretches: [
    for (final stretch in json['stretches'] as List<Object?>? ?? const [])
      if (stretch
          case final Map<String, Object?> json && {'metres': final int metres})
        RouteStretch(
          metres: metres,
          surface: json['surface'] as String?,
          highway: json['highway'] as String?,
        ),
  ],
);

Map<String, Object?> _pointsJson(List<LatLng> points) => {
  'lat': _differences([
    for (final point in points) (point.latitude * 1e6).round(),
  ]),
  'lon': _differences([
    for (final point in points) (point.longitude * 1e6).round(),
  ]),
};

List<LatLng> _pointsOf(Map<String, Object?> json) {
  final lats = _sums((json['lat']! as List).cast<int>());
  final lons = _sums((json['lon']! as List).cast<int>());
  return [
    for (var i = 0; i < lats.length && i < lons.length; i++)
      LatLng(lats[i] / 1e6, lons[i] / 1e6),
  ];
}

/// Each value as its difference from the one before; the first as it is.
List<int> _differences(List<int> values) => [
  for (var i = 0; i < values.length; i++)
    values[i] - (i == 0 ? 0 : values[i - 1]),
];

/// [_differences] undone.
List<int> _sums(List<int> differences) {
  var last = 0;
  return [for (final difference in differences) last += difference];
}
