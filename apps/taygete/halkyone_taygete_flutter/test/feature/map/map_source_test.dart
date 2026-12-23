import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/model/map_source.dart';

/// `map_source.json` as Serverpod's generated client wrote it (ADR 0080, D3:
/// files already on devices must still read).
const _writtenByServerpod = '''
{
  "__className__": "MapSource",
  "name": "Halkyon",
  "styleUrl": "https://maps.halkyon.li/styles/light.json",
  "darkStyleUrl": "https://maps.halkyon.li/styles/dark.json",
  "attribution": "© OpenStreetMap contributors",
  "aboutUrl": "https://halkyon.li/privacy",
  "tileKey": "v1.abc"
}
''';

MapSource _read(String json) =>
    MapSource.fromJson(jsonDecode(json) as Map<String, dynamic>);

void main() {
  group('MapSource', () {
    test("reads map_source.json as Serverpod's client wrote it", () {
      final source = _read(_writtenByServerpod);
      expect(source.name, 'Halkyon');
      expect(source.styleUrl, 'https://maps.halkyon.li/styles/light.json');
      expect(source.darkStyleUrl, 'https://maps.halkyon.li/styles/dark.json');
      expect(source.attribution, '© OpenStreetMap contributors');
      expect(source.aboutUrl, 'https://halkyon.li/privacy');
      expect(source.tileKey, 'v1.abc');
    });

    test('reads one without its optional fields, as OpenFreeMap', () {
      final source = _read(
        '{"__className__": "MapSource", "name": "OpenFreeMap", '
        '"styleUrl": "https://tiles.openfreemap.org/styles/liberty", '
        '"attribution": "OpenFreeMap"}',
      );
      expect(source.darkStyleUrl, isNull);
      expect(source.aboutUrl, isNull);
      expect(source.tileKey, isNull);
    });

    test('writes what it reads back the same, absent fields left out', () {
      final source = _read(_writtenByServerpod);
      expect(_read(jsonEncode(source.toJson())), source);
      const bare = MapSource(
        name: 'A',
        styleUrl: 'https://a',
        attribution: 'A',
      );
      expect(bare.toJson().keys, ['name', 'styleUrl', 'attribution']);
    });

    test('compares by content', () {
      expect(_read(_writtenByServerpod), _read(_writtenByServerpod));
      expect(
        _read(_writtenByServerpod.replaceFirst('v1.abc', 'v1.def')),
        isNot(_read(_writtenByServerpod)),
      );
    });
  });
}
