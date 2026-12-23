import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../tool/src/release/app_release.dart';
import '../../tool/src/release/apps.dart';
import '../../tool/src/release/version.dart';
import '../../tool/src/release/web_build.dart';
import '../../tool/src/web_workers.dart';
import '../text.dart';
import 'fixtures.dart';

void main() {
  test(
    "an app's web build is published as an archive named by its version",
    () {
      expect(
        testApp.webArchiveFile(const Version(0, 19, 0)),
        'halkyon-notes-web-0.19.0.tar.gz',
      );
    },
  );

  test("a web app's origin must be an HTTPS origin", () {
    expect(testApp.problems(), isEmpty);
    expect(
      testApp
          .copyWith(
            web: const WebRelease(
              origin: 'http://app.notes.halkyon.eu',
              workers: ['crypto_worker'],
            ),
          )
          .problems(),
      contains(
        "The web app's origin http://app.notes.halkyon.eu isn't an HTTPS "
        'origin.',
      ),
    );
    expect(
      testApp
          .copyWith(
            web: const WebRelease(
              origin: 'https://app.notes.halkyon.eu/',
              workers: ['crypto_worker'],
            ),
          )
          .problems(),
      contains(
        "The web app's origin https://app.notes.halkyon.eu/ isn't an HTTPS "
        'origin.',
      ),
    );
  });

  test("the build's list names every file by its SHA-256, sorted by path, "
      'as sha256sum checks it', () {
    expect(
      buildList({
        'main.dart.wasm': 'bb',
        'assets/a.png': 'aa',
        'index.html': 'cc',
      }),
      'aa  assets/a.png\n'
      'cc  index.html\n'
      'bb  main.dart.wasm\n',
    );
  });

  test("the build's hash is its list's SHA-256", () {
    const list = 'aa  index.html\n';
    expect(buildHash(list), sha256.convert(utf8.encode(list)).toString());
  });

  test("the Dart sources Flutter copies from web/ and source maps aren't "
      'served', () {
    expect(
      leftOutOfBuild([
        'index.html',
        'halkyon_worker.dart',
        'halkyon_worker.dart.js',
        'db_worker.js.map',
        'assets/packages/x/lib.dart',
        'main.dart.wasm',
      ]),
      ['halkyon_worker.dart', 'db_worker.js.map'],
    );
  });

  test('the fonts an app leaves out are dropped from the font manifest, '
      'which the page fetches whole at start (D20)', () {
    const manifest =
        '[{"family":"MaterialIcons","fonts":[{"asset":"fonts/M.otf"}]},'
        '{"family":"Noto Sans JP","fonts":[{"asset":"assets/fonts/JP.otf"}]},'
        '{"family":"Noto Sans KR","fonts":[{"asset":"assets/fonts/KR.otf"}]}]';

    expect(
      jsonDecode(fontManifestWithout(manifest, const ['Noto Sans JP'])),
      <Object>[
        {
          'family': 'MaterialIcons',
          'fonts': [
            {'asset': 'fonts/M.otf'},
          ],
        },
        {
          'family': 'Noto Sans KR',
          'fonts': [
            {'asset': 'assets/fonts/KR.otf'},
          ],
        },
      ],
    );
    expect(fontManifestWithout(manifest, const []), manifest);
  });

  test('a font to load later that the manifest lacks fails the release: '
      'renamed, it would be fetched at start again unnoticed', () {
    expect(
      () => fontManifestWithout('[]', const ['Noto Sans JP']),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('Noto Sans JP'),
        ),
      ),
    );
  });

  test('each font a web app leaves out is one its build bundles: the '
      "app's own from its pubspec, a package's from that package's", () {
    final packages = _packageRoots();
    for (final app in releasedApps.values) {
      for (final family in app.web?.fontsLeftOut ?? const <String>[]) {
        final (pubspec, name) = switch (family.split('/')) {
          ['packages', final package, final name] => (
            p.join(packages[package]!, 'pubspec.yaml'),
            name,
          ),
          _ => (app.pubspec, family),
        };
        expect(
          File(pubspec).readTextSync(),
          contains('- family: $name\n'),
          reason: '${app.id}: $family',
        );
      }
    }
  });

  test("every web app leaves out Lucide's weighted families, which no code "
      'uses (D20)', () {
    for (final app in releasedApps.values) {
      if (app.web case final web?) {
        expect(
          web.fontsLeftOut,
          containsAll(unusedLucideFonts),
          reason: app.id,
        );
      }
    }
    expect(unusedLucideFonts, hasLength(6));
  });

  test("no code uses an icon of Lucide's weighted families, which the web "
      'builds leave out: it would show blank in a browser', () {
    final weighted = RegExp(r'LucideIcons\.\w+?[1-6]00(Dir)?\b');
    final sources = [
      for (final root in [Directory('apps'), Directory('packages')])
        ...root
            .listSync(recursive: true)
            .whereType<File>()
            .where(
              (file) =>
                  file.path.endsWith('.dart') &&
                  !file.path.contains('/build/') &&
                  !file.path.contains('/.dart_tool/'),
            ),
    ];
    expect(sources, isNotEmpty);
    for (final file in sources) {
      expect(
        weighted.allMatches(file.readTextSync()).map((match) => match[0]),
        isEmpty,
        reason: file.path,
      );
    }
  });

  test("each web app's page lets Firefox run its WebAssembly build, which "
      "Flutter's own bootstrap gives Chromium alone (D21)", () {
    for (final app in releasedApps.values) {
      if (app.web == null) {
        continue;
      }
      final bootstrap = File(
        p.join(app.flutterPackage, 'web', 'flutter_bootstrap.js'),
      );
      expect(bootstrap.existsSync(), isTrue, reason: app.id);
      final script = bootstrap.readTextSync();
      expect(
        script,
        contains('wasmAllowList: {blink: true, gecko: true}'),
        reason: app.id,
      );
      expect(script, contains('{{flutter_js}}'), reason: app.id);
      expect(script, contains('{{flutter_build_config}}'), reason: app.id);
    }
  });

  test("each app's web app names workers there are, and its origin is "
      'HTTPS', () {
    for (final app in releasedApps.values) {
      if (app.web case final web?) {
        expect(webWorkersNamed(web.workers), isNotEmpty, reason: app.id);
        expect(web.workers, contains('crypto_worker'), reason: app.id);
        expect(web.isHttpsOrigin, isTrue, reason: app.id);
      }
    }
  });
}

/// Each package's folder, as the workspace's package config resolves it.
Map<String, String> _packageRoots() {
  final config = jsonDecode(
    File('.dart_tool/package_config.json').readTextSync(),
  ) as Map<String, dynamic>;
  final base = Uri.file('${Directory.current.path}/.dart_tool/');
  return {
    for (final package
        in (config['packages'] as List<dynamic>).cast<Map<String, dynamic>>())
      package['name'] as String: base
          .resolve(package['rootUri'] as String)
          .toFilePath(),
  };
}
