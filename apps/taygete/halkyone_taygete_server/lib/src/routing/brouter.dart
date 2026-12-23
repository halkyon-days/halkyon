import 'dart:convert';
import 'dart:io';

import 'package:halkyone_taygete_server/src/generated/protocol.dart';

/// BRouter's name for each of Taygete's profiles (ADR 0030, D44): its own
/// files, and `halkyon-run`, Taygete's, which the sidecar's profiles hold.
String brouterProfileOf(RouteProfile profile) => switch (profile) {
  RouteProfile.run => 'halkyon-run',
  RouteProfile.hike => 'hiking-mountain',
  RouteProfile.roadBike => 'fastbike',
  RouteProfile.trekkingBike => 'trekking',
  RouteProfile.gravel => 'gravel',
  RouteProfile.mtb => 'mtb',
};

/// BRouter found no route: outside the segments it holds, or no way.
class NoRoute() implements Exception;

/// BRouter didn't answer, or answered nothing it reads.
class BRouterFailed(final String message) implements Exception {
  @override
  String toString() => 'BRouterFailed: $message';
}

/// The router (ADR 0030, D11, D44): the instance's BRouter.
abstract interface class RoutePlanner() {
  /// The route through [waypoints] for [profile], as BRouter's GeoJSON.
  /// Throws [NoRoute] where there is none, [BRouterFailed] where it didn't
  /// answer.
  Future<Map<String, Object?>> route(
    List<RoutePoint> waypoints,
    RouteProfile profile,
  );
}

/// [RoutePlanner] on BRouter's HTTP server at [address] (`http://brouter:17777/`),
/// which only the server reaches; what it is asked is never logged.
class HttpBRouter(final Uri address) implements RoutePlanner {
  /// How long a route may take: a long one across a country takes seconds.
  static const _timeout = Duration(seconds: 30);

  @override
  Future<Map<String, Object?>> route(
    List<RoutePoint> waypoints,
    RouteProfile profile,
  ) async {
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final uri = address
          .resolve('brouter')
          .replace(
            queryParameters: {
              'lonlats': [
                for (final point in waypoints) '${point.lon},${point.lat}',
              ].join('|'),
              'profile': brouterProfileOf(profile),
              'alternativeidx': '0',
              'format': 'geojson',
              // Locus' turn hints: exits told apart from keeping left or right.
              'timode': '2',
            },
          );
      final HttpClientResponse response;
      final String body;
      try {
        response = await (await client.getUrl(uri)).close().timeout(_timeout);
        body = await utf8.decodeStream(response).timeout(_timeout);
      } on Object catch (error) {
        throw BRouterFailed(error.runtimeType.toString());
      }
      // BRouter answers a route it can't find with an error and a message.
      if (response.statusCode != HttpStatus.ok) {
        throw NoRoute();
      }
      try {
        return jsonDecode(body) as Map<String, Object?>;
      } on Object {
        throw BRouterFailed('no GeoJSON');
      }
    } finally {
      client.close(force: true);
    }
  }
}

/// The climb that counts, as a workout's (D24): GPS's or the elevation
/// model's noise is a few metres.
const _climbThreshold = 3;

