import 'package:clock/clock.dart';
import 'package:halkyone_taygete_server/src/generated/protocol.dart';
import 'package:halkyone_taygete_server/src/search/photon.dart';
import 'package:halkyone_taygete_server/src/search/place_search.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import '../../unit/search/photon_test.dart' show photonAnswer;
import '../test_tools/serverpod_test_tools.dart';

/// Photon as the tests want it: what it answers, and what it was asked.
class _FakePhoton implements PlaceFinder {
  final asked = <({String query, RoutePoint? near, String? language})>[];
  bool failing = false;

  @override
  Future<Map<String, Object?>> search(
    String query, {
    RoutePoint? near,
    String? language,
    required int limit,
  }) async {
    asked.add((query: query, near: near, language: language));
    if (failing) {
      throw const PhotonFailed('down');
    }
    return photonAnswer([
      {
        'lat': 52.47,
        'lon': 13.4,
        'name': 'Tempelhofer Feld',
        'type': 'other',
        'city': 'Berlin',
        'country': 'Germany',
      },
    ]);
  }
}

Matcher _refused(String reason) =>
    throwsA(isA<SearchRefused>().having((r) => r.reason, 'reason', reason));

/// Places found by the instance's Photon (ADR 0030, D50): for the people
/// signed in, where the instance has one, within a limit a minute.
void main() {
  withServerpod('Searching for places', (sessionBuilder, endpoints) {
    late _FakePhoton photon;
    final alice = sessionBuilder.copyWith(
      authentication: AuthenticationOverride.authenticationInfo(
        const Uuid().v7(),
        {},
      ),
    );
    final bob = sessionBuilder.copyWith(
      authentication: AuthenticationOverride.authenticationInfo(
        const Uuid().v7(),
        {},
      ),
    );

    void useSearch(PlaceSearch search) =>
        PlaceSearch.use(sessionBuilder.build().serverpod, search);

    setUp(() {
      photon = _FakePhoton();
      useSearch(PlaceSearch(finder: photon));
    });

    test('finds places for someone signed in, nearest the map first, in '
        'their language', () async {
      expect(await endpoints.search.offered(alice), isTrue);
      final places = await endpoints.search.places(
        alice,
        '  Tempelhof ',
        near: RoutePoint(lat: 52.5, lon: 13.4),
        language: 'de',
      );

      expect(places.single.name, 'Tempelhofer Feld');
      expect(places.single.detail, 'Berlin, Germany');
      final asked = photon.asked.single;
      expect(asked.query, 'Tempelhof');
      expect(asked.near?.lat, 52.5);
      expect(asked.language, 'de');
    });

    test('a language Photon has no names in asks for none', () async {
      await endpoints.search.places(alice, 'Paris', language: 'fr');
      expect(photon.asked.single.language, isNull);
    });

    test('searches nothing for nobody signed in', () async {
      final nobody = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.unauthenticated(),
      );
      await expectLater(
        endpoints.search.places(nobody, 'Berlin'),
        throwsA(isA<ServerpodUnauthenticatedException>()),
      );
      await expectLater(
        endpoints.search.offered(nobody),
        throwsA(isA<ServerpodUnauthenticatedException>()),
      );
      expect(photon.asked, isEmpty);
    });

    test('refuses every search where the instance has no Photon', () async {
      useSearch(PlaceSearch());
      expect(await endpoints.search.offered(alice), isFalse);
      await expectLater(
        endpoints.search.places(alice, 'Berlin'),
        _refused('off'),
      );
    });

    test('refuses a query too short or too long, or a point off the earth, '
        'asking Photon nothing', () async {
      for (final query in ['', ' x ', 'x' * (PlaceSearch.maxQuery + 1)]) {
        await expectLater(
          endpoints.search.places(alice, query),
          _refused('invalid'),
          reason: query,
        );
      }
      await expectLater(
        endpoints.search.places(
          alice,
          'Berlin',
          near: RoutePoint(lat: 91, lon: 0),
        ),
        _refused('invalid'),
      );
      expect(photon.asked, isEmpty);
    });

    test('refuses a person beyond the limit a minute, not others, and '
        'takes them again a minute later', () async {
      final start = DateTime.utc(2026, 10, 29, 12);
      await withClock(Clock.fixed(start), () async {
        for (var i = 0; i < PlaceSearch.perMinute; i++) {
          await endpoints.search.places(alice, 'Berlin');
        }
        await expectLater(
          endpoints.search.places(alice, 'Berlin'),
          _refused('tooOften'),
        );
        await endpoints.search.places(bob, 'Berlin');
      });
      await withClock(
        Clock.fixed(start.add(const Duration(minutes: 1))),
        () => endpoints.search.places(alice, 'Berlin'),
      );
    });

    test("says Photon didn't answer where it fails", () async {
      photon.failing = true;
      await expectLater(
        endpoints.search.places(alice, 'Berlin'),
        _refused('unreachable'),
      );
    });
  });
}
