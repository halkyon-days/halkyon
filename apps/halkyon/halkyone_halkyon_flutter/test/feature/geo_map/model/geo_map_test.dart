import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/data/geo_map_parser.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/model/geo_map.dart';

void main() {
  // Two square regions side by side; the left one with a square hole.
  const geojson = '''
{"type": "FeatureCollection", "features": [
  {"type": "Feature",
   "properties": {"code": "XX-01", "name": "West", "name_ja": "西"},
   "geometry": {"type": "Polygon", "coordinates": [
     [[0, 0], [10, 0], [10, 10], [0, 10], [0, 0]],
     [[4, 4], [6, 4], [6, 6], [4, 6], [4, 4]]]}},
  {"type": "Feature",
   "properties": {"code": "XX-02", "name": "East"},
   "geometry": {"type": "MultiPolygon", "coordinates": [
     [[[10, 0], [20, 0], [20, 10], [10, 10], [10, 0]]],
     [[[30, 0], [31, 0], [31, 1], [30, 1], [30, 0]]]]}}
]}''';

  test('reads regions with their codes, names and areas', () {
    final map = parseGeoMap('test', geojson);

    expect(map.regions.map((region) => region.code), ['XX-01', 'XX-02']);
    expect(map.region('XX-01')!.names, {'en': 'West', 'ja': '西'});
    expect(map.region('XX-02')!.nameIn('ja'), isNull);
    expect(map.region('XX-02')!.polygons, hasLength(2));
    expect(map.bounds, (0.0, 0.0, 31.0, 10.0));
  });

  test('reads names by language, a label, and land no region holds', () {
    final map = parseGeoMap('test', '''
{"type": "FeatureCollection", "features": [
  {"type": "Feature",
   "properties": {"code": "XX", "names": {"en": "Ex", "de": "Ix"},
                  "label": [1, 2]},
   "geometry": {"type": "Polygon", "coordinates": [
     [[0, 0], [10, 0], [10, 10], [0, 10], [0, 0]]]}},
  {"type": "Feature", "properties": {},
   "geometry": {"type": "Polygon", "coordinates": [
     [[20, 0], [21, 0], [21, 1], [20, 1], [20, 0]]]}}
]}''');

    final region = map.region('XX')!;
    expect(region.name, 'Ex');
    expect(region.nameIn('de'), 'Ix');
    expect(region.marker, (1.0, 2.0));
    expect(map.regions, hasLength(1));
    expect(map.land, hasLength(1));
    expect(map.regionAt((20.5, 0.5)), isNull);
  });

  test('a region without a label is marked in the middle of its largest '
      'area', () {
    final map = parseGeoMap('test', geojson);

    expect(map.region('XX-02')!.marker, (15.0, 5.0));
  });

  test('a point past the antimeridian is found where it lies', () {
    final map = parseGeoMap('test', '''
{"type": "FeatureCollection", "features": [
  {"type": "Feature", "properties": {"code": "WS", "name": "Samoa"},
   "geometry": {"type": "Polygon", "coordinates": [
     [[-173, -14], [-171, -14], [-171, -13], [-173, -13], [-173, -14]]]}}
]}''');

    // Samoa east of Fiji, as a view of the Pacific counts it.
    expect(map.regionAt((188, -13.5))?.code, 'WS');
    expect(map.regionAt((-172, -13.5))?.code, 'WS');
  });

  test('a group frames its members unless it has a frame of its own', () {
    final map = parseGeoMap(
      'test',
      geojson,
      groups: const [
        MapGroup(id: 'both', members: {'XX-01', 'XX-02'}),
        MapGroup(id: 'west', members: {'XX-01'}, frame: (-1, -1, 11, 11)),
      ],
    );

    expect(map.groupsOf('XX-01').map((group) => group.id), ['both', 'west']);
    expect(map.frameOf(map.groups.first), (0.0, 0.0, 31.0, 10.0));
    expect(map.frameOf(map.groups.last), (-1.0, -1.0, 11.0, 11.0));
  });

  test('finds the region at a point, outside its holes and on its '
      'islands', () {
    final map = parseGeoMap('test', geojson);

    expect(map.regionAt((2, 2))?.code, 'XX-01');
    expect(map.regionAt((5, 5)), isNull);
    expect(map.regionAt((15, 5))?.code, 'XX-02');
    expect(map.regionAt((30.5, 0.5))?.code, 'XX-02');
    expect(map.regionAt((25, 5)), isNull);
  });

  test('refuses what is not a map', () {
    expect(() => parseGeoMap('test', '{"type": "x"}'), throwsFormatException);
  });
}
