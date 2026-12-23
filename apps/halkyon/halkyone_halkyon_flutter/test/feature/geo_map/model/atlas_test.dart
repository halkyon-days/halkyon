import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/data/geo_map_parser.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/model/atlas.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/model/geo_map.dart';

void main() {
  /// A square region [code], the [index]th from the west.
  String square(int index, String code) =>
      '{"type": "Feature", "properties": {"code": "$code", "name": "$code"}, '
      '"geometry": {"type": "Polygon", "coordinates": [[[$index, 0], '
      '[${index + 1}, 0], [${index + 1}, 1], [$index, 1], [$index, 0]]]}}';

  /// A map of a square region per code, side by side.
  GeoMap mapOf(String id, List<String> codes, List<MapGroup> groups) {
    final features = [
      for (final (index, code) in codes.indexed) square(index, code),
    ];
    return parseGeoMap(
      id,
      '{"type": "FeatureCollection", "features": [${features.join(', ')}]}',
      groups: groups,
    );
  }

  // A world of two groups sharing CC, EE in none, and JJ with a map of its
  // own: two regions in a group, and one alone in its own.
  const west = MapGroup(id: 'west', members: {'AA', 'BB', 'CC'});
  const east = MapGroup(id: 'east', members: {'CC', 'DD', 'JJ'});
  const north = MapGroup(id: 'north', members: {'JJ-1', 'JJ-2'});
  const island = MapGroup(id: 'island', members: {'JJ-3'});
  final world = mapOf(
    'world',
    [
      'AA', 'BB', 'CC', 'DD', 'EE', 'JJ', //
    ],
    const [west, east],
  );
  final inner = mapOf('inner', ['JJ-1', 'JJ-2', 'JJ-3'], const [north, island]);
  final atlas = Atlas(world: world, inside: {'JJ': inner});

  final whole = (map: world, group: null);
  final westLevel = (map: world, group: west);
  final eastLevel = (map: world, group: east);
  final innerWhole = (map: inner, group: null);
  final northLevel = (map: inner, group: north);

  test('finds a region on whichever map holds it', () {
    expect(atlas.mapOf('AA'), world);
    expect(atlas.mapOf('JJ-2'), inner);
    expect(atlas.region('JJ-2')?.code, 'JJ-2');
    expect(atlas.region('ZZ'), isNull);
    expect(atlas.countryOf(inner), 'JJ');
    expect(atlas.countryOf(world), isNull);
  });

  test("a region's levels run from the whole world down through its groups "
      "and its country's map, but a group of one", () {
    expect(atlas.levelsOf('AA'), [whole, westLevel]);
    expect(atlas.levelsOf('CC'), [whole, westLevel, eastLevel]);
    expect(atlas.levelsOf('EE'), [whole]);
    expect(atlas.levelsOf('JJ-1'), [whole, eastLevel, innerWhole, northLevel]);
    expect(atlas.levelsOf('JJ-3'), [whole, eastLevel, innerWhole]);
    // One a newer app knows: the whole world, where nothing is missing.
    expect(atlas.levelsOf('ZZ'), [whole]);
  });

  test('a map opens on the deepest level showing every region it is '
      'around; of two as deep, the first', () {
    expect(atlas.levelFor(const []), whole);
    expect(atlas.levelFor(['AA', 'BB']), westLevel);
    expect(atlas.levelFor(['CC']), westLevel);
    expect(atlas.levelFor(['CC', 'DD']), eastLevel);
    expect(atlas.levelFor(['AA', 'DD']), whole);
    expect(atlas.levelFor(['JJ-1', 'JJ-2']), northLevel);
    expect(atlas.levelFor(['JJ-1', 'JJ-3']), innerWhole);
    expect(atlas.levelFor(['JJ-1', 'DD']), eastLevel);
    expect(atlas.levelFor(['JJ-1', 'JJ']), eastLevel);
    expect(atlas.levelFor(['JJ-1', 'EE']), whole);
  });

  test("Back goes from a group to its map, from a country's map to the "
      "world's group the country is in, and from the world nowhere", () {
    expect(atlas.above(northLevel), innerWhole);
    expect(atlas.above(innerWhole), eastLevel);
    expect(atlas.above(westLevel), whole);
    expect(atlas.above(whole), isNull);
  });
}
