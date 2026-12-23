import 'dart:convert';
import 'dart:io';

import 'package:halkyone_taygete_server/src/generated/protocol.dart';
import 'package:halkyone_taygete_server/src/map/map_key.dart';
import 'package:halkyone_taygete_server/src/map/map_source_config.dart';
import 'package:halkyone_taygete_server/src/map/taygete_style.dart';
import 'package:serverpod/serverpod.dart';

/// The instance's map (ADR 0030, D11, D22, D50): its source as the operator
/// sets it and, where the tiles are its own, Taygete's style for them and the
/// keys their tiles are asked with.
class InstanceMap {
  InstanceMap(this.config, {this.keys});

  /// The map of [pod], made the first time it is asked for, from the
  /// operator's environment and `mapKeySecret`. Tests set their own.
  factory InstanceMap.of(Serverpod pod) => _ofPod[pod] ??= InstanceMap(
    mapConfig(),
    keys: switch (pod.getPassword('mapKeySecret')) {
      final secret? when secret.length >= mapKeySecretMinLength => MapKeys(
        secret,
      ),
      _ => null,
    },
  );
  static final _ofPod = Expando<InstanceMap>('InstanceMap');

  /// Makes [map] the one of [pod].
  static void use(Serverpod pod, InstanceMap map) => _ofPod[pod] = map;

  final MapConfig config;
  final MapKeys? keys;

  /// The source as `map.source` hands it, with a key for the instance's
  /// own tiles.
  MapSource source() => switch ((config.tiles, keys)) {
    (_?, final keys?) => config.source.copyWith(tileKey: keys.issue()),
    _ => config.source,
  };

  /// Taygete's style [name] (`light` or `dark`) in [language], as JSON; null
  /// for another name or where the tiles aren't the instance's own.
  String? style(String name, {String? language}) {
    final tiles = config.tiles;
    if (tiles == null || (name != 'light' && name != 'dark')) {
      return null;
    }
    return jsonEncode(
      taygeteStyle(tiles: tiles, dark: name == 'dark', language: language),
    );
  }

  /// Whether a tile asked for with [authorization] (its `Authorization`
  /// header's values) may be had: never where the tiles aren't the
  /// instance's own.
  bool allows(Iterable<String>? authorization) => switch ((
    config.tiles,
    keys,
    MapKeys.bearerOf(authorization),
  )) {
    (_?, final keys?, final key?) => keys.valid(key),
    _ => false,
  };
}

/// Throws a [StateError] where [pod]'s operator serves the instance's own
/// tiles (`MAP_TILES_URL`) without a `mapKeySecret` of at least
/// [mapKeySecretMinLength] characters: no tile could be had.
void checkMapKeySecret(Serverpod pod) {
  final map = InstanceMap.of(pod);
  if (map.config.tiles != null && map.keys == null) {
    throw StateError(
      'The instance serves its own tiles (MAP_TILES_URL) but has no '
      'mapKeySecret of $mapKeySecretMinLength characters or more '
      '(SERVERPOD_PASSWORD_mapKeySecret). Generate one: openssl rand -hex 32',
    );
  }
}

/// Taygete's style at `/map/style/<name>.json` and the tiles' check at
/// `/map/tile-key`, on [pod]'s web server, which Caddy reaches for them
/// (`sidecars/train-maps.caddy`).
void addMapRoutes(Serverpod pod) {
  if (pod.config.webServer == null) {
    return;
  }
  pod.webServer
    ..addRoute(_StyleRoute(), '/map/style/*')
    ..addRoute(_TileKeyRoute(), '/map/tile-key');
}

/// Taygete's style: public, as nothing in it is secret; kept an hour.
class _StyleRoute() extends Route {
  this : super(methods: {Method.get, Method.head});

  @override
  Future<Result> handleCall(Session session, Request request) async {
    final file = request.url.pathSegments.last;
    final style = file.endsWith('.json')
        ? InstanceMap.of(session.serverpod).style(
            file.substring(0, file.length - '.json'.length),
            language: request.url.queryParameters['lang'],
          )
        : null;
    if (style == null) {
      return Response.notFound();
    }
    return Response.ok(
      body: Body.fromString(style, mimeType: MimeType.json),
      headers: Headers.fromMap({
        HttpHeaders.cacheControlHeader: ['public, max-age=3600'],
      }),
    );
  }
}

/// Caddy's question before each tile (`forward_auth`): 204 for a valid key,
/// else 401. Nothing logged: a tile's address shows the area viewed.
class _TileKeyRoute() extends Route {
  this : super(methods: {Method.get, Method.head});

  @override
  Future<Result> handleCall(Session session, Request request) async =>
      InstanceMap.of(
        session.serverpod,
      ).allows(request.headers[HttpHeaders.authorizationHeader])
      ? Response(204)
      : Response.unauthorized();
}
