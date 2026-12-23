import 'dart:convert';
import 'dart:io';

import 'package:halkyone_taygete_server/src/generated/protocol.dart';
import 'package:halkyone_taygete_server/src/search/photon.dart';
import 'package:test/test.dart';

/// Photon's answer as its API documents it (`docs/api-v1.md` of v1.3.0,
/// read 29 Oct 2026): GeoJSON features, points `[lon, lat]`, their
/// properties GeocodeJSON's (`name`, `street`, `housenumber`, `city`,
/// `district`, `country`, `type`, …).
Map<String, Object?> photonAnswer(List<Map<String, Object?>> places) => {
  'type': 'FeatureCollection',
  'features': [
    for (final place in places)
      {
        'type': 'Feature',
        'geometry': {
          'type': 'Point',
          'coordinates': [place['lon'], place['lat']],
        },
        'properties': {
          for (final MapEntry(:key, :value) in place.entries)
            if (key != 'lat' && key != 'lon') key: value,
        },
      },
  ],
};

void main() {
  test('a place is its name, where it is and its kind', () {
    final places = placesOf(
      photonAnswer([
        {
          'lat': 52.5145,
          'lon': 13.3501,
          'name': 'Tiergarten',
          'osm_key': 'leisure',
          'osm_value': 'park',
          'type': 'other',
          'district': 'Tiergarten',
          'city': 'Berlin',
          'country': 'Germany',
        },
        {
          'lat': 52.52,
          'lon': 13.405,
          'name': 'Berlin',
          'type': 'city',
          'city': 'Berlin',
          'country': 'Germany',
        },
      ]),
    );

    // Serverpod's models have no equality of their own.
    expect(
      [for (final place in places) place.toJson()],
      [
        Place(
          name: 'Tiergarten',
          detail: 'Berlin, Germany',
          kind: 'other',
          lat: 52.5145,
          lon: 13.3501,
        ).toJson(),
        Place(
          name: 'Berlin',
          detail: 'Germany',
          kind: 'city',
          lat: 52.52,
          lon: 13.405,
        ).toJson(),
      ],
    );
  });

  test('an address without a name is its street and number', () {
    final [place] = placesOf(
      photonAnswer([
        {
          'lat': 48.137,
          'lon': 11.575,
          'type': 'house',
          'street': 'Marienplatz',
          'housenumber': '8',
          'city': 'München',
          'country': 'Deutschland',
        },
      ]),
    );

    expect(place.name, 'Marienplatz 8');
    expect(place.detail, 'München, Deutschland');
  });

  test('features without a point or a name, and answers without features, '
      'are no places', () {
    expect(
      placesOf({
        'features': [
          {
            'geometry': {
              'type': 'LineString',
              'coordinates': [
                [1, 2],
                [3, 4],
              ],
            },
            'properties': {'name': 'A line'},
          },
          {
            'geometry': {
              'type': 'Point',
              'coordinates': [1, 2],
            },
            'properties': {'type': 'house'},
          },
          'not a feature',
        ],
      }),
      isEmpty,
    );
    expect(placesOf(const {}), isEmpty);
  });

  test('HttpPhoton asks /api with the query, the point, the language and '
      'the limit, and fails on what is no answer', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final asked = <Uri>[];
    var status = HttpStatus.ok;
    server.listen((request) async {
      asked.add(request.uri);
      request.response
        ..statusCode = status
        ..write(jsonEncode(photonAnswer(const [])));
      await request.response.close();
    });
    addTearDown(server.close);
    final photon = HttpPhoton(Uri.parse('http://127.0.0.1:${server.port}/'));

    await photon.search(
      'Tempelhofer Feld',
      near: RoutePoint(lat: 52.47, lon: 13.4),
      language: 'de',
      limit: 8,
    );
    expect(asked.single.path, '/api');
    expect(asked.single.queryParameters, {
      'q': 'Tempelhofer Feld',
      'limit': '8',
      'lat': '52.47',
      'lon': '13.4',
      'lang': 'de',
    });

    status = HttpStatus.badRequest;
    await expectLater(
      photon.search('x', limit: 8),
      throwsA(isA<PhotonFailed>()),
    );
  });
}
