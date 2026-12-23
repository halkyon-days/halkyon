import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/corridor.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/offline_maps.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/model/map_source.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:path/path.dart' as p;

/// A route's map kept on the device (ADR 0030, D45): its corridor's tiles
/// up to what the source has, shared between routes, let go on request or
/// with the route, kept again as the route changes; the style kept to draw
/// without a network.
void main() {
  late Directory folder;
  late _Tiles server;

  const source = MapSource(
    name: 'Tiles',
    styleUrl: 'https://tiles.example/styles/liberty',
    attribution: '© OpenStreetMap',
  );

  RouteContent route(List<LatLng> points) => RouteContent(
    name: 'Park',
    profile: RouteProfile.run,
    waypoints: [points.first, points.last],
    planned: RouteGeometry(points: points, distanceMetres: 1000),
  );

  // About a kilometre north, and one about 20 km east of it.
  final north = route(const [LatLng(50, 10), LatLng(50.009, 10)]);
  final east = route(const [LatLng(50, 10.3), LatLng(50.009, 10.3)]);
  // The source has zooms 0 to 14: none above is asked for.
  Set<String> tilesOf(RouteContent route) => {
    for (final tile in corridorTiles(route.planned!.points, maxZoom: 14))
      'planet/${tile.z}/${tile.x}/${tile.y}',
  };

  OfflineMaps maps() => OfflineMaps(folder, client: server.client);

  Future<bool> kept(String key) async {
    final [name, z, x, y] = key.split('/');
    return await maps().tile(name, int.parse(z), int.parse(x), int.parse(y)) !=
        null;
  }

  setUp(() {
    folder = Directory.systemTemp.createTempSync('offline_maps');
    server = _Tiles();
  });
  tearDown(() => folder.deleteSync(recursive: true));

  test("a route kept has its corridor's tiles on the device, each asked "
      'for once, to the zoom the source has', () async {
    final offline = maps();
    await offline.keep('route-1', north, source);

    final wanted = tilesOf(north);
    expect(server.tiles.toSet(), wanted);
    expect(server.tiles, hasLength(wanted.length));
    for (final key in wanted) {
      expect(await kept(key), isTrue, reason: key);
    }
    expect(server.tiles.any((key) => key.contains('/15/')), isFalse);
    final map = offline.kept.value['route-1']!;
    expect(map.total, wanted.length);
    expect(map.done, wanted.length);
    expect(map.missing, 0);
    expect(map.loading, isFalse);
    expect(map.bytes, greaterThan(0));

    // Kept again: nothing asked for anew.
    server.tiles.clear();
    await offline.keep('route-1', north, source);
    expect(server.tiles, isEmpty);
  });

  test('a tile outside every kept corridor is not on the device', () async {
    await maps().keep('route-1', north, source);
    expect(await kept(tilesOf(east).first), isFalse);
  });

  test("let go, a route's tiles are deleted, but those another kept route "
      'needs', () async {
    final offline = maps();
    final near = route(const [LatLng(50.005, 10), LatLng(50.014, 10)]);
    await offline.keep('route-1', north, source);
    await offline.keep('route-2', near, source);
    final shared = tilesOf(north).intersection(tilesOf(near));
    expect(shared, isNotEmpty);

    await offline.release('route-1');
    expect(offline.kept.value.keys, ['route-2']);
    for (final key in tilesOf(north)) {
      expect(await kept(key), tilesOf(near).contains(key), reason: key);
    }
    await offline.release('route-2');
    expect(offline.kept.value, isEmpty);
    expect(
      Directory(p.join(folder.path, 'tiles'))
          .listSync(recursive: true)
          .whereType<File>(),
      isEmpty,
    );
  });

  test("the tiles that didn't come are counted, and asked for again the "
      'next time', () async {
    server.failing = true;
    final offline = maps();
    await offline.keep('route-1', north, source);
    final failed = offline.kept.value['route-1']!;
    expect(failed.missing, failed.total);
    expect(failed.done, 0);

    server.failing = false;
    await offline.follow([StoredRoute('route-1', north)], source);
    expect(offline.kept.value['route-1']!.missing, 0);
    expect(offline.kept.value['route-1']!.done, tilesOf(north).length);
  });

  test('a tile that stalls is given up after the timeout, counted as one '
      "that didn't come", () async {
    server.stalling = true;
    final offline = OfflineMaps(
      folder,
      client: server.client,
      timeout: const Duration(milliseconds: 50),
    );
    await offline.keep('route-1', north, source);
    final stalled = offline.kept.value['route-1']!;
    expect(stalled.missing, stalled.total);
    expect(stalled.loading, isFalse);
  });

  test('a style that stalls is out of reach', () async {
    server.stallingStyle = true;
    final offline = OfflineMaps(
      folder,
      client: server.client,
      timeout: const Duration(milliseconds: 50),
    );
    expect(await offline.keep('route-1', north, source), isFalse);
  });

  test(
    'with the style out of reach nothing is kept, and that is said',
    () async {
      server.offline = true;
      final offline = maps();
      expect(await offline.keep('route-1', north, source), isFalse);
      expect(offline.kept.value, isEmpty);
    },
  );

  test('let go while it keeps, nothing of it stays', () async {
    final offline = maps();
    final keeping = offline.keep('route-1', north, source);
    await Future<void>.delayed(Duration.zero);
    await offline.release('route-1');
    await keeping;
    expect(offline.kept.value, isEmpty);
    final tiles = Directory(p.join(folder.path, 'tiles'));
    expect(
      tiles.existsSync()
          ? tiles.listSync(recursive: true).whereType<File>()
          : const <File>[],
      isEmpty,
    );
  });

  test('none there (the sea) is nothing missing', () async {
    server.empty = true;
    final offline = maps();
    await offline.keep('route-1', north, source);
    expect(offline.kept.value['route-1']!.missing, 0);
  });

  test('what is kept reads again as the app opens; the route deleted '
      'meanwhile is let go', () async {
    await maps().keep('route-1', north, source);
    final again = maps();
    await again.read();
    expect(again.kept.value['route-1']!.done, tilesOf(north).length);
    await again.follow(const [], null);
    // Followed with the route deleted: let go.
    expect(again.kept.value, isEmpty);
    expect(await kept(tilesOf(north).first), isFalse);
  });

  test(
    "a route changed is kept along its new way, the old way's tiles "
    "deleted; one deleted is let go; one that doesn't open here stays",
    () async {
      final offline = maps();
      await offline.keep('route-1', north, source);
      await offline.keep('route-2', north, source);

      await offline.follow([
        StoredRoute('route-1', east),
        const StoredRoute('route-3', null),
      ], source);
      expect(offline.kept.value.keys, ['route-1']);
      for (final key in tilesOf(east)) {
        expect(await kept(key), isTrue, reason: key);
      }
      for (final key in tilesOf(north).difference(tilesOf(east))) {
        expect(await kept(key), isFalse, reason: key);
      }

      await offline.follow([const StoredRoute('route-1', null)], source);
      expect(offline.kept.value.keys, ['route-1']);
    },
  );

  test(
    "a route without a way, or an id that isn't one, keeps nothing",
    () async {
      final offline = maps();
      await offline.keep(
        'route-1',
        const RouteContent(
          name: 'Park',
          profile: RouteProfile.run,
          waypoints: [],
        ),
        source,
      );
      await offline.keep('../outside', north, source);
      expect(offline.kept.value, isEmpty);
      expect(server.tiles, isEmpty);
      expect(
        File(p.join(folder.parent.path, 'outside.json')).existsSync(),
        isFalse,
      );
    },
  );

  test("the instance's own tiles are kept with its key; another source's "
      'with none (D50)', () async {
    const own = MapSource(
      name: 'tiles.example',
      styleUrl: 'https://tiles.example/map/style/light.json',
      darkStyleUrl: 'https://tiles.example/map/style/dark.json',
      attribution: '© OpenStreetMap',
      tileKey: 'm1.20000.mac',
    );
    await maps().keep('route-1', north, own);
    expect(server.keys, isNotEmpty);
    expect(server.keys.toSet(), {'Bearer m1.20000.mac'});

    server.keys.clear();
    await maps().keep('route-2', east, source);
    expect(server.keys.toSet(), {null});
  });

  test("each style is kept apart: light and dark, in the app's language "
      "for the instance's own (D50)", () async {
    const own = MapSource(
      name: 'tiles.example',
      styleUrl: 'https://tiles.example/map/style/light.json',
      darkStyleUrl: 'https://tiles.example/map/style/dark.json',
      attribution: '© OpenStreetMap',
      tileKey: 'm1.20000.mac',
    );
    await maps().style(own, language: 'de');
    await maps().style(own, dark: true, language: 'de');
    expect(server.styles, [
      'https://tiles.example/map/style/light.json?lang=de',
      'https://tiles.example/map/style/dark.json?lang=de',
    ]);

    server.offline = true;
    expect((await maps().style(own, language: 'de'))!.json['name'], 'Liberty');
    expect(
      (await maps().style(own, dark: true, language: 'de'))!.json['name'],
      'Dark',
    );
    expect(await maps().style(own, language: 'en'), isNull);
  });

  test('the style read once draws offline, with its sprites; another '
      "source's does not", () async {
    final online = await maps().style(source);
    expect(
      online!.sources['planet']!.tiles,
      'https://tiles.example/planet/{z}/{x}/{y}.pbf',
    );
    expect(online.spriteIndex, contains('park'));

    server.offline = true;
    final offline = await maps().style(source);
    expect(offline!.json['name'], 'Liberty');
    expect(offline.sources['planet']!.maxZoom, 14);
    expect(offline.spriteIndex, contains('park'));
    expect(offline.spriteImage, utf8.encode('png@2x'));
    expect(
      await maps().style(
        const MapSource(
          name: 'Other',
          styleUrl: 'https://other.example/style.json',
          attribution: '',
        ),
      ),
      isNull,
    );
  });
}

