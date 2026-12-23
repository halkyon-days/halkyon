import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/map_style.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/model/map_source.dart';
import 'package:vector_tile_renderer/vector_tile_renderer.dart';

/// Taygete's style for the instance's own tiles (ADR 0030, D50), as its
/// server makes it (the fixtures its tests keep), read by the renderer
/// without a warning; and which style and key a source's requests take.
void main() {
  for (final name in [
    'taygete_style_light_de.json',
    'taygete_style_dark.json',
  ]) {
    test(
      '$name: vector_tile_renderer reads each layer, warning of nothing',
      () {
        final style = jsonDecode(
          File('test/fixtures/map/$name').readAsStringSync(),
        ) as Map<String, dynamic>;
        final warnings = <String>[];
        final theme = ThemeReader(logger: _Warnings(warnings)).read(style);

        expect(warnings, isEmpty);
        expect(theme.layers, hasLength((style['layers'] as List).length));
      },
    );
  }

  const own = MapSource(
    name: 'taygete.example.org',
    styleUrl: 'https://taygete.example.org/map/style/light.json',
    darkStyleUrl: 'https://taygete.example.org/map/style/dark.json',
    attribution: '© OpenStreetMap contributors · Protomaps',
    tileKey: 'm1.20000.mac',
  );
  const provider = MapSource(
    name: 'MapTiler',
    styleUrl: 'https://api.maptiler.com/maps/outdoor-v2/style.json?key=k',
    attribution: '© MapTiler',
  );

  test("the instance's own: dark in a dark theme, in the app's language, "
      'its tiles asked for with its key', () {
    expect(
      styleUrlOf(own, dark: true, language: 'de'),
      'https://taygete.example.org/map/style/dark.json?lang=de',
    );
    expect(styleUrlOf(own), own.styleUrl);
    expect(tileHeadersOf(own), {'authorization': 'Bearer m1.20000.mac'});
  });

  test(
    "a provider's: its one style as given, and no key of the instance's",
    () {
      expect(
        styleUrlOf(provider, dark: true, language: 'de'),
        provider.styleUrl,
      );
      expect(tileHeadersOf(provider), isNull);
    },
  );

  group("a provider's places in the app's language (D63)", () {
    // OpenFreeMap's Liberty, as it labels places: English, else the name
    // on the spot.
    final liberty = {
      'version': 8,
      'layers': [
        {
          'id': 'poi',
          'type': 'symbol',
          'paint': {'text-color': '#333333'},
          'layout': {
            'text-field': [
              'case',
              ['has', 'name:nonlatin'],
              [
                'concat',
                ['get', 'name:latin'],
                '\n',
                ['get', 'name:nonlatin'],
              ],
              [
                'coalesce',
                ['get', 'name_en'],
                ['get', 'name'],
              ],
            ],
          },
        },
        {
          'id': 'old',
          'type': 'symbol',
          'paint': {'text-color': '#333333'},
          'layout': {'text-field': '{name_en}'},
        },
        {
          'id': 'road-ref',
          'type': 'symbol',
          'paint': {'text-color': '#333333'},
          'layout': {
            'text-field': [
              'to-string',
              ['get', 'ref'],
            ],
          },
        },
        {'id': 'water', 'type': 'fill'},
      ],
    };

    test('in German, the German name before the name on the spot', () {
      final german = labelledIn(liberty, 'de');
      final layers = german['layers']! as List<Object?>;
      expect(
        jsonEncode((layers[0]! as Map)['layout']),
        contains('["coalesce",["get","name:de"],["get","name"]]'),
      );
      expect(
        ((layers[1]! as Map)['layout'] as Map)['text-field'],
        '{name:de}',
      );
      expect(
        jsonEncode(layers[2]),
        jsonEncode((liberty['layers']! as List)[2]),
      );
      expect(
        jsonEncode(layers[3]),
        jsonEncode((liberty['layers']! as List)[3]),
      );
      expect(jsonEncode(liberty), contains('name_en'), reason: 'unchanged');
    });

    test('in English, as the style has it; read without a warning', () {
      expect(jsonEncode(labelledIn(liberty, 'en')), jsonEncode(liberty));
      final warnings = <String>[];
      ThemeReader(
        logger: _Warnings(warnings),
      ).read(labelledIn(liberty, 'de'));
      expect(warnings, isEmpty);
    });
  });
}

class _Warnings(final List<String> _warnings) implements Logger {
  @override
  void log(MessageFunction message) {}

  @override
  void warn(MessageFunction message) => _warnings.add(message());
}
