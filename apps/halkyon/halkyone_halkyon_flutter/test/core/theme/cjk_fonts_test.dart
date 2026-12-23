import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/cjk_fonts.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_theme.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Loads the bundled font [family] from [files], as the app does at start.
Future<void> load(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(rootBundle.load(file));
  }
  await loader.load();
}

/// How many pixels [text] inks in [family] at [weight]: heavier strokes ink
/// more.
Future<int> ink(String text, String family, FontWeight weight) async {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: family,
        fontSize: 40,
        fontWeight: weight,
        color: const Color(0xFF000000),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder), Offset.zero);
  final image = await recorder.endRecording().toImage(
    painter.width.ceil(),
    painter.height.ceil(),
  );
  final pixels = (await image.toByteData())!;
  var inked = 0;
  for (var alpha = 3; alpha < pixels.lengthInBytes; alpha += 4) {
    if (pixels.getUint8(alpha) > 128) {
      inked++;
    }
  }
  return inked;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test("the theme sets text in halkyone_ui's Noto Sans, with Noto Sans JP "
      'for what it lacks', () {
    for (final brightness in Brightness.values) {
      final style = halkyonTheme(brightness).textTheme.bodyLarge!;
      expect(style.fontFamily, 'packages/halkyone_ui/Noto Sans');
      expect(style.fontFamilyFallback, [
        'Noto Sans JP',
        'Noto Sans SC',
        'Noto Sans TC',
        'Noto Sans KR',
      ]);
    }
  });

  test('the app bundles every font the theme names', () async {
    final manifest = jsonDecode(
      await rootBundle.loadString('FontManifest.json'),
    ) as List<dynamic>;
    final families = {
      for (final font in manifest.cast<Map<String, dynamic>>())
        font['family'] as String,
    };

    expect(families, containsAll([appFontFamily, ...appFontFallback]));
  });

  test('each bundled font draws every weight from its one file', () async {
    await load(appFontFamily, [
      'packages/halkyone_ui/assets/fonts/NotoSans-Variable.ttf',
    ]);
    for (final region in ['JP', 'SC', 'TC', 'KR']) {
      await load('Noto Sans $region', [
        'assets/fonts/NotoSans$region-Variable.otf',
      ]);
    }

    for (final (family, text) in [
      (appFontFamily, 'Ἀθῆναι Halkyon'),
      ('Noto Sans JP', '日本語のかな'),
      ('Noto Sans SC', '我们说中文'),
      ('Noto Sans TC', '我們說中文'),
      ('Noto Sans KR', '한국어 공부'),
    ]) {
      final regular = await ink(text, family, FontWeight.w400);
      final bold = await ink(text, family, FontWeight.w700);
      expect(bold, greaterThan(regular * 1.2), reason: family);
    }
  });

  test(
    'each CJK family is loaded from the file the pubspec bundles it in',
    () async {
      final manifest = (jsonDecode(
        await rootBundle.loadString('FontManifest.json'),
      ) as List<dynamic>).cast<Map<String, dynamic>>();

      expect(cjkFontFiles.keys, appFontFallback);
      for (final MapEntry(key: family, value: file) in cjkFontFiles.entries) {
        final font = manifest.singleWhere((font) => font['family'] == family);
        expect(
          [
            for (final asset
                in (font['fonts'] as List<dynamic>)
                    .cast<Map<String, dynamic>>())
              asset['asset'],
          ],
          [file],
          reason: family,
        );
      }
    },
  );

  group('in a browser, where the build leaves them out of its font manifest '
      '(D20)', () {
    test(
      'a font is loaded the first time it is needed, and only then',
      () async {
        final loaded = <(String, String)>[];
        LazyCjkFonts((family, file) async {
            loaded.add((family, file));
          })
          ..need('Noto Sans KR')
          ..need('Noto Sans KR');
        await pumpEventQueue();

        expect(loaded, [
          ('Noto Sans KR', 'assets/fonts/NotoSansKR-Variable.otf'),
        ]);
      },
    );

    test('a family that is no CJK font of the app loads nothing', () async {
      final loaded = <String>[];
      LazyCjkFonts((family, file) async => loaded.add(family))
          .need('Comic Sans');
      await pumpEventQueue();

      expect(loaded, isEmpty);
    });

    test(
      'a font that failed to load is tried again when next needed',
      () async {
        var attempts = 0;
        final fonts = LazyCjkFonts((family, file) async {
          attempts++;
          if (attempts == 1) {
            throw const SocketishFailure();
          }
        })..need('Noto Sans JP');
        await pumpEventQueue();
        fonts.need('Noto Sans JP');
        await pumpEventQueue();
        fonts.need('Noto Sans JP');
        await pumpEventQueue();

        expect(attempts, 2);
      },
    );
  });

  test('on a device, where every font is bundled and registered, nothing '
      'is loaded', () {
    // Nothing to observe but that it asks for nothing and throws nothing.
    const BundledCjkFonts().need('Noto Sans JP');
  });

  test(
    "the fonts' licences, Lucide's among them, join the licence list",
    () async {
      registerFontLicenses();
      registerCjkFontLicenses();

      final packages = {
        await for (final entry in LicenseRegistry.licenses) ...entry.packages,
      };
      expect(
        packages,
        containsAll([
          'Lucide',
          'Noto Sans',
          'Noto Sans JP',
          'Noto Sans SC',
          'Noto Sans TC',
          'Noto Sans KR',
        ]),
      );
    },
  );
}

/// A failed download, as a font's fetch may fail.
final class const SocketishFailure() implements Exception;
