import 'package:halkyone_taygete_server/src/map/instance_map.dart';
import 'package:halkyone_taygete_server/src/map/map_key.dart';
import 'package:halkyone_taygete_server/src/map/map_source_config.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import '../test_tools/serverpod_test_tools.dart';

/// The map the app draws workouts on, as the instance names it (ADR 0030,
/// D11, D22, D50): for the people signed in, as the provider's key may be in
/// it and the instance's own tiles are theirs alone.
void main() {
  withServerpod('The map source', (sessionBuilder, endpoints) {
    final signedIn = sessionBuilder.copyWith(
      authentication: AuthenticationOverride.authenticationInfo(
        const Uuid().v7(),
        {},
      ),
    );
    final ownTiles = InstanceMap(
      mapConfigFrom(const {
        'MAP_TILES_URL':
            'https://taygete.example.org/tiles/europe/{z}/{x}/{y}.mvt',
      }),
      keys: MapKeys('s' * mapKeySecretMinLength),
    );
    late Serverpod pod;

    setUp(() => pod = sessionBuilder.build().serverpod);
    tearDown(() => InstanceMap.use(pod, InstanceMap(mapConfigFrom(const {}))));

    test('names OpenFreeMap to someone signed in, where the operator sets '
        'nothing, with no key', () async {
      InstanceMap.use(pod, InstanceMap(mapConfigFrom(const {})));
      final source = await endpoints.map.source(signedIn);

      expect(source.name, 'OpenFreeMap');
      expect(source.styleUrl, startsWith('https://tiles.openfreemap.org/'));
      expect(source.tileKey, isNull);
    });

    test("hands the instance's own tiles with Taygete's styles and a key "
        'their check takes', () async {
      InstanceMap.use(pod, ownTiles);
      final source = await endpoints.map.source(signedIn);

      expect(source.darkStyleUrl, endsWith('/map/style/dark.json'));
      expect(ownTiles.allows(['Bearer ${source.tileKey}']), isTrue);
      expect(ownTiles.style('light'), contains('/tiles/europe/{z}/{x}/{y}'));
    });

    test("refuses a tile without a key, or with one it didn't make", () {
      final other = MapKeys('t' * mapKeySecretMinLength).issue();
      expect(ownTiles.allows(null), isFalse);
      expect(ownTiles.allows(['Bearer $other']), isFalse);
      expect(ownTiles.allows([other]), isFalse);
    });

    test('refuses every tile, and has no style, where the tiles are no '
        "instance's own", () {
      final provider = InstanceMap(
        mapConfigFrom(const {
          'MAP_STYLE_URL': 'https://maps.example.org/style.json',
        }),
        keys: MapKeys('s' * mapKeySecretMinLength),
      );
      final key = ownTiles.keys!.issue();
      expect(provider.allows(['Bearer $key']), isFalse);
      expect(provider.style('light'), isNull);
      expect(ownTiles.style('satellite'), isNull);
    });

    test("won't start serving its own tiles without a secret to key them", () {
      InstanceMap.use(
        pod,
        InstanceMap(
          mapConfigFrom(const {
            'MAP_TILES_URL':
                'https://taygete.example.org/tiles/{z}/{x}/{y}.mvt',
          }),
        ),
      );
      expect(() => checkMapKeySecret(pod), throwsStateError);
    });

    test('names nothing to nobody signed in', () async {
      await expectLater(
        endpoints.map.source(
          sessionBuilder.copyWith(
            authentication: AuthenticationOverride.unauthenticated(),
          ),
        ),
        throwsA(isA<ServerpodUnauthenticatedException>()),
      );
    });
  });
}
