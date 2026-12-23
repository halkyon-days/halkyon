import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/corridor.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/map_source_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/map_style.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/model/map_source.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:path/path.dart' as p;

/// Where a route's map stands on this device (ADR 0030, D45): its tiles
/// [done] of [total], [missing] of them not come, [loading] while it keeps
/// them; [bytes] on the device.
final class const KeptMap({
  required final int total,
  final int done = 0,
  final int missing = 0,
  final int bytes = 0,
  final bool loading = false,
}) with Equatable {
  @override
  List<Object?> get props => [total, done, missing, bytes, loading];
}

/// One of a style's tile sources as its TileJSON says: its type (`vector`,
/// `raster`), the URL of its tiles with `{z}`, `{x}`, `{y}` and the
/// zooms it has.
typedef StyleSource = ({String type, String tiles, int minZoom, int maxZoom});

/// A map style with all it needs to draw: its JSON, its sources' TileJSON
/// read, its sprites where it has them.
final class const OfflineStyle({
  required final Map<String, Object?> json,
  required final Map<String, StyleSource> sources,
  final Map<String, Object?>? spriteIndex,
  final Uint8List? spriteImage,
});

/// The maps this device keeps offline for the person's routes (D45): a
/// route's corridor, [corridorMetres] either side at [corridorMinZoom] to [corridorMaxZoom], kept
/// on request ([keep]) until let go ([release]), the tiles shared between
/// routes; the instance's style kept as it was last read, so that the map
/// draws without a network. In the person's own folder, never synced.
///
/// The folder holds `style/<hash>/` (each style read, light or dark, in a
/// language: its JSON, its sources, its sprites), the instance's own tiles
/// asked for with its key (D50),
/// `tiles/<source>/<z>/<x>/<y>` and `routes/<id>.json`, each kept route's
/// tiles and what they were made for.
class OfflineMaps(
  final Directory _folder, {
  final http.Client? client,
  final int parallel = 4,

  /// How long a tile, a style or its sprites may take to come before it
  /// counts as not come: a stalled connection would hold a worker for good.
  final Duration timeout = const Duration(seconds: 20),
}) {
  late final http.Client _http = client ?? http.Client();

  /// Each kept route's map by its id.
  final kept = ValueNotifier<Map<String, KeptMap>>(const {});

  /// A route being kept counts up; letting it go, or keeping it again, stops
  /// what came before.
  final _runs = <String, int>{};
  StreamSubscription<void>? _changes;
  var _closed = false;

  Directory get _style => Directory(p.join(_folder.path, 'style'));
  Directory get _routes => Directory(p.join(_folder.path, 'routes'));

  /// Reads what is kept ([read]), keeps going for routes that changed or
  /// lack tiles, and follows the person's [routes] from now on: one changed
  /// is kept again, one deleted let go.
  Future<void> open(RouteRepository routes, MapSourceRepository maps) async {
    await read();
    Future<void> follow() async {
      if (kept.value.isEmpty) {
        return;
      }
      try {
        await this.follow(await routes.all(), await maps.source());
      } on Object catch (error) {
        log('Kept maps not followed: ${error.runtimeType}', name: 'Map');
      }
    }

    if (_closed) {
      return;
    }
    _changes = routes.changes.listen((_) => unawaited(follow()));
    unawaited(follow());
  }

  /// Reads into [kept] what the folder keeps.
  Future<void> read() async {
    final manifests = await _manifests();
    if (_closed) {
      return;
    }
    kept.value = {
      for (final MapEntry(:key, :value) in manifests.entries)
        key: _keptOf(value),
    };
  }

  /// Keeps [routes]' maps as they are now: one deleted, or left without a
  /// way, let go; one whose way or map source changed, or still lacking
  /// tiles, kept again with [source]; one that doesn't open here kept as it
  /// is.
  Future<void> follow(List<StoredRoute> routes, MapSource? source) async {
    final byId = {for (final route in routes) route.id: route.content};
    final manifests = await _manifests();
    for (final MapEntry(key: id, value: manifest) in manifests.entries) {
      if (_runs.containsKey(id) && kept.value[id]?.loading == true) {
        continue;
      }
      final route = byId[id];
      if (route?.planned == null) {
        if (!byId.containsKey(id) || route != null) {
          await release(id);
        }
        continue;
      }
      if (source != null &&
          (manifest.fingerprint != _fingerprint(route!, source) ||
              manifest.tiles.length < manifest.total)) {
        await keep(id, route, source);
      }
    }
  }

  /// Keeps the map along [route] on this device, from [source]; what was
  /// kept already stays, what didn't come is asked for again next time.
  /// False where nothing could be kept: no way, or the style can't be had.
  Future<bool> keep(String id, RouteContent route, MapSource source) async {
    final planned = route.planned;
    if (planned == null || !_safe(id) || _closed) {
      return false;
    }
    final run = (_runs[id] ?? 0) + 1;
    _runs[id] = run;
    bool current() => _runs[id] == run;
    final before = (await _manifests())[id];
    _set(id, KeptMap(total: before?.total ?? 0, loading: true));
    final style = await this.style(source);
    if (style == null) {
      if (current()) {
        _set(id, before == null ? null : _keptOf(before));
      }
      return false;
    }
    final wanted = <String>[];
    for (final MapEntry(key: name, value: from) in style.sources.entries) {
      final top = from.maxZoom < corridorMaxZoom
          ? from.maxZoom
          : corridorMaxZoom;
      final bottom = from.minZoom > corridorMinZoom
          ? from.minZoom
          : corridorMinZoom;
      if (top < bottom) {
        continue;
      }
      for (final tile in corridorTiles(
        planned.points,
        minZoom: bottom,
        maxZoom: top,
      )) {
        wanted.add('$name/${tile.z}/${tile.x}/${tile.y}');
      }
    }
    final have = <String>[];
    var bytes = 0;
    var missing = 0;
    var next = 0;
    var lastShown = DateTime.now();
    Future<void> worker() async {
      while (next < wanted.length && current()) {
        final key = wanted[next++];
        final file = _tileFile(key);
        // Null where it didn't come; -1 where there is none to keep.
        int? size;
        if (file.existsSync()) {
          size = file.lengthSync();
        } else {
          final [name, z, x, y] = key.split('/');
          final url = style.sources[name]!.tiles
              .replaceAll('{z}', z)
              .replaceAll('{x}', x)
              .replaceAll('{y}', y);
          try {
            final response = await _http
                .get(Uri.parse(url), headers: tileHeadersOf(source))
                .timeout(timeout);
            if (response.statusCode == 200) {
              await _write(file, response.bodyBytes);
              size = response.bodyBytes.length;
            } else if (response.statusCode == 204 ||
                response.statusCode == 404) {
              // No tile there (the sea, say): nothing to keep, nothing
              // missing.
              size = -1;
            }
          } on Object catch (error) {
            log('A tile not kept: ${error.runtimeType}', name: 'Map');
          }
        }
        switch (size) {
          case null:
            missing++;
          case final size:
            bytes += size > 0 ? size : 0;
            have.add(key);
        }
        final now = DateTime.now();
        if (current() && now.difference(lastShown).inMilliseconds > 250) {
          lastShown = now;
          _set(
            id,
            KeptMap(
              total: wanted.length,
              done: have.length,
              missing: missing,
              bytes: bytes,
              loading: true,
            ),
          );
        }
      }
    }

    await Future.wait([for (var i = 0; i < parallel; i++) worker()]);
    if (!current()) {
      // Let go meanwhile: what came for it alone goes too.
      if (!_closed && !kept.value.containsKey(id)) {
        await _deleteUnused(have.toSet());
      }
      return true;
    }
    await _writeManifest(
      id,
      _Manifest(
        fingerprint: _fingerprint(route, source),
        total: wanted.length,
        tiles: have,
        bytes: bytes,
      ),
    );
    if (before != null) {
      await _deleteUnused(before.tiles.toSet().difference(have.toSet()));
    }
    _set(
      id,
      KeptMap(
        total: wanted.length,
        done: have.length,
        missing: missing,
        bytes: bytes,
      ),
    );
    return true;
  }

  /// Lets the map of route [id] go: its tiles deleted, but for those
  /// another kept route needs.
  Future<void> release(String id) async {
    if (!_safe(id)) {
      return;
    }
    _runs[id] = (_runs[id] ?? 0) + 1;
    final manifest = (await _manifests())[id];
    final file = _manifestFile(id);
    if (file.existsSync()) {
      await file.delete();
    }
    if (manifest != null) {
      await _deleteUnused(manifest.tiles.toSet());
    }
    _set(id, null);
  }

  /// A kept tile of the style's source [name], or null where none is kept.
  Future<Uint8List?> tile(String name, int z, int x, int y) async {
    final file = _tileFile('$name/$z/$x/$y');
    try {
      return await file.readAsBytes();
    } on FileSystemException {
      return null;
    }
  }

  /// [source]'s style ([styleUrlOf] for [dark] and [language]) read from
  /// it and kept, or as it was last kept where it can't be read now; null
  /// where neither can be had.
  Future<OfflineStyle?> style(
    MapSource source, {
    bool dark = false,
    String? language,
  }) async {
    final url = styleUrlOf(source, dark: dark, language: language);
    try {
      final style = await _read(url, headers: tileHeadersOf(source));
      await _keepStyle(url, style);
      return style;
    } on Object catch (error) {
      log('The style not read: ${error.runtimeType}', name: 'Map');
      return await _keptStyle(url);
    }
  }

  /// Stops what runs; what was kept stays.
  Future<void> dispose() async {
    if (_closed) {
      return;
    }
    _closed = true;
    _runs.updateAll((_, run) => run + 1);
    await _changes?.cancel();
    kept.dispose();
  }

  void _set(String id, KeptMap? map) {
    if (_closed) {
      return;
    }
    kept.value = map == null
        ? ({...kept.value}..remove(id))
        : {...kept.value, id: map};
  }

  Future<OfflineStyle> _read(String url, {Map<String, String>? headers}) async {
    final json = _object(await _get(url, headers: headers));
    final sources = <String, StyleSource>{};
    for (final MapEntry(:key, :value) in _object(json['sources']).entries) {
      // A source's name becomes a folder of its tiles.
      if (!_safe(key)) {
        continue;
      }
      final source = _object(value);
      final type = source['type'];
      if (type is! String || (type != 'vector' && type != 'raster')) {
        continue;
      }
      final tileJson = switch (source['url']) {
        final String at => _object(
          await _get(_resolve(at, url: url), headers: headers),
        ),
        _ => source,
      };
      if (tileJson['tiles'] case [final String tiles, ...]) {
        sources[key] = (
          type: type,
          tiles: tiles,
          minZoom: (tileJson['minzoom'] as num?)?.toInt() ?? 0,
          maxZoom: (tileJson['maxzoom'] as num?)?.toInt() ?? 14,
        );
      }
    }
    if (sources.isEmpty) {
      throw const FormatException('A style without tiles');
    }
    Map<String, Object?>? index;
    Uint8List? image;
    if (json['sprite'] case final String at when at.isNotEmpty) {
      final sprite = _resolve(at, url: url);
      for (final ratio in ['@2x', '']) {
        try {
          index = _object(await _get(_sprite(sprite, ratio, '.json')));
          image =
              (await _http
                      .get(Uri.parse(_sprite(sprite, ratio, '.png')))
                      .timeout(timeout))
                  .bodyBytes;
          break;
        } on Object {
          index = null;
          image = null;
        }
      }
    }
    return OfflineStyle(
      json: json,
      sources: sources,
      spriteIndex: index,
      spriteImage: image,
    );
  }

  /// Where the style read from [url] is kept.
  Directory _styleOf(String url) => Directory(
    p.join(
      _style.path,
      sha256.convert(utf8.encode(url)).toString().substring(0, 16),
    ),
  );

  Future<void> _keepStyle(String url, OfflineStyle style) async {
    final folder = _styleOf(url);
    await _write(
      File(p.join(folder.path, 'style.json')),
      utf8.encode(
        jsonEncode({
          'url': url,
          'style': style.json,
          'sources': {
            for (final MapEntry(:key, :value) in style.sources.entries)
              key: {
                'type': value.type,
                'tiles': value.tiles,
                'minzoom': value.minZoom,
                'maxzoom': value.maxZoom,
              },
          },
          'sprite': style.spriteIndex,
        }),
      ),
    );
    final image = File(p.join(folder.path, 'sprite.png'));
    if (style.spriteImage case final bytes?) {
      await _write(image, bytes);
    } else if (image.existsSync()) {
      await image.delete();
    }
  }

  Future<OfflineStyle?> _keptStyle(String url) async {
    try {
      final folder = _styleOf(url);
      final kept = _object(
        jsonDecode(
          await File(p.join(folder.path, 'style.json')).readAsString(),
        ),
      );
      if (kept['url'] != url) {
        return null;
      }
      final image = File(p.join(folder.path, 'sprite.png'));
      return OfflineStyle(
        json: _object(kept['style']),
        sources: {
          for (final MapEntry(:key, :value) in _object(kept['sources']).entries)
            key: switch (_object(value)) {
              {
                'type': final String type,
                'tiles': final String tiles,
                'minzoom': final int minZoom,
                'maxzoom': final int maxZoom,
              } =>
                (type: type, tiles: tiles, minZoom: minZoom, maxZoom: maxZoom),
              _ => throw const FormatException('A kept source unread'),
            },
        },
        spriteIndex: switch (kept['sprite']) {
          final Map<String, Object?> index => index,
          _ => null,
        },
        spriteImage: image.existsSync() ? await image.readAsBytes() : null,
      );
    } on Object catch (error) {
      log('No style kept: ${error.runtimeType}', name: 'Map');
      return null;
    }
  }

  Future<Object?> _get(String url, {Map<String, String>? headers}) async {
    final response = await _http
        .get(Uri.parse(url), headers: headers)
        .timeout(timeout);
    if (response.statusCode != 200) {
      throw HttpException('HTTP ${response.statusCode}', uri: Uri.parse(url));
    }
    return jsonDecode(response.body);
  }

  Future<Map<String, _Manifest>> _manifests() async {
    if (!_routes.existsSync()) {
      return const {};
    }
    final manifests = <String, _Manifest>{};
    for (final file in _routes.listSync().whereType<File>()) {
      if (p.extension(file.path) != '.json') {
        continue;
      }
      try {
        manifests[p.basenameWithoutExtension(file.path)] = _Manifest.fromJson(
          _object(jsonDecode(await file.readAsString())),
        );
      } on Object catch (error) {
        log('A kept map unread: ${error.runtimeType}', name: 'Map');
      }
    }
    return manifests;
  }

  Future<void> _writeManifest(String id, _Manifest manifest) =>
      _write(_manifestFile(id), utf8.encode(jsonEncode(manifest.toJson())));

  /// Deletes those of [tiles] no kept route needs.
  Future<void> _deleteUnused(Set<String> tiles) async {
    if (tiles.isEmpty) {
      return;
    }
    final needed = {
      for (final manifest in (await _manifests()).values) ...manifest.tiles,
    };
    for (final key in tiles.difference(needed)) {
      final file = _tileFile(key);
      if (file.existsSync()) {
        await file.delete();
      }
    }
  }

  File _manifestFile(String id) => File(p.join(_routes.path, '$id.json'));

  File _tileFile(String key) =>
      File(p.joinAll([_folder.path, 'tiles', ...key.split('/')]));

  /// Written whole or not at all.
  static Future<void> _write(File file, List<int> bytes) async {
    await file.parent.create(recursive: true);
    final part = File('${file.path}.part');
    await part.writeAsBytes(bytes, flush: true);
    await part.rename(file.path);
  }

  /// A name safe as a file's or a folder's: what the app makes ids of, and
  /// what styles name their sources.
  static bool _safe(String id) => RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(id);
}

