import 'package:flutter/foundation.dart';
import 'package:halkyone_app/src/passkey/android_passkeys.dart';
import 'package:halkyone_app/src/passkey/browser_passkeys.dart';
import 'package:halkyone_app/src/passkey/no_passkeys.dart';
import 'package:halkyone_app/src/passkey/passkeys.dart';

/// The device's passkeys for the instance at [instance]: through Credential
/// Manager on Android (ADR 0077, D3), through the browser and the instance's
/// page on Linux (D11), none elsewhere.
Passkeys passkeysOfDevice(Uri instance) => switch (defaultTargetPlatform) {
  _ when kIsWeb => const NoPasskeys(),
  TargetPlatform.android => const AndroidPasskeys(),
  TargetPlatform.linux => BrowserPasskeys(instance: instance),
  _ => const NoPasskeys(),
};
