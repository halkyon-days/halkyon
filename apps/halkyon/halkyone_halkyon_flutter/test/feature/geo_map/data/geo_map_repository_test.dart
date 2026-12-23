import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/data/geo_map_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/data/map_groups.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the bundled map of Japan has the 47 prefectures, Tokyo where it '
      'is', () async {
    final map = (await GeoMapRepository().load('japan'))!;

    expect(map.regions, hasLength(47));
    expect(map.region('JP-13')!.name, 'Tokyo');
    expect(map.region('JP-13')!.nameIn('ja'), '東京都');
    // The Imperial Palace.
    expect(map.regionAt((139.7528, 35.6852))?.code, 'JP-13');
    // Osaka Castle.
    expect(map.regionAt((135.5262, 34.6873))?.code, 'JP-27');
  });

  test('the bundled world has every country with an ISO code, named in '
      "the studysets' languages", () async {
    final map = (await GeoMapRepository().load('world'))!;

    expect(map.regions, hasLength(239));
    final cyprus = map.region('CY')!;
    expect(cyprus.nameIn('de'), 'Zypern');
    expect(cyprus.nameIn('ja'), 'キプロス');
    // Limassol, and Kyrenia in the north, which counts as Cyprus.
    expect(map.regionAt((33.04, 34.68))?.code, 'CY');
    expect(map.regionAt((33.32, 35.33))?.code, 'CY');
    // Vaduz, Andorra la Vella, the Vatican's gardens.
    expect(map.regionAt((9.52, 47.14))?.code, 'LI');
    expect(map.regionAt((1.52, 42.51))?.code, 'AD');
    expect(map.region('VA')!.marker, isNotNull);
    expect(map.region('XK')!.name, 'Kosovo');
    expect(map.region('TW')!.name, 'Taiwan');
  });

  test("every country is in a group or picked at once, and every group's "
      'member is on the map', () async {
    final map = (await GeoMapRepository().load('world'))!;
    final codes = {for (final region in map.regions) region.code};

    for (final group in worldGroups) {
      expect(codes, containsAll(group.members), reason: group.id);
    }
    for (final code in codes) {
      expect(
        map.groupsOf(code).isNotEmpty || worldUngrouped.contains(code),
        isTrue,
        reason: code,
      );
    }
    expect(worldUngrouped, everyElement(isIn(codes)));
  });

  test("every prefecture is in one of Japan's groups", () async {
    final map = (await GeoMapRepository().load('japan'))!;

    for (final region in map.regions) {
      expect(map.groupsOf(region.code), hasLength(1), reason: region.code);
    }
  });

  test("the maps as one: Japan's prefectures within Japan, Tokyo in Kantō "
      'in East Asia', () async {
    final maps = GeoMapRepository();
    final atlas = await maps.atlas();

    expect(atlas.world, await maps.load('world'));
    expect(atlas.inside['JP'], await maps.load('japan'));
    expect(atlas.mapOf('JP-13')?.id, 'japan');
    expect(atlas.mapOf('JP')?.id, 'world');
    expect(
      [
        for (final level in atlas.levelsOf('JP-13'))
          (level.map.id, level.group?.id),
      ],
      [
        ('world', null),
        ('world', 'eastAsia'),
        ('japan', null),
        ('japan', 'kanto'),
      ],
    );
    expect(await maps.atlas(), same(atlas));
  });

  test('a map this app does not bundle is none', () async {
    expect(await GeoMapRepository().load('atlantis'), isNull);
  });
}
