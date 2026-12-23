import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

// The manifests are pure Dart without dependencies, imported by path as the
// build tool does.
// ignore: avoid_relative_lib_imports, as the build tool imports it (tool/src/companion.dart)
import '../apps/halkyon/halkyone_halkyon_companion/lib/companion_manifest.dart';
import '../tool/src/companion.dart';

/// `tool/companion.dart` (Halkyon's ADR 0047, step 2e): the companion's page
/// and background script put together with each browser's manifest, an
/// extension's folder for each, loaded unpacked or packed for a store.
void main() {
  group("the page's index.html", () {
    test("leaves out the web app's manifest, whose name the extension's "
        'own takes', () {
      const index = '''
<head>
  <link rel="icon" type="image/png" href="favicon.png"/>
  <link rel="manifest" href="manifest.json">
  <script src="flutter_bootstrap.js" async></script>
</head>''';

      final page = companionIndex(index);

      expect(page, isNot(contains('manifest')));
      expect(page, contains('flutter_bootstrap.js'));
      expect(page, contains('favicon.png'));
    });

    test('without the link, as a changed page would be, fails the build '
        'rather than shipping it unchecked', () {
      expect(() => companionIndex('<head></head>'), throwsStateError);
    });
  });

  test("the extension takes the page's build but the web app's manifest, "
      "Flutter's service worker, which its loader never starts here, the "
      "workers' Dart sources and source maps", () {
    expect(
      leftOutOfCompanion([
        'index.html',
        'manifest.json',
        'flutter_service_worker.js',
        'main.dart.wasm',
        'main.dart.mjs',
        'halkyon_worker.dart',
        'db_worker.js.map',
        'assets/AssetManifest.bin',
        'icons/Icon-192.png',
      ], CompanionBrowser.chromium),
      unorderedEquals([
        'manifest.json',
        'flutter_service_worker.js',
        'halkyon_worker.dart',
        'db_worker.js.map',
      ]),
    );
  });

  test('but keeps the page compiled to JavaScript, which the loader takes '
      'with CanvasKit where WebGL is off, as Skwasm needs it (21 Nov '
      '2026)', () {
    for (final browser in CompanionBrowser.values) {
      expect(
        leftOutOfCompanion(['main.dart.js', 'main.dart.wasm'], browser),
        isEmpty,
      );
    }
  });

  const canvasKitBuilds = [
    'canvaskit/canvaskit.js',
    'canvaskit/canvaskit.wasm',
    'canvaskit/canvaskit.js.symbols',
    'canvaskit/chromium/canvaskit.js',
    'canvaskit/chromium/canvaskit.wasm',
    'canvaskit/chromium/canvaskit.js.symbols',
    'canvaskit/webparagraph/canvaskit.wasm',
  ];

  test("each keeps the CanvasKit its browser's loader falls back to where "
      'WebGL is off, as Skwasm draws nothing without it (Firefox on the '
      'runner, 21 Nov 2026): Chromium its own build, Firefox the plain '
      'one', () {
    expect(
      leftOutOfCompanion(canvasKitBuilds, CompanionBrowser.chromium),
      unorderedEquals([
        'canvaskit/canvaskit.js',
        'canvaskit/canvaskit.wasm',
        'canvaskit/canvaskit.js.symbols',
        'canvaskit/chromium/canvaskit.js.symbols',
        'canvaskit/webparagraph/canvaskit.wasm',
      ]),
    );
    expect(
      leftOutOfCompanion(canvasKitBuilds, CompanionBrowser.firefox),
      unorderedEquals([
        'canvaskit/canvaskit.js.symbols',
        'canvaskit/chromium/canvaskit.js',
        'canvaskit/chromium/canvaskit.wasm',
        'canvaskit/chromium/canvaskit.js.symbols',
        'canvaskit/webparagraph/canvaskit.wasm',
      ]),
    );
  });

  const skwasmBuilds = [
    'canvaskit/skwasm.js',
    'canvaskit/skwasm.wasm',
    'canvaskit/skwasm.js.symbols',
    'canvaskit/skwasm_heavy.js',
    'canvaskit/skwasm_heavy.wasm',
    'canvaskit/skwasm_heavy.js.symbols',
    'canvaskit/wimp.js',
    'canvaskit/wimp.wasm',
    'canvaskit/wimp.js.symbols',
  ];

  test("Chromium's keeps Skwasm alone of its builds, which Flutter's loader "
      "takes where the browser decodes images and has Chromium's break "
      'iterator, and leaves out every symbols file', () {
    expect(
      leftOutOfCompanion(skwasmBuilds, CompanionBrowser.chromium),
      unorderedEquals([
        'canvaskit/skwasm.js.symbols',
        'canvaskit/skwasm_heavy.js',
        'canvaskit/skwasm_heavy.wasm',
        'canvaskit/skwasm_heavy.js.symbols',
        'canvaskit/wimp.js',
        'canvaskit/wimp.wasm',
        'canvaskit/wimp.js.symbols',
      ]),
    );
  });

  test("Firefox's keeps the heavy build alone, which the loader takes "
      "without Chromium's break iterator, as in Firefox, and Wimp in "
      'neither, which it takes only when asked to', () {
    expect(
      leftOutOfCompanion(skwasmBuilds, CompanionBrowser.firefox),
      unorderedEquals([
        'canvaskit/skwasm.js',
        'canvaskit/skwasm.wasm',
        'canvaskit/skwasm.js.symbols',
        'canvaskit/skwasm_heavy.js.symbols',
        'canvaskit/wimp.js',
        'canvaskit/wimp.wasm',
        'canvaskit/wimp.js.symbols',
      ]),
    );
  });

  test("its version is Halkyon's, from the app's pubspec", () {
    expect(
      companionVersion('name: halkyone_halkyon_flutter\nversion: 0.24.0+30\n'),
      '0.24.0+30',
    );
  });

  group('putting it together', () {
    late Directory temp;
    late Directory page;
    late File background;

    setUp(() {
      temp = Directory.systemTemp.createTempSync('companion_test');
      page = Directory(p.join(temp.path, 'page'))..createSync();
      File(p.join(page.path, 'index.html')).writeAsStringSync(
        '<link rel="manifest" href="manifest.json">\n<script src="a.js">',
      );
      File(p.join(page.path, 'manifest.json')).writeAsStringSync('{"pwa":1}');
      File(p.join(page.path, 'main.dart.wasm')).writeAsStringSync('wasm');
      File(p.join(page.path, 'main.dart.mjs')).writeAsStringSync('mjs');
      File(p.join(page.path, 'main.dart.js')).writeAsStringSync('js');
      Directory(p.join(page.path, 'canvaskit')).createSync();
      for (final renderer in _renderers) {
        File(p.join(page.path, 'canvaskit', renderer)).writeAsStringSync('r');
      }
      File(p.join(page.path, 'canvaskit', 'canvaskit.js'))
          .writeAsStringSync('ck');
      File(p.join(page.path, 'canvaskit', 'canvaskit.wasm'))
          .writeAsStringSync('ck');
      Directory(p.join(page.path, 'canvaskit', 'chromium')).createSync();
      for (final file in ['canvaskit.js', 'canvaskit.wasm']) {
        File(p.join(page.path, 'canvaskit', 'chromium', file))
            .writeAsStringSync('ckc');
      }
      Directory(p.join(page.path, 'assets')).createSync();
      File(p.join(page.path, 'assets', 'FontManifest.json'))
          .writeAsStringSync('[]');
      File(p.join(page.path, 'halkyon_worker.dart')).writeAsStringSync('//');
      background = File(p.join(temp.path, 'background.js'))
        ..writeAsStringSync('bg');
    });

    tearDown(() => temp.deleteSync(recursive: true));

    test('writes a folder for each browser with the page, the background '
        "script and that browser's manifest", () {
      final output = p.join(temp.path, 'out');

      final folders = assembleCompanion(
        page: page.path,
        background: background.path,
        output: output,
        version: '0.24.0+30',
        instance: Uri.parse('https://halkyon.li/'),
      );

      expect(folders, {
        'chromium': p.join(output, 'chromium'),
        'firefox': p.join(output, 'firefox'),
      });
      for (final folder in folders.values) {
        String read(String path) =>
            File(p.join(folder, path)).readAsStringSync();
        expect(read('main.dart.wasm'), 'wasm');
        expect(read('main.dart.mjs'), 'mjs');
        expect(read('main.dart.js'), 'js');
        expect(read('assets/FontManifest.json'), '[]');
        expect(read('background.js'), 'bg');
        expect(read('index.html'), isNot(contains('manifest')));
        expect(
          File(p.join(folder, 'halkyon_worker.dart')).existsSync(),
          isFalse,
        );
        final manifest = jsonDecode(read('manifest.json')) as Map;
        expect(manifest['version'], '0.24.0');
        expect(manifest['host_permissions'], ['https://halkyon.li/*']);
      }
      final chromium = jsonDecode(
        File(p.join(folders['chromium']!, 'manifest.json')).readAsStringSync(),
      ) as Map;
      expect(chromium, contains('side_panel'));
      for (final (browser, kept, leftOut) in [
        ('chromium', 'skwasm', 'skwasm_heavy'),
        ('firefox', 'skwasm_heavy', 'skwasm'),
      ]) {
        final canvaskit = p.join(folders[browser]!, 'canvaskit');
        for (final suffix in ['.js', '.wasm']) {
          expect(
            File(p.join(canvaskit, '$kept$suffix')).readAsStringSync(),
            'r',
          );
          expect(
            File(p.join(canvaskit, '$leftOut$suffix')).existsSync(),
            isFalse,
          );
        }
      }
      // Each keeps the CanvasKit its loader falls back to without WebGL.
      for (final (browser, kept, leftOut) in [
        ('chromium', 'chromium/canvaskit', 'canvaskit'),
        ('firefox', 'canvaskit', 'chromium/canvaskit'),
      ]) {
        final canvaskit = p.join(folders[browser]!, 'canvaskit');
        for (final suffix in ['.js', '.wasm']) {
          expect(
            File(p.join(canvaskit, '$kept$suffix')).existsSync(),
            isTrue,
            reason: '$browser keeps $kept$suffix',
          );
          expect(
            File(p.join(canvaskit, '$leftOut$suffix')).existsSync(),
            isFalse,
            reason: '$browser leaves out $leftOut$suffix',
          );
        }
      }
      final firefox = jsonDecode(
        File(p.join(folders['firefox']!, 'manifest.json')).readAsStringSync(),
      ) as Map;
      expect(firefox, contains('sidebar_action'));
    });

    test('a build before it is replaced whole, so nothing of it stays', () {
      final output = p.join(temp.path, 'out');
      final stale = File(p.join(output, 'firefox', 'stale.js'))
        ..createSync(recursive: true);

      assembleCompanion(
        page: page.path,
        background: background.path,
        output: output,
        version: '0.24.0',
        instance: Uri.parse('https://halkyon.li/'),
      );

      expect(stale.existsSync(), isFalse);
    });

    for (final missing in [
      'main.dart.wasm',
      'main.dart.mjs',
      'canvaskit/skwasm.wasm',
      'canvaskit/skwasm_heavy.js',
    ]) {
      test('a page without $missing, as a build compiled otherwise would be, '
          'fails rather than going out unable to start', () {
        File(p.join(page.path, missing)).deleteSync();

        expect(
          () => assembleCompanion(
            page: page.path,
            background: background.path,
            output: p.join(temp.path, 'out'),
            version: '0.24.0',
            instance: Uri.parse('https://halkyon.li/'),
          ),
          throwsStateError,
        );
      });
    }

    test("Chromium's manifest carries the companion's public key, fixing "
        "its ID wherever it is loaded from (Halkyon's ADR 0047, D11)", () {
      final folders = assembleCompanion(
        page: page.path,
        background: background.path,
        output: p.join(temp.path, 'out'),
        version: '0.24.0',
        instance: Uri.parse('https://halkyon.li/'),
      );

      final manifest = jsonDecode(
        File(p.join(folders['chromium']!, 'manifest.json')).readAsStringSync(),
      ) as Map;
      expect(manifest['key'], chromiumPublicKey);
    });
  });
}

/// Skwasm's two builds, which the page loads in place of CanvasKit.
const _renderers = [
  'skwasm.js',
  'skwasm.wasm',
  'skwasm_heavy.js',
  'skwasm_heavy.wasm',
];
