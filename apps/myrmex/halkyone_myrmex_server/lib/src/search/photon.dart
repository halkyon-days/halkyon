import 'dart:convert';
import 'dart:io';

import 'package:halkyone_myrmex_server/src/generated/protocol.dart';

/// Finds places for a query (ADR 0033, D32): the instance's Photon, or a
/// fake in tests. Answers Photon's GeoJSON, else throws [PhotonFailed].
abstract interface class PlaceFinder {
  Future<Map<String, Object?>> search(
    String query, {
    PlacePoint? near,
    String? language,
    required int limit,
  });

  /// What is around [at], within [radiusKm], nearest first; of the
  /// OpenStreetMap keys [tags] alone, if given.
  Future<Map<String, Object?>> around(
    PlacePoint at, {
    required double radiusKm,
    Set<String> tags = const {},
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
/// shares with Todo's server alone: `/api` with the query, the point its
/// results are nearest to first, the language of their names; `/reverse`
/// for what is around a point.
class HttpPhoton(final Uri address) implements PlaceFinder {
  static const _timeout = Duration(seconds: 10);

  @override
  Future<Map<String, Object?>> search(
    String query, {
    PlacePoint? near,
    String? language,
    required int limit,
  }) => _get('api', {
    'q': query,
    'limit': '$limit',
    if (near != null) ...{'lat': '${near.lat}', 'lon': '${near.lon}'},
    'lang': ?language,
  });

  @override
  Future<Map<String, Object?>> around(
    PlacePoint at, {
    required double radiusKm,
    Set<String> tags = const {},
    String? language,
    required int limit,
  }) => _get('reverse', {
    'lat': '${at.lat}',
    'lon': '${at.lon}',
    'radius': '$radiusKm',
    'limit': '$limit',
    if (tags.isNotEmpty) 'osm_tag': tags.toList(),
    'lang': ?language,
  });

  Future<Map<String, Object?>> _get(
    String path,
    Map<String, Object?> parameters,
  ) async {
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final uri = address.resolve(path).replace(queryParameters: parameters);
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

/// What OpenStreetMap calls what is no place to go, however a shop's car park
/// or charger is named: searching for `EDEKA` should find the shop.
const _noDestination = {
  'charging_station',
  'parking',
  'parking_entrance',
  'parking_space',
};

/// What a list of the places around a point leaves out besides: found by
/// name it may be meant, but nobody goes there as a place around them.
const _noNeighbour = {
  'atm',
  'bench',
  'bicycle_parking',
  'post_box',
  'recycling',
  'toilets',
  'vending_machine',
  'waste_basket',
};

/// The places around a point in Photon's [geoJson]: each name once, what
/// nobody goes to left out.
List<Place> neighboursOf(Map<String, Object?> geoJson) {
  final names = <String>{};
  return [
    for (final place in placesOf(geoJson))
      if (!_noNeighbour.contains(place.osmValue) && names.add(place.name))
        place,
  ];
}

/// The places in Photon's [geoJson], in its order: each feature a point
/// with a name, or a street (with its number) for an address; what is no
/// place to go and the rest left out.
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
  final osmValue = text('osm_value');
  if (name == null || _noDestination.contains(osmValue)) {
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
    osmValue: osmValue,
    osmType: text('osm_type'),
    osmId: switch (properties['osm_id']) {
      final num id => id.toInt(),
      _ => null,
    },
    street: text('street'),
    housenumber: text('housenumber'),
    district: text('district'),
    city: text('city'),
    lat: lat,
    lon: lon,
  );
}
