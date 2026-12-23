import 'dart:io';

import 'package:test/test.dart';

import '../tool/src/check_files.dart';

void main() {
  test("our own Dart files are formatted: the apps', the shared packages', the "
      "tools'", () {
    for (final path in [
      'apps/halkyon/halkyone_halkyon_flutter/lib/main.dart',
      'apps/halkyon/halkyone_halkyon_server/lib/server.dart',
      'apps/myrmex/halkyone_myrmex_flutter/lib/main.dart',
      // SRP's client half, written by hand beside the module's generated
      // client, and its tests.
      'packages/halkyone_base_client/lib/srp.dart',
      'packages/halkyone_base_client/lib/src/srp/srp_client.dart',
      'packages/halkyone_base_client/test/srp_client_test.dart',
      'packages/halkyone_app/lib/halkyone_app.dart',
      'packages/halkyone_keys/lib/src/account_keys.dart',
      'tool/check.dart',
    ]) {
      expect(isOwnDartFile(path), isTrue, reason: path);
    }
  });

  test('what a generator writes is left as it wrote it', () {
    for (final path in [
      // The client packages, Serverpod's from top to bottom, but for the
      // module's SRP.
      'apps/halkyon/halkyone_halkyon_client/lib/src/protocol/client.dart',
      'apps/myrmex/halkyone_myrmex_client/lib/halkyone_myrmex_client.dart',
      'packages/halkyone_base_client/lib/src/protocol/protocol.dart',
      'packages/halkyone_base_client/lib/halkyone_base_client.dart',
      // A server's generated sources and test tools.
      'apps/halkyon/halkyone_halkyon_server/lib/src/generated/protocol.dart',
      'packages/halkyone_base_server/lib/src/generated/endpoints.dart',
      'apps/halkyon/halkyone_halkyon_server/test/integration/test_tools/serverpod_test_tools.dart',
      // gen-l10n's localizations, the app's and the shared packages'.
      'apps/halkyon/halkyone_halkyon_flutter/lib/l10n/app_localizations.dart',
      'apps/halkyon/halkyone_halkyon_flutter/lib/l10n/app_localizations_de.dart',
      'packages/halkyone_ui/lib/l10n/halkyone_ui_localizations_en.dart',
      'packages/halkyone_app/lib/l10n/halkyone_app_localizations.dart',
      // Others' plugins, kept patched for their Gradle files alone.
      'third_party/keyboard_height_plugin/lib/keyboard_height_plugin.dart',
    ]) {
      expect(isOwnDartFile(path), isFalse, reason: path);
    }
  });

  test('the files of other languages are no Dart files', () {
    expect(isOwnDartFile('tool/app_icons.py'), isFalse);
    expect(
      isOwnDartFile('packages/halkyone_app/lib/l10n/halkyone_app_en.arb'),
      isFalse,
    );
  });

  group('what changed since a commit', () {
    const packages = {
      'halkyone_app': 'packages/halkyone_app',
      'halkyone_ui': 'packages/halkyone_ui',
      'halkyone_ui_example': 'packages/halkyone_ui/example',
      'halkyone_halkyon_flutter': 'apps/halkyon/halkyone_halkyon_flutter',
    };

    test('touches the packages its files are in, the innermost one', () {
      expect(
        packagesTouched([
          'packages/halkyone_app/lib/src/app/app_frame.dart',
          'packages/halkyone_app/test/app/instance_gate_test.dart',
          'packages/halkyone_ui/example/lib/main.dart',
        ], packages),
        ['halkyone_app', 'halkyone_ui_example'],
      );
    });

    test("files of no package (docs, tools, the kit) touch none: the tools' "
        'own tests run anyway', () {
      expect(
        packagesTouched([
          'README.md',
          'tool/check.dart',
          'instance/update.sh',
        ], packages),
        isEmpty,
      );
    });

    test("the root's pubspec, lock or lint rules touch every package", () {
      for (final path in [
        'pubspec.yaml',
        'pubspec.lock',
        'analysis_options.yaml',
      ]) {
        expect(packagesTouched([path], packages), isNull, reason: path);
      }
    });
  });

  test("Melos' filters take every package, or the packages named alone: "
      "never Melos' --include-dependents, which adds dependents after a "
      "script's own filters, so test:dart got halkyone_app, a Flutter "
      'package, once a Dart one changed (17 Nov 2026)', () {
    expect(melosFilters(), isEmpty);
    expect(melosFilters(touched: ['halkyone_app', 'halkyone_ui']), [
      '--scope=halkyone_app',
      '--scope=halkyone_ui',
    ]);
  });

  test('the packages Melos lists, one a line, read from its output', () {
    expect(listedPackages('halkyone_app\nhalkyone_core\n\nhalkyone_ui\n'), [
      'halkyone_app',
      'halkyone_core',
      'halkyone_ui',
    ]);
    expect(listedPackages('No packages found.\n'), isEmpty);
  });

  group('the generated code', () {
    test("the CLI's version is the one the lock holds Serverpod at", () {
      const lock = '''
packages:
  serverpod:
    dependency: transitive
    description:
      name: serverpod
      sha256: "0"
      url: "https://pub.dev"
    source: hosted
    version: "4.2.0"
sdks:
  dart: ">=3.13.0 <4.0.0"
''';
      expect(lockedVersion(lock, 'serverpod'), '4.2.0');
      expect(lockedVersion(lock, 'serverpod_cli'), isNull);
      expect(
        serverpodCliVersion('Some notice\nServerpod version: 4.2.0\n'),
        '4.2.0',
      );
      expect(serverpodCliVersion('serverpod: command not found'), isNull);
    });

    test('CI installs the CLI at the version the lock holds Serverpod at, so '
        "check.dart's comparison holds there too", () {
      final pinned = RegExp(
        r'^\s*SERVERPOD_VERSION: (\S+)$',
        multiLine: true,
      ).firstMatch(File('.github/workflows/ci.yaml').readAsStringSync());
      expect(
        pinned?.group(1),
        lockedVersion(File('pubspec.lock').readAsStringSync(), 'serverpod'),
      );
    });

    test('differs where the generator changed, removed or added a file', () {
      final before = {
        'apps/halkyon/halkyone_halkyon_server/lib/src/studyset/studyset.spy.yaml':
            'a',
        'apps/halkyon/halkyone_halkyon_server/lib/src/generated/protocol.dart':
            'b',
      };
      final after = {
        ...before,
        // Written anew from the changed model.
        'apps/halkyon/halkyone_halkyon_server/lib/src/generated/protocol.dart':
            'c',
        // A model's class no longer generated.
        'apps/halkyon/halkyone_halkyon_client/lib/src/protocol/gone.dart':
            absentFile,
        // A new model's class.
        'apps/halkyon/halkyone_halkyon_client/lib/src/protocol/new.dart': 'd',
      };
      expect(differingFiles(before, after), [
        'apps/halkyon/halkyone_halkyon_client/lib/src/protocol/gone.dart',
        'apps/halkyon/halkyone_halkyon_client/lib/src/protocol/new.dart',
        'apps/halkyon/halkyone_halkyon_server/lib/src/generated/protocol.dart',
      ]);
    });

    test('a file written back as committed differs from its change before, '
        'and changes the generator left alone count for nothing', () {
      expect(
        differingFiles(
          {
            'apps/myrmex/halkyone_myrmex_client/lib/src/protocol/client.dart':
                'a',
            'apps/myrmex/halkyone_myrmex_server/lib/src/greeting.dart': 'b',
          },
          {'apps/myrmex/halkyone_myrmex_server/lib/src/greeting.dart': 'b'},
        ),
        ['apps/myrmex/halkyone_myrmex_client/lib/src/protocol/client.dart'],
      );
    });
  });
}
