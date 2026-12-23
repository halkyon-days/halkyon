import 'package:halkyone_app/src/auth/data/account_wait_store.dart';
import 'package:halkyone_app/src/instance/instance.dart';
import 'package:halkyone_app/src/keeping/sign_in_keeping.dart';
import 'package:halkyone_app/src/password/data/account_key_store.dart';
import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:serverpod_auth_core_flutter/serverpod_auth_core_flutter.dart';

/// What the device keeps of the account on one instance (Halkyon's ADR
/// 0046, D15): every app builds its dependencies there from these alone.
abstract interface class InstanceHome() {
  /// Where Serverpod keeps the session.
  ClientAuthSuccessStorage get session;

  /// The account's unlocked keys (ADR 0017).
  AccountKeyStore get accountKeys;

  /// The account's wait for the operator (Halkyon's ADR 0021, D31).
  AccountWaitStore get waits;

  /// The shelf of the instance's people: what is kept of them all, as the
  /// addresses they signed in with (`DocumentSignInAddresses`).
  DocumentShelf get people;

  /// Each person's place, one at a time.
  PersonPlaces get places;

  /// Whether the person stays signed in once the app is closed (D14).
  SignInKeeping get keeping;
}

/// What the device keeps, made once as the app starts (D15): its own shelf
/// and a home for each instance.
abstract interface class AppHome() {
  /// The device's own documents: its look, the mobile data's setting, an
  /// app's own.
  DocumentShelf get shelf;

  /// What the device keeps of the account on [instance].
  InstanceHome of(Instance instance);
}