KeptMap _keptOf(_Manifest manifest) => KeptMap(
  total: manifest.total,
  done: manifest.tiles.length,
  missing: manifest.total - manifest.tiles.length,
  bytes: manifest.bytes,
);

/// What a route's map was kept for: its way and the style's URL.
String _fingerprint(RouteContent route, MapSource source) => sha256
    .convert(
      utf8.encode(
        [
          source.styleUrl,
          for (final point in route.planned?.points ?? const <LatLng>[])
            '${point.latitude},${point.longitude}',
        ].join(';'),
      ),
    )
    .toString();

String _resolve(String reference, {required String url}) =>
    Uri.parse(url).resolve(reference).toString();

/// A sprite's file: its base URL with the ratio and extension before any
/// query.
String _sprite(String base, String ratio, String extension) {
  final uri = Uri.parse(base);
  return uri.replace(path: '${uri.path}$ratio$extension').toString();
}

Map<String, Object?> _object(Object? json) => switch (json) {
  final Map<String, Object?> map => map,
  _ => throw const FormatException('Not a JSON object'),
};

/// A kept route's map as its file holds it.
final class const _Manifest({
  required final String fingerprint,
  required final int total,
  required final List<String> tiles,
  required final int bytes,
}) {
  factory fromJson(Map<String, Object?> json) => switch (json) {
    {
      'fingerprint': final String fingerprint,
      'total': final int total,
      'tiles': final List<Object?> tiles,
      'bytes': final int bytes,
    } =>
      _Manifest(
        fingerprint: fingerprint,
        total: total,
        tiles: tiles.whereType<String>().toList(),
        bytes: bytes,
      ),
    _ => throw const FormatException('A kept map unread'),
  };

  Map<String, Object?> toJson() => {
    'fingerprint': fingerprint,
    'total': total,
    'tiles': tiles,
    'bytes': bytes,
  };
}
