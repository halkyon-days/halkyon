import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

/// The apps' Android builds take nothing of Google's services (ADR 0053 as
/// ADR 0069's D6 reads it: Google's services, not its open-source code):
/// neither Play services, ML Kit, Firebase nor Play's own libraries, in
/// the build files of every package the lock resolves or in the apps' own.
/// Read from each package's Gradle files and manifest; the Maven artifacts
/// those name in turn (CameraX's, Guava) are open source and not read here.
const _forbidden = [
  'com.google.android.gms',
  'com.google.mlkit',
  'com.google.firebase',
  'com.google.android.play',
  'com.google.gms.google-services',
];

/// The packages known to name one, each with why it is borne for now; none
/// may join without a reason here.
const _known = {
  // A disabled service declared to ask Play services for its photo picker's
  // backport, where they are installed; no library of Google's.
  'image_picker_android',
};

const _apps = ['halkyon', 'myrmex', 'taygete', 'enhydra'];

/// The Android build files under [root], an `android/` folder: its Gradle
/// files and its manifests, however deep.
Iterable<File> _androidFiles(Directory root) => !root.existsSync()
    ? const []
    : root
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()
          .where((file) {
            final name = file.uri.pathSegments.last;
            final path = file.path.replaceAll(r'\', '/');
            return !path.contains('/build/') &&
                !path.contains('/.gradle/') &&
                (name.endsWith('.gradle') ||
                    name.endsWith('.gradle.kts') ||
                    name == 'AndroidManifest.xml' ||
                    name == 'gradle.properties');
          });

void main() {
  final config = File('.dart_tool/package_config.json');

  test("no package the lock resolves asks for Google's services on "
      'Android', () {
    expect(
      config.existsSync(),
      isTrue,
      reason: 'pub get resolves the workspace first',
    );
    final packages =
        (jsonDecode(config.readAsStringSync())
                as Map<String, Object?>)['packages']!
            as List<Object?>;
    final found = <String>[];
    final knownFound = <String>{};
    var read = 0;
    for (final package in packages.cast<Map<String, Object?>>()) {
      final name = package['name']! as String;
      final root = Uri.parse(package['rootUri']! as String);
      final folder = Directory.fromUri(
        root.isAbsolute ? root : config.parent.uri.resolveUri(root),
      );
      for (final file in _androidFiles(Directory('${folder.path}/android'))) {
        read++;
        final text = file.readAsStringSync();
        for (final forbidden in _forbidden) {
          if (!text.contains(forbidden)) {
            continue;
          }
          if (_known.contains(name)) {
            knownFound.add(name);
          } else {
            found.add('$name: ${file.path} names $forbidden');
          }
        }
      }
    }
    expect(read, greaterThan(0), reason: 'some plugin builds for Android');
    expect(found, isEmpty);
    // one known no longer names any: its exception goes from the list
    expect(knownFound, _known);
  });

  for (final app in _apps) {
    test("$app's own Android build asks for none of them", () {
      final files = _androidFiles(
        Directory('apps/$app/halkyone_${app}_flutter/android'),
      ).toList();
      expect(files, isNotEmpty);
      for (final file in files) {
        final text = file.readAsStringSync();
        for (final name in _forbidden) {
          expect(text, isNot(contains(name)), reason: file.path);
        }
      }
    });
  }
}
