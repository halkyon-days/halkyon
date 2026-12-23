import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

// The manifests are pure Dart without dependencies, imported by path as the
// build tool does.
// ignore: avoid_relative_lib_imports, as the build tool imports it (tool/src/companion.dart)
import '../apps/halkyon/halkyone_halkyon_companion/lib/companion_manifest.dart';
import '../tool/src/companion_browsers.dart';

/// What the check of the companion in the browsers (Halkyon's ADR 0047,
/// step 2e) works out before it opens them.
void main() {
  test("Chromium's ID of an extension without a key is its folder's path "
      'hashed, written with the letters a to p', () {
    // As Chrome for Testing named the build's folder on 19 Nov 2026, the home
    // folder's name since made neutral, its ID worked out as Chromium does.
    expect(
      chromiumExtensionId(
        '/home/ada/project-halkyon/halkyon/build/companion/chromium',
      ),
      'iahijmpmngpjgindelhhdjhbgpiakino',
    );
  });

  test("Chromium's ID of an extension with a key is the key hashed, "
      'wherever it is loaded from: the companion is always the one the '
      "instance sends its sign-in back to (Halkyon's ADR 0047, D11)", () {
    for (final folder in ['/a/chromium', '/b/elsewhere']) {
      expect(
        chromiumExtensionId(folder, key: chromiumPublicKey),
        'fgdgbnpfnlbaihlkcbhleecpegbhccje',
      );
    }
  });

  test("the check's Firefox can be told to go without WebGL, as on the "
      'runner and in a Firefox set to protect its privacy, and keeps it '
      'otherwise', () {
    expect(
      firefoxProfilePrefs(webGl: false),
      contains('user_pref("webgl.disabled", true);\n'),
    );
    expect(firefoxProfilePrefs(), isNot(contains('webgl')));
  });

  test("Firefox's profile fixes the companion's address", () {
    final prefs = firefoxProfilePrefs();
    final value = RegExp(
      r'^user_pref\("extensions\.webextensions\.uuids", (".*")\);$',
    ).firstMatch(prefs.trim())!.group(1)!;

    expect(jsonDecode(jsonDecode(value) as String), {
      'companion@halkyon.li': firefoxCompanionUuid,
    });
  });

  test('the first screen is looked for in the text semantics put in the '
      'page, not in its pixels', () {
    expect(companionDrawn, contains('flt-semantics-placeholder'));
    expect(companionDrawn, contains('Another instance'));
  });

  group("the page's console, told where its first screen never shows (CI's "
      'Firefox, 20 Nov 2026, said nothing more)', () {
    test("Firefox's log entries, through WebDriver BiDi", () {
      expect(
        pageLogLine({
          'type': 'event',
          'method': 'log.entryAdded',
          'params': {
            'type': 'javascript',
            'level': 'error',
            'text': 'CompileError: wasm validation error',
          },
        }),
        'error: CompileError: wasm validation error',
      );
      expect(
        pageLogLine({
          'type': 'event',
          'method': 'log.entryAdded',
          'params': {'type': 'console', 'level': 'info', 'text': 'started'},
        }),
        'info: started',
      );
    });

    test("Chrome's console calls and exceptions, through the DevTools "
        'protocol', () {
      expect(
        pageLogLine({
          'method': 'Runtime.consoleAPICalled',
          'params': {
            'type': 'warning',
            'args': [
              {'type': 'string', 'value': 'slow'},
              {'type': 'number', 'value': 3},
            ],
          },
        }),
        'warning: slow 3',
      );
      expect(
        pageLogLine({
          'method': 'Runtime.exceptionThrown',
          'params': {
            'exceptionDetails': {
              'text': 'Uncaught',
              'exception': {'description': 'TypeError: x is null'},
            },
          },
        }),
        'exception: TypeError: x is null',
      );
    });

    test('anything else is no line', () {
      expect(pageLogLine({'id': 3, 'result': <String, Object?>{}}), isNull);
      expect(
        pageLogLine({'method': 'Target.attachedToTarget', 'params': {}}),
        isNull,
      );
    });
  });

  group("the browser's own output", () {
    // A pipe holds 64 KB on Linux: a browser writing more to one nobody
    // reads blocks, and its page with it (Firefox on the runner, 20 Nov
    // 2026, its sandbox's complaints never read).
    test('is read as it comes, so a browser writing much never blocks on '
        'it', () async {
      // Everything on one stream: the two are read apart, so a line on
      // stdout may come while stderr's backlog is read and be pushed out
      // of the last lines (CI, 22 Nov 2026, on a busy host).
      final process = await Process.start('sh', [
        '-c',
        r'i=0; while [ $i -lt 20000 ]; do echo "warning $i" >&2; i=$((i+1)); done; echo done >&2',
      ]);
      final output = BrowserOutput(process);

      expect(await process.exitCode.timeout(const Duration(seconds: 30)), 0);
      await output.done;
      expect(output.lastLines, hasLength(BrowserOutput.kept));
      expect(output.lastLines, contains('warning 19999'));
      expect(output.lastLines, contains('done'));
    });

    test('keeps every line while there are few', () async {
      final process = await Process.start('sh', [
        '-c',
        'echo one; echo two >&2',
      ]);
      final output = BrowserOutput(process);
      await process.exitCode;
      await output.done;

      expect(output.lastLines, unorderedEquals(['one', 'two']));
    });
  });

  group("the browser's profile, removed once the browser is stopped", () {
    test("is removed once the browser's helpers stop writing into it, as "
        "Chrome's did a moment after it ended on CI (2 Dec 2026)", () async {
      final profile = await Directory.systemTemp.createTemp('profile-');
      var tries = 0;
      await removeProfile(
        profile,
        pause: Duration.zero,
        delete: (directory) {
          tries++;
          if (tries < 3) {
            throw FileSystemException(
              'Deletion failed',
              directory.path,
              const OSError('Directory not empty', 39),
            );
          }
          directory.deleteSync(recursive: true);
        },
      );
      expect(tries, 3);
      expect(profile.existsSync(), isFalse);
    });

    test('one that never empties is left behind, told, and fails nothing: '
        "what the browser showed is the check's result", () async {
      final profile = await Directory.systemTemp.createTemp('profile-');
      addTearDown(() => profile.deleteSync(recursive: true));
      final told = <String>[];
      await removeProfile(
        profile,
        pause: Duration.zero,
        tell: told.add,
        delete: (directory) => throw FileSystemException(
          'Deletion failed',
          directory.path,
          const OSError('Directory not empty', 39),
        ),
      );
      expect(told.single, contains(profile.path));
    });
  });
}
