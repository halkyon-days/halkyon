import 'dart:io';

import 'package:test/test.dart';

import '../../apps/enhydra/release.dart';
import '../../apps/halkyon/release.dart';
import '../../apps/myrmex/release.dart';
import '../../apps/taygete/release.dart';
import '../../tool/src/release/app_release.dart';
import '../../tool/src/release/apps.dart';
import '../../tool/src/release/version.dart';
import '../text.dart';
import 'fixtures.dart';

/// A snap recipe building [app] with the release tool's defines, each on a
/// line of its own.
Matcher toldOf(AppRelease app) => contains(
  [
    for (final (index, define) in app.dartDefines.indexed)
      '        $define${index < app.dartDefines.length - 1 ? r' \' : ''}\n',
  ].join(),
);

void main() {
  test("a build is told where the app's instance is", () {
    expect(testApp.dartDefines, [
      '--dart-define=SERVER_URL=https://notes.halkyon.eu/',
    ]);
  });

  test("an app's release names its files and tags by its id", () {
    expect(testApp.tagPrefix, 'notes-v');
    expect(testApp.pubspec, 'apps/notes/halkyon_notes_flutter/pubspec.yaml');
    expect(testApp.instance, 'notes.halkyon.eu');
    expect(
      testApp.apkFile(const Version(0, 19, 0)),
      'halkyon-notes-0.19.0.apk',
    );
    expect(
      testApp.snapFile(const Version(0, 19, 0)),
      'halkyon-notes_0.19.0_amd64.snap',
    );
  });

  test('a configuration that would release something wrong is refused', () {
    expect(testApp.problems(), isEmpty);
    expect(
      testApp.copyWith(id: 'Notes App').problems(),
      contains('The id "Notes App" is not lower-case letters and digits.'),
    );
    expect(
      testApp.copyWith(serverUrl: 'http://notes.halkyon.eu/').problems(),
      contains("The server URL http://notes.halkyon.eu/ isn't HTTPS."),
    );
    expect(
      testApp.copyWith(serverUrl: 'https://notes.halkyon.eu').problems(),
      contains(
        "The server URL https://notes.halkyon.eu doesn't end with a slash, "
        'as the app is built with it.',
      ),
    );
    expect(
      testApp
          .copyWith(flutterPackage: 'apps/myrmex/halkyone_myrmex_flutter')
          .problems(),
      contains(
        "The Flutter package apps/myrmex/halkyone_myrmex_flutter isn't in "
        'apps/notes.',
      ),
    );
    expect(
      testApp.copyWith(applicationId: 'notes').problems(),
      contains("The application ID notes isn't one Android takes."),
    );
  });

  test("Halkyon's release is registered, sound, and names files that "
      'exist', () {
    expect(releasedApps['halkyon'], same(halkyonRelease));
    expect(halkyonRelease.problems(), isEmpty);
    // The test runs in the repository's root, as `dart test` does.
    for (final path in [
      halkyonRelease.pubspec,
      halkyonRelease.android.certificateFile,
      ...halkyonRelease.releaseFiles,
    ]) {
      expect(
        FileSystemEntity.typeSync(path),
        isNot(FileSystemEntityType.notFound),
        reason: path,
      );
    }
    // a change to the extension alone is a change to the app's next release
    final editors = halkyonRelease.editorExtension!;
    expect(halkyonRelease.releaseFiles, contains(editors.directory));
    expect(File(editors.tool).existsSync(), isTrue);
    expect(editors.fileFor('0.1.0'), 'halkyon-vscode-0.1.0.vsix');
    expect(
      File('${halkyonRelease.snap!.directory}/snapcraft.yaml').readTextSync(),
      contains('name: ${halkyonRelease.snap!.name}\n'),
    );
  });

  test("Taygete's release is registered, sound, names files that exist, and "
      'has a key of its own', () {
    expect(releasedApps['taygete'], same(taygeteRelease));
    expect(taygeteRelease.problems(), isEmpty);
    for (final path in [
      taygeteRelease.pubspec,
      taygeteRelease.android.certificateFile,
      ...taygeteRelease.releaseFiles,
    ]) {
      expect(
        FileSystemEntity.typeSync(path),
        isNot(FileSystemEntityType.notFound),
        reason: path,
      );
    }
    expect(
      taygeteRelease.android.certificateFile,
      isNot(halkyonRelease.android.certificateFile),
    );
    expect(
      taygeteRelease.android.defaultKeystore,
      isNot(halkyonRelease.android.defaultKeystore),
    );
    expect(
      File(
        '${taygeteRelease.fdroid!.listing}/metadata/'
        '${taygeteRelease.applicationId}.yml',
      ).readTextSync(),
      contains('NonFreeDep'),
    );
  });

  test("Enhydra's release is registered, sound, names files that exist, and "
      'has a key of its own', () {
    expect(releasedApps['enhydra'], same(enhydraRelease));
    expect(enhydraRelease.problems(), isEmpty);
    for (final path in [
      enhydraRelease.pubspec,
      enhydraRelease.android.certificateFile,
      ...enhydraRelease.releaseFiles,
    ]) {
      expect(
        FileSystemEntity.typeSync(path),
        isNot(FileSystemEntityType.notFound),
        reason: path,
      );
    }
    for (final other in [halkyonRelease, taygeteRelease, myrmexRelease]) {
      expect(
        enhydraRelease.android.certificateFile,
        isNot(other.android.certificateFile),
      );
      expect(
        enhydraRelease.android.defaultKeystore,
        isNot(other.android.defaultKeystore),
      );
      expect(
        enhydraRelease.android.keystoreVariable,
        isNot(other.android.keystoreVariable),
      );
      expect(
        File(enhydraRelease.android.certificateFile).readTextSync(),
        isNot(File(other.android.certificateFile).readTextSync()),
      );
    }
    expect(
      File('${enhydraRelease.snap!.directory}/snapcraft.yaml').readTextSync(),
      allOf(
        contains('name: ${enhydraRelease.snap!.name}\n'),
        toldOf(enhydraRelease),
      ),
    );
  });

  test("Myrmex's release is registered, sound, names files that exist, and "
      'has a key of its own', () {
    expect(releasedApps['myrmex'], same(myrmexRelease));
    expect(myrmexRelease.problems(), isEmpty);
    for (final path in [
      myrmexRelease.pubspec,
      myrmexRelease.android.certificateFile,
      ...myrmexRelease.releaseFiles,
    ]) {
      expect(
        FileSystemEntity.typeSync(path),
        isNot(FileSystemEntityType.notFound),
        reason: path,
      );
    }
    for (final other in [halkyonRelease, taygeteRelease]) {
      expect(
        myrmexRelease.android.certificateFile,
        isNot(other.android.certificateFile),
      );
      expect(
        myrmexRelease.android.defaultKeystore,
        isNot(other.android.defaultKeystore),
      );
      expect(
        myrmexRelease.android.keystoreVariable,
        isNot(other.android.keystoreVariable),
      );
    }
    final listing = File(
      '${myrmexRelease.fdroid!.listing}/metadata/'
      '${myrmexRelease.applicationId}.yml',
    ).readTextSync();
    expect(listing, contains('NonFreeNet'));
    // Task and Calendar & Agenda (ADR 0033, D24), each one the repository
    // lists.
    final categories = [
      for (final match in RegExp(r'^  - (.+)$', multiLine: true).allMatches(
        RegExp(r'Categories:\n((?:  - .+\n)+)').firstMatch(listing)![1]!,
      ))
        match[1]!,
    ];
    expect(categories, ['Task', 'Calendar & Agenda']);
    final listed = File(
      '${myrmexRelease.fdroid!.listing}/config/categories.yml',
    ).readTextSync();
    for (final category in categories) {
      expect(listed, contains('\n$category:\n'));
    }
  });

  test("every app's snap has a recipe of its own, the root keeping only "
      'snap/local/, which the recipes share '
      "(ADR 0045, step 3: Learn's was the root's snap/ until then)", () {
    for (final (app, name) in [
      (halkyonRelease, 'halkyon'),
      (myrmexRelease, 'myrmex'),
      (taygeteRelease, 'taygete'),
    ]) {
      final snap = app.snap!;
      expect(snap.name, name, reason: app.id);
      expect(snap.directory, 'apps/$name/snap', reason: app.id);
      expect(snap.storeChannel, 'edge', reason: app.id);
    }
    expect(
      [
        for (final entity in Directory('snap').listSync())
          entity.path.replaceAll(Platform.pathSeparator, '/'),
      ],
      ['snap/local'],
    );
  });

  test("Halkyon's and Myrmex's histories are Learn's and Todo's: their tags "
      'and the folders they were in count for their versions (ADR 0045, step '
      '3)', () {
    expect(halkyonRelease.applicationId, 'one.halky.halkyon');
    expect(halkyonRelease.legacyTagPrefixes, ['v', 'learn-v']);
    expect(halkyonRelease.formerPaths, contains('apps/learn'));
    expect(myrmexRelease.applicationId, 'one.halky.myrmex');
    expect(myrmexRelease.legacyTagPrefixes, ['todo-v']);
    expect(myrmexRelease.formerPaths, ['apps/todo']);
  });

  for (final app in [halkyonRelease, myrmexRelease, taygeteRelease]) {
    group("${app.name}'s snap, built in a clone of its own with its folder in "
        "place of the root's snap/", () {
      final snap = app.snap!;
      final recipe = File('${snap.directory}/snapcraft.yaml').readTextSync();

      test('names the snap and the part the release tool takes', () {
        expect(recipe, contains('name: ${snap.name}\n'));
        expect(recipe, contains('\n  ${snap.part}:\n    after: [flutter]\n'));
        expect(recipe, contains('adopt-info: ${snap.part} '));
      });

      test('builds the app for its instance, told what it runs as the '
          "release tool's builds are", () {
        expect(recipe, contains('cd ${app.flutterPackage}\n'));
        expect(recipe, toldOf(app));
      });

      test('has the files it names, as they will stand in the clone', () {
        // In the clone, the folder is snap/, the root's snap/local/ beside
        // it.
        for (final match in RegExp(
          r'(?<![\w/$])snap/([\w./-]+)',
        ).allMatches(recipe)) {
          final inClone = match[1]!;
          final path = inClone.startsWith('local')
              ? 'snap/$inClone'
              : '${snap.directory}/$inClone';
          if (inClone == 'snapcraft.yaml') {
            continue;
          }
          expect(
            FileSystemEntity.typeSync(path),
            isNot(FileSystemEntityType.notFound),
            reason: match[0],
          );
        }
        expect(
          File('${snap.directory}/gui/${snap.name}.desktop').readTextSync(),
          contains('Exec=${snap.name}\n'),
        );
      });
    });
  }

  test("every snap's recipe builds with the Flutter CI pins", () {
    final pinned = RegExp(
      r'^\s*FLUTTER_VERSION:\s*(\S+)',
      multiLine: true,
    ).firstMatch(File('.github/workflows/ci.yaml').readTextSync())![1];
    for (final app in releasedApps.values) {
      if (app.snap case final snap?) {
        expect(
          File('${snap.directory}/snapcraft.yaml').readTextSync(),
          contains("source-tag: '$pinned'"),
          reason: app.id,
        );
      }
    }
  });

  test("every app's release build is unsigned where the release workflow "
      'builds it, its key never going to GitHub (ADR 0086, D6, D14), and '
      "signed with the app's key or the debug key otherwise", () {
    for (final app in releasedApps.values) {
      final gradle = File('${app.flutterPackage}/android/app/build.gradle.kts')
          .readTextSync();
      final release = RegExp(
        r'^        release \{\n(.*?)^        \}',
        multiLine: true,
        dotAll: true,
      ).firstMatch(gradle)?[1];
      expect(release, isNotNull, reason: app.id);
      expect(
        release!.replaceAll(RegExp(r'\s+'), ' '),
        contains(
          'signingConfig = if (System.getenv("HALKYON_ANDROID_UNSIGNED") != '
          'null) { null } else { signingConfigs.findByName("release") ?: '
          'signingConfigs.getByName("debug") }',
        ),
        reason: app.id,
      );
    }
  });
}
