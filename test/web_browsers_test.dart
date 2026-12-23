import 'dart:io';

import 'package:test/test.dart';

import '../tool/src/browser_tests.dart';
import '../tool/src/web_browsers.dart';

/// The browsers CI runs the browser tests in, and how check.dart finds and
/// judges those tests (Halkyon's ADR 0046, D23).
void main() {
  group('The browsers', () {
    test('are pinned by their SHA-256, over HTTPS', () {
      for (final browser in WebBrowser.values) {
        final download = browser.download;
        expect(download.url, startsWith('https://'), reason: download.name);
        expect(
          download.sha256,
          matches(RegExp(r'^[0-9a-f]{64}$')),
          reason: download.name,
        );
      }
    });

    test('are named as package:test names them, each at most once', () {
      expect(browsersNamed('chrome,firefox'), [
        WebBrowser.chrome,
        WebBrowser.firefox,
      ]);
      expect(browsersNamed(' firefox '), [WebBrowser.firefox]);
      expect(browsersNamed('firefox,firefox'), [WebBrowser.firefox]);
      for (final wrong in ['', 'safari', 'chrome,', 'Chrome']) {
        expect(
          () => browsersNamed(wrong),
          throwsFormatException,
          reason: wrong,
        );
      }
    });

    test("Chrome runs without its own sandbox, which the runner's unit "
        "doesn't let it make, its path quoted", () {
      expect(
        chromeWithoutSandbox("/cache/it's/chrome"),
        '#!/bin/sh\n'
        "exec '/cache/it'\\''s/chrome' --no-sandbox \"\$@\"\n",
      );
    });

    test('Firefox runs headless, on a machine without a display', () {
      expect(WebBrowser.firefox.environment('/f/firefox'), {
        'FIREFOX_EXECUTABLE': '/f/firefox',
        'MOZ_HEADLESS': '1',
      });
      expect(WebBrowser.chrome.environment('/c/chrome'), {
        'CHROME_EXECUTABLE': '/c/chrome',
      });
    });

    test("the system's libraries a browser lacks are named, from ldd", () {
      expect(
        missingLibraries(
          '\tlinux-vdso.so.1 (0x00007ffd)\n'
          '\tlibnss3.so => not found\n'
          '\tlibc.so.6 => /lib/x86_64-linux-gnu/libc.so.6 (0x00007f)\n'
          '\tlibgbm.so.1 => not found\n'
          '\tlibnss3.so => not found\n',
        ),
        ['libgbm.so.1', 'libnss3.so'],
      );
    });
  });

  group('The browser tests', () {
    test("are the files marked @TestOn('browser'), by their package", () {
      expect(
        browserTestsByPackage(
          {
            'packages/a/test/web_test.dart':
                "@TestOn('browser')\nlibrary;\n\nimport 'x.dart';\n",
            'packages/a/test/vm_test.dart': "import 'x.dart';\n",
            'packages/a/test/deep/more_test.dart':
                '// Why.\n@TestOn("browser")\nlibrary;\n',
            'packages/a/test/support/helper.dart': "@TestOn('browser')\n",
            'packages/ab/test/b_test.dart': "@TestOn('browser')\n",
            // A mention past the imports is no annotation.
            'packages/c/test/c_test.dart':
                "import 'x.dart';\n// @TestOn('browser')\n",
            'packages/d/test/d_test.dart': "@TestOn('vm')\n",
          },
          ['packages/a', 'packages/ab', 'packages/c', 'packages/d'],
        ),
        {
          'packages/a': ['test/deep/more_test.dart', 'test/web_test.dart'],
          'packages/ab': ['test/b_test.dart'],
        },
      );
    });

    test('found in this workspace, among them those the READMEs name', () {
      final listed = Process.runSync('git', [
        'ls-files',
        '*_test.dart',
      ]).stdout.toString().trim().split('\n');
      final packages = Process.runSync('git', ['ls-files', '*pubspec.yaml'])
          .stdout
          .toString()
          .trim()
          .split('\n')
          .map(File.new)
          .map((pubspec) => pubspec.parent.path);
      final found = browserTestsByPackage({
        for (final path in listed) path: File(path).readAsStringSync(),
      }, packages);

      expect(found['packages/halkyone_browser'], [
        'test/indexed_db_person_places_test.dart',
        'test/sqlite3_web_databases_test.dart',
        'test/web_crypto_sealer_test.dart',
        'test/web_worker_test.dart',
      ]);
      expect(found['packages/halkyone_app'], ['test/crypto_worker_test.dart']);
      expect(found['packages/halkyone_core'], [
        'test/documents/indexed_db_documents_test.dart',
      ]);
      expect(found['apps/halkyon/halkyone_halkyon_flutter'], [
        'test/halkyon_worker_test.dart',
      ]);
    });

    test('fail where any skips: in these, a skip is a missing build', () {
      const report = '''
{"type":"start","protocolVersion":"0.1.1"}
{"test":{"id":1,"name":"loading test/a_test.dart"},"type":"testStart"}
{"testID":1,"result":"success","skipped":false,"hidden":true,"type":"testDone"}
{"test":{"id":2,"name":"opens a database"},"type":"testStart"}
{"testID":2,"result":"success","skipped":true,"hidden":false,"type":"testDone"}
{"test":{"id":3,"name":"seals a document"},"type":"testStart"}
{"testID":3,"result":"success","skipped":false,"hidden":false,"type":"testDone"}
{"success":true,"type":"done"}
''';
      expect(skippedTests(report), ['opens a database']);
      expect(
        skippedTests(report.replaceAll('"skipped":true', '"skipped":false')),
        isEmpty,
      );
    });

    test('run in CI in Chrome and Firefox alike', () {
      expect(
        File('.github/workflows/ci.yaml').readAsStringSync(),
        contains('dart run tool/check.dart --browsers=chrome,firefox'),
      );
    });
  });
}
