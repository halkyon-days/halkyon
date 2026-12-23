import 'dart:io';

import 'package:test/test.dart';

/// Each app's Android build, its application ID and its name in the
/// launcher.
const _apps = {
  'halkyon': ('one.halky.halkyon', 'Halkyon'),
  'myrmex': ('one.halky.myrmex', 'Myrmex'),
  'taygete': ('one.halky.taygete', 'Taygete'),
  'enhydra': ('one.halky.enhydra', 'Enhydra'),
};

void main() {
  for (final MapEntry(key: app, value: (id, label)) in _apps.entries) {
    final android = 'apps/$app/halkyone_${app}_flutter/android/app';
    final gradle = File('$android/build.gradle.kts').readAsStringSync();
    final manifest = File('$android/src/main/AndroidManifest.xml')
        .readAsStringSync();

    test("$label's debug build installs beside its release, under an ID and "
        'a name of its own, so that flutter run never replaces the release '
        'and its data (decided 20 Nov 2026)', () {
      expect(gradle, contains('applicationId = "$id"'));
      expect(
        RegExp(
          r'debug \{\s*applicationIdSuffix = "\.debug"\s*'
          'manifestPlaceholders\\["appLabel"\\] = "$label Debug"',
        ).hasMatch(gradle),
        isTrue,
        reason: 'the debug build type adds .debug and names itself',
      );
      expect(
        gradle,
        contains('manifestPlaceholders["appLabel"] = "$label"'),
        reason: 'every other build keeps the name',
      );
      expect(manifest, contains(r'android:label="${appLabel}"'));
    });

    test("$label's release build keeps the released ID: no suffix outside "
        'the debug build type', () {
      expect(RegExp('applicationIdSuffix').allMatches(gradle), hasLength(1));
      expect(
        RegExp(r'release \{[^}]*applicationIdSuffix').hasMatch(gradle),
        isFalse,
      );
    });
  }
}
