import 'dart:developer';

import 'package:halkyone_app/src/auth/data/auth_gateway.dart';
import 'package:halkyone_app/src/auth/data/sign_in_addresses.dart';
import 'package:halkyone_app/src/auth/model/account_wait.dart';
import 'package:halkyone_app/src/auth/model/auth_status.dart';
import 'package:halkyone_app/src/auth/model/sign_in_ways.dart';
import 'package:halkyone_app/src/auth/model/sign_ups.dart';

/// Who is signed in, and signing in and out, as the features use it; and
/// an account's wait for the instance's operator (Halkyon's ADR 0021,
/// D31).
class AuthRepository(
  final AuthGateway _gateway,
  final SignInAddresses _addresses,
) {
  /// Who is signed in right now.
  AuthStatus get status => _gateway.status;

  /// Every later change of [status].
  Stream<AuthStatus> get statusChanges => _gateway.statusChanges;

  /// Whether a session left from before anonymous accounts went is signed
  /// in (ADR 0020, D25): one without an identity.
  bool get isAnonymous => switch (_gateway.status) {
    SignedIn(:final isIdentified) => !isIdentified,
    SignedOut() || Waiting() => false,
  };

  /// Signs out on this device.
  Future<void> signOut() => _gateway.signOut();

  /// Ends an anonymous account's session left from before they went (ADR
  /// 0020, D25), as the app starts: deletes the account with its progress,
  /// as nobody can sign into it again, and signs out. Should deleting it
  /// fail (the instance out of reach, or on a member the instance's
  /// register), the device signs out all the same, the account left to the
  /// instance's pruning, which deletes every anonymous person left.
  Future<void> endAnonymousSession() async {
    try {
      await _gateway.deleteAccount();
      return;
    } on Exception catch (error, st) {
      log(
        'Deleting the anonymous account failed: ${error.runtimeType}',
        name: 'Auth',
        stackTrace: st,
      );
    }
    await _gateway.signOut();
  }

  /// Deletes the signed-in person with everything they have, on the server
  /// and all their devices; the UI asks first.
  Future<void> deleteAccount() => _gateway.deleteAccount();

  /// How the signed-in person signs in.
  Future<SignInWays> signInWays() => _gateway.signInWays();

  /// The email address the signed-in person signed in with on this device;
  /// null when they didn't, or did elsewhere.
  Future<String?> emailAddress() async => switch (_gateway.status) {
    SignedIn(:final authUserId) => await _addresses.of(authUserId),
    SignedOut() || Waiting() => null,
  };

  /// Who may make an account on the instance (D19).
  Future<SignUps> signUps() => _gateway.signUps();

  /// Asks the instance where this device's wait stands, and keeps what it
  /// says.
  Future<AccountWaitState> lookWhileWaiting() => _gateway.lookWhileWaiting();

  /// Deletes the new account this device waits for, with all it has:
  /// whether the instance did (not for one suspended, approved or refused
  /// meanwhile).
  Future<bool> deleteWaitingAccount() => _gateway.deleteWaitingAccount();

  /// Stops waiting on this device: the person signs in again (approved), or
  /// waits anew once they do.
  Future<void> stopWaiting() => _gateway.stopWaiting();
}
