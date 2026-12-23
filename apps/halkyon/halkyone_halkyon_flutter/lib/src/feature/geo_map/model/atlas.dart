import 'package:halkyone_halkyon_flutter/src/feature/geo_map/model/geo_map.dart';

/// Where a map looks: the map whole, or one of its groups.
typedef MapLevel = ({GeoMap map, MapGroup? group});

/// The bundled maps as one: the world's countries, and within a country a
/// map of its own ([inside]: Japan's prefectures within Japan), which one
/// opens from the country. A region is found by its code on whichever
/// map holds it.
final class const Atlas({
  /// The world's countries.
  required final GeoMap world,

  /// The maps within countries, by the country's code: `JP` Japan's
  /// prefectures.
  final Map<String, GeoMap> inside = const {},
}) {
  /// The map [code] is a region of, or null.
  GeoMap? mapOf(String? code) => [
    world,
    ...inside.values,
  ].where((map) => map.region(code) != null).firstOrNull;

  /// The region [code], on whichever map holds it, or null.
  MapRegion? region(String? code) => mapOf(code)?.region(code);

  /// The code of the country [map] lies within; null for the world.
  String? countryOf(GeoMap map) =>
      inside.entries.where((entry) => entry.value == map).firstOrNull?.key;

  /// The levels showing [code] where it can be picked, from the whole world
  /// down: the world, its groups the region is in, and for a region within
  /// a country that country's map whole and its groups the region is in.
  /// A group of one region isn't one: it is picked from the level above.
  List<MapLevel> levelsOf(String code) {
    final map = mapOf(code);
    if (map == null) {
      return [(map: world, group: null)];
    }
    final groups = [
      for (final group in map.groupsOf(code))
        if (group.members.length > 1) (map: map, group: group),
    ];
    return switch (countryOf(map)) {
      null => [(map: map, group: null), ...groups],
      final country => [
        ...levelsOf(country),
        (map: map, group: null),
        ...groups,
      ],
    };
  }

  /// The levels showing every one of [codes], from the whole world down;
  /// the whole world for none.
  List<MapLevel> levelsShowing(Iterable<String> codes) => codes.isEmpty
      ? [(map: world, group: null)]
      : codes
            .skip(1)
            .fold(
              levelsOf(codes.first),
              (levels, code) => levels
                  .where((level) => levelsOf(code).contains(level))
                  .toList(),
            );

  /// The deepest level showing every one of [codes], which a map opens on:
  /// Kantō for Tokyo and Chiba, Japan for Tokyo and Osaka, East Asia for
  /// Tokyo and Seoul, the whole world for none. Of two as deep, the first
  /// in the map's order: Europe for Russia, rather than East Asia.
  MapLevel levelFor(Iterable<String> codes) => levelsShowing(
    codes,
  ).reduce((a, b) => _depthOf(b) > _depthOf(a) ? b : a);

  /// The level above [level], which Back returns to: a group's map whole,
  /// a country's map the world's group the country is in; null for the
  /// whole world.
  MapLevel? above(MapLevel level) {
    if (level.group != null) {
      return (map: level.map, group: null);
    }
    return switch (countryOf(level.map)) {
      null => null,
      final country => levelsOf(country).last,
    };
  }

  int _depthOf(MapLevel level) =>
      (level.map == world ? 0 : 2) + (level.group == null ? 0 : 1);
}
