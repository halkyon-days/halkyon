import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Reminders at a place need the position with the app closed (ADR 0033,
/// D32), and their receiver stays the app's own.
void main() {
  final manifest = File(
    'android/app/src/main/AndroidManifest.xml',
  ).readAsStringSync();

  bool declared(String permission) => manifest.contains(
    '<uses-permission android:name="android.permission.$permission"/>',
  );

  test('the position is declared, precise and in the background', () {
    expect(declared('ACCESS_COARSE_LOCATION'), isTrue);
    expect(declared('ACCESS_FINE_LOCATION'), isTrue);
    expect(declared('ACCESS_BACKGROUND_LOCATION'), isTrue);
  });

  test('no other app can tell the receiver a place was crossed', () {
    expect(
      manifest,
      contains(
        '<receiver android:exported="false" '
        'android:name=".LocationReminderReceiver">',
      ),
    );
  });

  test('a debug build installs beside the release, under its own name', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('applicationIdSuffix = ".debug"'));
    expect(
      gradle,
      contains('manifestPlaceholders["appLabel"] = "Myrmex Debug"'),
    );
    expect(
      gradle,
      contains('manifestPlaceholders["appLabel"] = "Myrmex"'),
    );
  });
}
