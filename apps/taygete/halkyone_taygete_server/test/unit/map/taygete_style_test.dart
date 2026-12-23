import 'dart:convert';
import 'dart:io';

import 'package:halkyone_taygete_server/src/map/taygete_style.dart';
import 'package:test/test.dart';

/// Taygete's style for the instance's own tiles (ADR 0030, D50). The app's
/// tests read the copies this test keeps in its fixtures with
/// vector_tile_renderer, which takes them without a warning; run with
/// `UPDATE_STYLE_FIXTURES=1` after changing the style.
void main() {
  const tiles = 'https://taygete.example.org/tiles/europe/{z}/{x}/{y}.mvt';

  /// Protomaps' basemap's layers, schema v4.
  const schema = {
    'boundaries',
    'buildings',
    'earth',
    'landcover',
    'landuse',
    'places',
    'pois',
    'roads',
    'transit',
    'water',
  };

  test('reads the tiles given, at zooms 0 to 15, with their credit', () {
    final style = taygeteStyle(tiles: tiles, dark: false);
    final source =
        (style['sources']! as Map<String, Object?>)['protomaps']!
            as Map<String, Object?>;
    expect(source['tiles'], [tiles]);
    expect(source['maxzoom'], 15);
    expect(source['attribution'], contains('OpenStreetMap'));
  });

  test("each layer reads one of the schema's layers, its ids unique", () {
    for (final dark in [false, true]) {
      final layers =
          (taygeteStyle(tiles: tiles, dark: dark)['layers']! as List<Object?>)
              .cast<Map<String, Object?>>();
      expect({
        for (final layer in layers) layer['id'],
      }, hasLength(layers.length));
      for (final layer in layers.skip(1)) {
        expect(
          schema,
          contains(layer['source-layer']),
          reason: '${layer['id']}',
        );
      }
    }
  });

  test("names come in the app's language where the tiles have it, else as "
      'they are', () {
    String names(String? language) => jsonEncode(
      taygeteStyle(tiles: tiles, dark: false, language: language)['layers'],
    );
    expect(names('de'), contains('name:de'));
    expect(names('en'), contains('name:en'));
    expect(names('fr'), isNot(contains('name:')));
    expect(names(null), isNot(contains('name:')));
  });

  test("the app's fixtures are the style as it is", () {
    final fixtures = {
      'taygete_style_light_de.json': taygeteStyle(
        tiles: tiles,
        dark: false,
        language: 'de',
      ),
      'taygete_style_dark.json': taygeteStyle(tiles: tiles, dark: true),
    };
    for (final MapEntry(key: name, value: style) in fixtures.entries) {
      final file = File('../halkyone_taygete_flutter/test/fixtures/map/$name');
      final json = '${const JsonEncoder.withIndent('  ').convert(style)}\n';
      if (Platform.environment['UPDATE_STYLE_FIXTURES'] == '1') {
        file.writeAsStringSync(json);
      }
      expect(
        // as git keeps it: a Windows checkout's line endings read as LF
        file.existsSync()
            ? file.readAsStringSync().replaceAll('\r\n', '\n')
            : null,
        json,
        reason: '$name: run with UPDATE_STYLE_FIXTURES=1',
      );
    }
  });
}
