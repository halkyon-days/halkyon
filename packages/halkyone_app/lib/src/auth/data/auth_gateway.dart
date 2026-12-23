import 'package:halkyone_app/src/auth/model/account_wait.dart';
import 'package:halkyone_app/src/auth/model/auth_status.dart';
import 'package:halkyone_app/src/auth/model/session_grant.dart';
import 'package:halkyone_app/src/auth/model/sign_in_ways.dart';
import 'package:halkyone_app/src/auth/model/sign_ups.dart';

/// The boundary to the server's authentication: who is signed in, and signing
/// in and out, or who waits for the instance's operator (Halkyon's ADR
/// 0021, D31). Tests replace it with a fake.
abstract interface class AuthGateway() {
  /// Who is signed in right now.
  AuthStatus get status;

  /// Every later change of [status].
  Stream<AuthStatus> get statusChanges;

  /// Signs out on this device.
  Future<void> signOut();

  /// Deletes the signed-in person with everything they have, on the server
  /// and so on all their devices, and forgets the session here.
  Future<void> deleteAccount();

  /// How the signed-in person signs in.
  Future<SignInWays> signInWays();

  /// Puts [grant] in place of this device's session: its person is signed
  /// in, and a wait kept is gone.
  Future<void> useSession(SessionGrant grant);

  /// Who may make an account on the instance (D19).
  Future<SignUps> signUps();

  /// Keeps [wait] as this device's (D31): [status] is [Waiting] until a
  /// session takes its place ([useSession]) or the device stops waiting
  /// ([stopWaiting]).
  Future<void> wait(AccountWait wait);

  /// Asks the instance where this device's wait stands, and keeps what it
  /// says; approved, the instance forgets the pass with that answer.
  Future<AccountWaitState> lookWhileWaiting();

  /// Deletes the new account this device waits for, with all it has, and
  /// stops waiting: whether the instance did. Not a suspended account,
  /// whose deletion takes its owner's password and a code (ADR 0017), nor
  /// one approved or refused meanwhile.
  Future<bool> deleteWaitingAccount();

  /// Stops waiting on this device: the pass forgotten on the instance, as
  /// far as it is reached, and here; [status] is [SignedOut].
  Future<void> stopWaiting();
}
