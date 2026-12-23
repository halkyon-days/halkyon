import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:http/http.dart' as http;

/// Finds places (ADR 0033, D32): by what people know, a city or district and
/// a name (`Lindau EDEKA`), not an address.
abstract interface class PlaceSearchGateway() {
  /// Whether it searches at all; false where the instance has no Photon or
  /// can't be asked, so that the picker says so.
  Future<bool> offered();

  /// The places [query] finds, those [near] first, named in [language].
  Future<List<TaskLocation>> search(
    String query, {
    LatLon? near,
    String? language,
  });

  /// What is around a point on the map.
  Future<PlacesAround> around(LatLon point, {String? language});
}

/// What is around a point on the map: the address that names a pin, null
/// where none is near, and the places to go to, nearest first.
final class const PlacesAround({
  final TaskLocation? spot,
  final List<TaskLocation> places = const [],
});

/// What a search leaves out: places of that kind beside the place itself
/// (`EDEKA` the car park, the charging station at `Lidl Lindau`).
const _beside = {'parking', 'parking_space', 'charging_station'};

/// The places in a Photon reply [json], those [_beside] left out; each
/// named by its own name, or for an address by its street.
List<TaskLocation> placesOfPhoton(Map<String, Object?> json) => [
  for (final feature in json['features'] as List<Object?>? ?? const [])
    if (feature case {
      'properties': final Map<String, Object?> properties,
      'geometry': {'coordinates': [final num lon, final num lat]},
    })
      if (!_beside.contains(properties['osm_value']))
        ?_place(properties, lat.toDouble(), lon.toDouble()),
];

TaskLocation? _place(Map<String, Object?> at, double lat, double lon) {
  final street = [
    at['street'],
    at['housenumber'],
  ].whereType<String>().join(' ');
  final name = at['name'] as String? ?? (street.isEmpty ? null : street);
  if (name == null) {
    return null;
  }
  return TaskLocation(
    name: name,
    lat: lat,
    lon: lon,
    address: {
      if (street != name) street,
      ?at['district'] as String?,
      ?at['city'] as String?,
    }.where((part) => part.isNotEmpty).join(', '),
    osmType: at['osm_type'] as String?,
    osmId: at['osm_id'] as int?,
    kind: at['osm_value'] as String?,
  );
}

/// komoot's public Photon, for debug builds that ask for it
/// (`--dart-define=MYRMEX_PUBLIC_PHOTON=true`) until Myrmex's instance searches:
/// what is typed goes to komoot, with no account and no personal data.
class PublicPhotonGateway() implements PlaceSearchGateway {
  final _client = http.Client();

  @override
  Future<bool> offered() async => true;

  Future<List<TaskLocation>> _get(Uri uri) async {
    // A browser sets its own User-Agent.
    final response = await _client.get(
      uri,
      headers: kIsWeb ? null : {'User-Agent': 'myrmex-debug/1.0'},
    );
    if (response.statusCode != 200) {
      debugPrint('Photon answered ${response.statusCode}');
      throw http.ClientException('Photon: ${response.statusCode}', uri);
    }
    return placesOfPhoton(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, Object?>,
    );
  }

  @override
  Future<List<TaskLocation>> search(
    String query, {
    LatLon? near,
    String? language,
  }) => _get(
    Uri.https('photon.komoot.io', '/api/', {
      'q': query,
      'limit': '10',
      if (_languages.contains(language)) 'lang': language,
      if (near case (:final lat, :final lon)) ...{
        'lat': '$lat',
        'lon': '$lon',
      },
    }),
  );

  @override
  Future<PlacesAround> around(LatLon point, {String? language}) async {
    Uri reverse(Map<String, Object> parameters) =>
        Uri.https('photon.komoot.io', '/reverse', {
          'lat': '${point.lat}',
          'lon': '${point.lon}',
          if (_languages.contains(language)) 'lang': language,
          ...parameters,
        });
    return PlacesAround(
      spot: (await _get(reverse({'limit': '1', 'radius': '0.1'}))).firstOrNull,
      places: {
        for (final place in await _get(
          reverse({
            'limit': '20',
            'radius': '0.5',
            'osm_tag': ['shop', 'amenity', 'tourism', 'leisure'],
          }),
        ))
          place.name: place,
      }.values.take(8).toList(),
    );
  }

  static const _languages = {'en', 'de'};
}
