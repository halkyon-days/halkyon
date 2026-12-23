import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Nothing of Todo's leaves the phone by Android's backup or a transfer to
/// another phone (ADR 0033, step 5, as Taygete's ADR 0030, D53): the reminders
/// scheduled are kept unsealed, with their tasks' titles, and what is sealed
/// comes back from the instance anyway. Read as text, the files are small and
/// Android's own.
void main() {
  const folder = 'android/app/src/main';

  test('backup is off, through Android 11 as from 12 on', () {
    final manifest = File('$folder/AndroidManifest.xml').readAsStringSync();
    final application = RegExp(
      '<application([^>]*)>',
    ).firstMatch(manifest)![1]!;

    expect(application, contains('android:allowBackup="false"'));
    expect(application, contains('android:fullBackupContent="false"'));
    expect(
      application,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
  });

  test("from Android 12 on, neither a backup nor a transfer takes any of the app's "
      'folders', () {
    // allowBackup="false" leaves a transfer to another phone on from Android
    // 12 on: the rules have to exclude it too, folder by folder.
    final rules = File(
      '$folder/res/xml/data_extraction_rules.xml',
    ).readAsStringSync();
    for (final kind in ['cloud-backup', 'device-transfer']) {
      final section = RegExp(
        '<$kind>(.*?)</$kind>',
        dotAll: true,
      ).firstMatch(rules)?[1];
      expect(section, isNotNull, reason: '$kind is missing');
      expect(section, isNot(contains('<include')), reason: kind);
      final excluded = {
        for (final exclude in RegExp(
          r'<exclude domain="(\w+)" path="\."/>',
        ).allMatches(section!))
          exclude[1],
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
      }, reason: kind);
    }
  });
}