/// A tile server: a style, its source's TileJSON, sprites and tiles; the
/// tiles asked for listed.
class _Tiles() {
  final tiles = <String>[];

  /// The `Authorization` header each tile came with, null for none.
  final keys = <String?>[];

  /// The styles asked for, with their query.
  final styles = <String>[];
  bool failing = false;
  bool empty = false;
  bool offline = false;

  /// Whether the tiles, or the style, are asked for and never come.
  bool stalling = false;
  bool stallingStyle = false;

  late final http.Client client = MockClient((request) async {
    if (offline) {
      throw const SocketException('offline');
    }
    final path = request.url.path;
    if ((stalling && path.startsWith('/planet/')) ||
        (stallingStyle && path.startsWith('/styles/'))) {
      return await Completer<http.Response>().future;
    }
    return switch (path) {
      '/styles/liberty' ||
      '/map/style/light.json' ||
      '/map/style/dark.json' => () {
        styles.add(request.url.toString());
        return http.Response(
          jsonEncode({
            'version': 8,
            'name': path.contains('dark') ? 'Dark' : 'Liberty',
            'sources': {
              'planet': {'type': 'vector', 'url': '/planet'},
              'shade': {'type': 'raster-dem', 'url': '/dem'},
            },
            'sprite': 'https://tiles.example/sprites/liberty',
            'layers': <Object?>[],
          }),
          200,
        );
      }(),
      '/planet' => http.Response(
        jsonEncode({
          'tiles': ['https://tiles.example/planet/{z}/{x}/{y}.pbf'],
          'minzoom': 0,
          'maxzoom': 14,
        }),
        200,
      ),
      '/sprites/liberty@2x.json' => http.Response(
        jsonEncode({
          'park': {'x': 0, 'y': 0, 'width': 16, 'height': 16, 'pixelRatio': 2},
        }),
        200,
      ),
      '/sprites/liberty@2x.png' => http.Response.bytes(
        utf8.encode('png@2x'),
        200,
      ),
      _ when path.startsWith('/planet/') => () {
        tiles.add(path.substring(1).replaceAll('.pbf', ''));
        keys.add(request.headers['authorization']);
        if (failing) {
          return http.Response('', 503);
        }
        if (empty) {
          return http.Response('', 204);
        }
        return http.Response.bytes(utf8.encode(path), 200);
      }(),
      _ => http.Response('', 404),
    };
  });
}
