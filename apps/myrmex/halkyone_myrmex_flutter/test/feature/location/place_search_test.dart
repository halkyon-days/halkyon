import 'package:halkyone_myrmex_client/halkyone_myrmex_client.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/place_search_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/serverpod_place_search_gateway.dart';
import 'package:test/test.dart';

Future<Nearby> _nearby(PlacePoint at, String? language) async =>
    Nearby(places: const []);

/// Replies as Photon's (ADR 0033, D32).
void main() {
  test("the instance's places keep their address and object", () async {
    final gateway = InstancePlaceSearch(
      asked: () async => true,
      find: (query, near, language) async {
        expect((query, near?.lat, language), ('Lindau EDEKA', 47.5, 'de'));
        return [
          Place(
            name: 'EDEKA',
            detail: 'Ludwig-Kick-Straße 1, Lindau',
            kind: 'house',
            osmType: 'N',
            osmId: 7,
            lat: 47.55,
            lon: 9.7,
          ),
        ];
      },
      nearby: _nearby,
    );
    final [place] = await gateway.search(
      'Lindau EDEKA',
      near: (lat: 47.5, lon: 9.7),
      language: 'de',
    );
    expect(place.address, 'Ludwig-Kick-Straße 1, Lindau');
    expect((place.lat, place.lon), (47.55, 9.7));
    expect((place.osmType, place.osmId), ('N', 7));
  });

  test('a place without a detail has no address', () async {
    final gateway = InstancePlaceSearch(
      asked: () async => true,
      find: (_, _, _) async => [
        Place(name: 'Lindau', kind: 'city', lat: 47.55, lon: 9.7),
      ],
      nearby: _nearby,
    );
    final [place] = await gateway.search('Lindau');
    expect(place.address, '');
  });

  test("an instance that can't be asked offers no search", () async {
    final gateway = InstancePlaceSearch(
      asked: () async => throw Exception('offline'),
      find: (_, _, _) async => const [],
      nearby: _nearby,
    );
    expect(await gateway.offered(), isFalse);
  });

  test('a refusal reaches the picker, which says the search failed', () {
    final gateway = InstancePlaceSearch(
      asked: () async => true,
      find: (_, _, _) async => throw SearchRefused(reason: 'unreachable'),
      nearby: _nearby,
    );
    expect(gateway.search('Lindau'), throwsA(isA<SearchRefused>()));
  });

  test('what is around a point keeps the address and the places', () async {
    final gateway = InstancePlaceSearch(
      asked: () async => true,
      find: (_, _, _) async => const [],
      nearby: (at, language) async {
        expect((at.lat, at.lon, language), (47.5, 9.7, 'de'));
        return Nearby(
          spot: Place(
            name: 'Danziger Weg 4',
            detail: 'Lindau',
            kind: 'house',
            lat: 47.5,
            lon: 9.7,
          ),
          places: [
            Place(name: 'Schwarz', kind: 'house', lat: 47.51, lon: 9.71),
          ],
        );
      },
    );
    final around = await gateway.around(
      (lat: 47.5, lon: 9.7),
      language: 'de',
    );
    expect(around.spot?.name, 'Danziger Weg 4');
    expect(around.spot?.address, 'Lindau');
    expect(around.places.single.name, 'Schwarz');
  });

  test('nothing around a point leaves the pin unnamed', () async {
    final gateway = InstancePlaceSearch(
      asked: () async => true,
      find: (_, _, _) async => const [],
      nearby: _nearby,
    );
    final around = await gateway.around((lat: 47.5, lon: 9.7));
    expect(around.spot, isNull);
    expect(around.places, isEmpty);
  });

  Map<String, Object?> feature(
    Map<String, Object?> properties, {
    List<num> at = const [9.70, 47.55],
  }) => {
    'geometry': {'coordinates': at},
    'properties': properties,
  };

  test('a place: its name, then street, district and city', () {
    final [place] = placesOfPhoton({
      'features': [
        feature({
          'name': 'EDEKA',
          'street': 'Ludwig-Kick-Straße',
          'housenumber': '1',
          'district': 'Aeschach',
          'city': 'Lindau (Bodensee)',
          'osm_type': 'W',
          'osm_id': 42,
          'osm_value': 'supermarket',
        }),
      ],
    });
    expect(place.name, 'EDEKA');
    expect(place.address, 'Ludwig-Kick-Straße 1, Aeschach, Lindau (Bodensee)');
    expect(place.lat, 47.55);
    expect(place.lon, 9.70);
    expect(place.osmType, 'W');
    expect(place.osmId, 42);
  });

  test('a car park and a charging station named after it are left out', () {
    expect(
      placesOfPhoton({
        'features': [
          feature({'name': 'EDEKA', 'osm_value': 'parking'}),
          feature({'name': 'Lidl Lindau', 'osm_value': 'charging_station'}),
          feature({'name': 'EDEKA', 'osm_value': 'supermarket'}),
        ],
      }),
      hasLength(1),
    );
  });

  test('an address is named by its street, not said twice', () {
    final [place] = placesOfPhoton({
      'features': [
        feature({
          'street': 'Orlandostraße',
          'housenumber': '5',
          'city': 'München',
        }),
      ],
    });
    expect(place.name, 'Orlandostraße 5');
    expect(place.address, 'München');
  });

  test('a feature without a name or a street is left out', () {
    expect(
      placesOfPhoton({
        'features': [
          feature({'city': 'München'}),
        ],
      }),
      isEmpty,
    );
  });

  test('no features: nothing', () {
    expect(placesOfPhoton(const {}), isEmpty);
  });
}
