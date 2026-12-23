import 'dart:convert';
import 'dart:io';

import 'package:halkyone_taygete_server/src/generated/protocol.dart';

/// Finds places for a query (ADR 0030, D50): the instance's Photon, or a
/// fake in tests. Answers Photon's GeoJSON, else throws [PhotonFailed].
abstract interface class PlaceFinder {
  Future<Map<String, Object?>> search(
    String query, {
    RoutePoint? near,
    String? language,
    required int limit,
  });
}

/// Photon didn't answer, or not with GeoJSON.
final class const PhotonFailed(final String reason) implements Exception {
  @override
  String toString() => 'PhotonFailed: $reason';
}

/// Photon (v1.3.0) at [address], asked over plain HTTP on the network it
/// shares with Taygete's server alone: `/api` with the query, the point its
/// results are nearest to first, the language of their names.
class HttpPhoton(final Uri address) implements PlaceFinder {
  static const _timeout = Duration(seconds: 10);

  @override
  Future<Map<String, Object?>> search(
    String query, {
    RoutePoint? near,
    String? language,
    required int limit,
  }) async {
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final uri = address
          .resolve('api')
          .replace(
            queryParameters: {
              'q': query,
              'limit': '$limit',
              if (near != null) ...{
                'lat': '${near.lat}',
                'lon': '${near.lon}',
              },
              'lang': ?language,
            },
          );
      final HttpClientResponse response;
      final String body;
      try {
        response = await (await client.getUrl(uri)).close().timeout(_timeout);
        body = await utf8.decodeStream(response).timeout(_timeout);
      } on Object catch (error) {
        throw PhotonFailed(error.runtimeType.toString());
      }
      if (response.statusCode != HttpStatus.ok) {
        throw PhotonFailed('HTTP ${response.statusCode}');
      }
      try {
        return jsonDecode(body) as Map<String, Object?>;
      } on Object {
        throw const PhotonFailed('no GeoJSON');
      }
    } finally {
      client.close(force: true);
    }
  }
}

/// The places in Photon's [geoJson], in its order: each feature a point
/// with a name, or a street (with its number) for an address; the rest
/// left out.
List<Place> placesOf(Map<String, Object?> geoJson) => [
  for (final feature in switch (geoJson['features']) {
    final List<Object?> features => features,
    _ => const <Object?>[],
  })
    if (feature case {
      'geometry': {
        'type': 'Point',
        'coordinates': [final num lon, final num lat, ...],
      },
      'properties': final Map<String, Object?> properties,
    })
      ?_placeOf(properties, lat.toDouble(), lon.toDouble()),
];

Place? _placeOf(Map<String, Object?> properties, double lat, double lon) {
  String? text(String key) => switch (properties[key]) {
    final String value when value.trim().isNotEmpty => value.trim(),
    _ => null,
  };
  final street = switch ((text('street'), text('housenumber'))) {
    (final street?, final number?) => '$street $number',
    (final street?, null) => street,
    _ => null,
  };
  final name = text('name') ?? street;
  if (name == null) {
    return null;
  }
  final town = text('city') ?? text('district') ?? text('county');
  final detail = <String>[
    if (street != null && street != name) street,
    if (town != null && town != name) town,
    if (text('country') case final country? when country != name) country,
  ];
  return Place(
    name: name,
    detail: detail.isEmpty ? null : detail.join(', '),
    kind: text('type') ?? 'other',
    lat: lat,
    lon: lon,
  );
}
