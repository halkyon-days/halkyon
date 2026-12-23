import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Nothing of Learn's leaves the phone by Android's backup or a transfer to
/// another phone (ADR 0019, D9): what the device keeps of a private
/// studyset is open in its database, and would go there open; what is
/// sealed comes back from the instance anyway.
void main() {
  final manifest = File(
    'android/app/src/main/AndroidManifest.xml',
  ).readAsStringSync();
  final application = RegExp(
    '<application[^>]*>',
  ).firstMatch(manifest)!.group(0)!;

  test('backup is off, through Android 11 as from 12 on', () {
    expect(application, contains('android:allowBackup="false"'));
    expect(application, contains('android:fullBackupContent="false"'));
    expect(
      application,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
  });

  test('from Android 12 on, neither a backup nor a transfer takes any of the '
      "app's folders", () {
    // allowBackup="false" leaves a transfer to another phone on from
    // Android 12 on: the rules have to exclude it too, folder by folder.
    final rules = File(
      'android/app/src/main/res/xml/data_extraction_rules.xml',
    ).readAsStringSync();
    for (final kind in ['cloud-backup', 'device-transfer']) {
      final section = RegExp(
        '<$kind>(.*?)</$kind>',
        dotAll: true,
      ).firstMatch(rules)?.group(1);
      expect(section, isNotNull, reason: '$kind is missing');
      final excluded = {
        for (final match in RegExp(
          r'<exclude domain="(\w+)" path="\."\s*/>',
        ).allMatches(section!))
          match.group(1),
      };
      expect(excluded, {
        'root',
        'file',
        'database',
        'sharedpref',
        'external',
        'device_root',
        'device_file',
        'device_database',
        'device_sharedpref',
      }, reason: '$kind excludes');
      expect(section, isNot(contains('<include')), reason: kind);
    }
  });
}
