import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Reminders come at the minute on Android (ADR 0033, D31): from Android 13
/// on through `USE_EXACT_ALARM`, granted with the install to an app that
/// reminds of what a person planned; on 12 and 12L, which don't know it,
/// through `SCHEDULE_EXACT_ALARM`, declared up to API 32 alone, so that from
/// 13 on the app holds no permission the person would have to grant in
/// Alarms & reminders.
void main() {
  final manifest = File(
    'android/app/src/main/AndroidManifest.xml',
  ).readAsStringSync();

  /// The attributes of each `<uses-permission>` naming [permission].
  List<String> declared(String permission) => [
    for (final match in RegExp(
      '<uses-permission([^>]*android:name="android.permission.$permission"'
      '[^>]*)/>',
    ).allMatches(manifest))
      match[1]!,
  ];

  test('USE_EXACT_ALARM is declared, for every version', () {
    expect(declared('USE_EXACT_ALARM'), [isNot(contains('maxSdkVersion'))]);
  });

  test('SCHEDULE_EXACT_ALARM is declared up to Android 12L alone', () {
    expect(declared('SCHEDULE_EXACT_ALARM'), [
      contains('android:maxSdkVersion="32"'),
    ]);
  });

  test('reminders are scheduled again after a restart', () {
    expect(declared('RECEIVE_BOOT_COMPLETED'), hasLength(1));
  });
}