/// The route [geojson] holds, as [HttpBRouter] answers it: BRouter's one
/// feature, its coordinates `[lon, lat, elevation]`, its `voicehints`
/// `[index, command, exit, metres to the next, angle]`, and its `messages`,
/// a table of stretches whose first row names the columns (`Distance`,
/// `WayTags`). Numbers in its properties come as strings.
PlannedRoute plannedRouteOf(Map<String, Object?> geojson) {
  final feature = switch (geojson['features']) {
    [final Map<String, Object?> feature, ...] => feature,
    _ => throw BRouterFailed('no feature'),
  };
  final properties = feature['properties'] as Map<String, Object?>? ?? {};
  final coordinates = switch (feature['geometry']) {
    {'coordinates': final List<Object?> coordinates} => coordinates,
    _ => throw BRouterFailed('no coordinates'),
  };
  final points = <RoutePoint>[];
  final elevations = <double>[];
  var anyElevation = false;
  for (final coordinate in coordinates) {
    if (coordinate case [final num lon, final num lat, ...final rest]) {
      points.add(RoutePoint(lat: lat.toDouble(), lon: lon.toDouble()));
      final elevation = switch (rest) {
        [final num elevation, ...] => elevation.toDouble(),
        _ => null,
      };
      anyElevation |= elevation != null;
      elevations.add(elevation ?? elevations.lastOrNull ?? double.nan);
    }
  }
  if (points.length < 2) {
    throw BRouterFailed('no route');
  }
  // A start without an elevation takes the first known.
  final known = elevations.firstWhere((e) => !e.isNaN, orElse: () => 0);
  final filled = [
    for (final e in elevations)
      if (e.isNaN) known else e,
  ];
  final (ascent, descent) = _climbs(filled);
  return PlannedRoute(
    points: points,
    elevations: anyElevation ? filled : const [],
    distanceMetres: _int(properties['track-length']) ?? 0,
    ascentMetres: anyElevation ? ascent : 0,
    descentMetres: anyElevation ? descent : 0,
    hints: [
      for (final hint in properties['voicehints'] as List<Object?>? ?? [])
        if (hint case [
          final Object index,
          final Object command,
          final Object exit,
          final Object metres,
          final Object angle,
          ...,
        ])
          if ((
                _int(index),
                _int(command),
                _int(exit),
                _int(metres),
                _int(angle),
              )
              case (
                final index?,
                final command?,
                final exit?,
                final metres?,
                final angle?,
              )
              when index >= 0 && index < points.length)
            RouteHint(
              index: index,
              command: command,
              exit: exit,
              metres: metres,
              angle: angle,
            ),
    ],
    stretches: _stretches(properties['messages']),
  );
}

/// The climbs and descents above [_climbThreshold], each added up.
(int, int) _climbs(List<double> elevations) {
  if (elevations.isEmpty) {
    return (0, 0);
  }
  var reference = elevations.first;
  var (up, down) = (0.0, 0.0);
  for (final elevation in elevations.skip(1)) {
    if (elevation > reference + _climbThreshold) {
      up += elevation - reference;
      reference = elevation;
    } else if (elevation < reference - _climbThreshold) {
      down += reference - elevation;
      reference = elevation;
    }
  }
  return (up.round(), down.round());
}

/// The stretches of BRouter's messages: each row's length and way's tags,
/// rows of the same surface and highway joined.
List<RouteStretch> _stretches(Object? messages) {
  if (messages is! List<Object?> || messages.isEmpty) {
    return const [];
  }
  final header = messages.first;
  if (header is! List<Object?>) {
    return const [];
  }
  final (distance, tags) = (
    header.indexOf('Distance'),
    header.indexOf('WayTags'),
  );
  if (distance < 0 || tags < 0) {
    return const [];
  }
  final stretches = <RouteStretch>[];
  for (final row in messages.skip(1)) {
    if (row is! List<Object?> ||
        row.length <= (distance > tags ? distance : tags)) {
      continue;
    }
    final metres = _int(row[distance]);
    if (metres == null || metres <= 0) {
      continue;
    }
    final way = {
      for (final tag in '${row[tags]}'.split(' '))
        if (tag.split('=') case [final key, final value]) key: value,
    };
    final (surface, highway) = (way['surface'], way['highway']);
    final last = stretches.lastOrNull;
    if (last != null && last.surface == surface && last.highway == highway) {
      stretches[stretches.length - 1] = last.copyWith(
        metres: last.metres + metres,
      );
    } else {
      stretches.add(
        RouteStretch(metres: metres, surface: surface, highway: highway),
      );
    }
  }
  return stretches;
}

int? _int(Object? value) => switch (value) {
  final int value => value,
  final num value => value.round(),
  final String value => num.tryParse(value)?.round(),
  _ => null,
};
