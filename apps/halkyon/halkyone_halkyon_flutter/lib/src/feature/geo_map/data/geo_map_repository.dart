import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/data/geo_map_parser.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/data/map_groups.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/model/atlas.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/model/geo_map.dart';

/// A map the app bundles: its asset, the groups it is picked from first,
/// its own language, if any, and the country it lies within, if any.
typedef BundledMap = ({
  String asset,
  List<MapGroup> groups,
  String? language,
  String? country,
});

/// The maps the app bundles, by the id cards name them with: the world's
/// countries, and Japan's prefectures within Japan. A card names the map
/// its answer is a region of, as versions up to v0.11.0 did, which showed
/// each map apart, so they still find it.
const bundledMaps = <String, BundledMap>{
  worldMapId: (
    asset: 'assets/maps/world_countries.geojson',
    groups: worldGroups,
    language: null,
    country: null,
  ),
  'japan': (
    asset: 'assets/maps/japan_prefectures.geojson',
    groups: japanGroups,
    language: 'ja',
    country: 'JP',
  ),
};

/// The world's countries, the map every other lies within.
const worldMapId = 'world';

/// The bundled maps, each read from the app's assets once; from [_bundle],
/// the app's own unless a test gives one.
class GeoMapRepository([final AssetBundle? _bundle]) {
  // The maps themselves, not the futures that read them: a completed future
  // kept for later would complete what waits for it in the zone it was made
  // in, which a widget test's fake clock never reaches (AGENTS.md, Testing).
  final _maps = <String, GeoMap>{};
  Atlas? _atlas;

  /// Every bundled map, as one.
  Future<Atlas> atlas() async {
    if (_atlas case final atlas?) {
      return atlas;
    }
    final world = (await load(worldMapId))!;
    final inside = <String, GeoMap>{
      for (final MapEntry(key: id, value: bundled) in bundledMaps.entries)
        ?bundled.country: (await load(id))!,
    };
    return _atlas ??= Atlas(world: world, inside: inside);
  }

  /// The map [id]; null for one this app doesn't bundle, e.g. one a newer
  /// version added.
  Future<GeoMap?> load(String id) async {
    final bundled = bundledMaps[id];
    if (bundled == null) {
      return null;
    }
    if (_maps[id] case final map?) {
      return map;
    }
    final geojson = await (_bundle ?? rootBundle).loadString(bundled.asset);
    // Apart from the screen's isolate: the world's countries are almost
    // 2 MB of JSON, which would hold up a phone's frames.
    return _maps[id] ??= await compute(
      (_) => parseGeoMap(
        id,
        geojson,
        groups: bundled.groups,
        language: bundled.language,
      ),
      null,
    );
  }
}
