import 'dart:async';

import 'package:halkyone_app/src/auth/data/auth_gateway.dart';
import 'package:halkyone_app/src/auth/model/account_wait.dart';
import 'package:halkyone_app/src/auth/model/auth_status.dart';
import 'package:halkyone_app/src/auth/model/session_grant.dart';
import 'package:halkyone_app/src/auth/model/sign_in_ways.dart';
import 'package:halkyone_app/src/auth/model/sign_ups.dart';

/// The words a fake instance hands a waiting account to match (Halkyon
/// Halkyon's ADR 0021, D33).
const fakeMatchingWords = ['abandon', 'ability', 'able', 'about'];

/// The wait a fake instance hands [person], with [handle], as the person
/// signs in or up while the account waits (D31).
AccountWait fakeWaitOf(String person, {String? handle}) => AccountWait(
  pass: 'pass of $person',
  words: fakeMatchingWords,
  handle: handle,
);

/// Who may make an account on the instance [auth] is a fake of, as its
/// basics say; anyone where it is none.
SignUps fakeSignUpsOf(AuthGateway auth) => switch (auth) {
  FakeAuthGateway(:final offeredSignUps) => offeredSignUps,
  _ => SignUps.open,
};

/// An [AuthGateway] without a server, signed in as [person] unless given
/// another status (`const SignedOut()` for nobody). Who has an email
/// address is [addressOwners]'s.
class FakeAuthGateway({var AuthStatus _status = person})
    implements AuthGateway {
  /// Who is signed in unless the test says otherwise: an account, as every
  /// account has a way in (ADR 0020, D4).
  static const person = SignedIn(authUserId: 'person-1', isIdentified: true);

  final _changes = StreamController<AuthStatus>.broadcast();

  /// How often signing out was attempted.
  int signOuts = 0;

  /// Thrown by the next sign-outs while set, which then leave the person
  /// signed in.
  Exception? signOutError;

  /// How often the signed-in person's account was deleted.
  int accountDeletions = 0;

  /// Thrown by the next deletions of the account while set, which then
  /// delete nothing.
  Exception? deletionError;

  /// While set, deletions of the account wait for it, as for an instance
  /// slow to answer.
  Completer<void>? deletionWaits;

  @override
  AuthStatus get status => _status;

  @override
  Stream<AuthStatus> get statusChanges => _changes.stream;

  @override
  Future<void> signOut() async {
    signOuts++;
    if (signOutError case final error?) {
      throw error;
    }
    _set(const SignedOut());
  }

  @override
  Future<void> deleteAccount() async {
    accountDeletions++;
    if (deletionWaits case final wait?) {
      await wait.future;
    }
    if (deletionError case final error?) {
      throw error;
    }
    _set(const SignedOut());
  }

  /// Ends the session as when the server revokes this device's session.
  void revokeSession() => _set(const SignedOut());

  /// Signs [authUserId] in, as a session kept from before the test: none
  /// of [usedSessions].
  void signIn(String authUserId) =>
      _set(SignedIn(authUserId: authUserId, isIdentified: true));

  /// Puts [wait] in place, as a wait kept from before the test.
  void keepWaiting(AccountWait wait) => _set(Waiting(wait));

  @override
  Future<SignInWays> signInWays() async {
    final person = (_status as SignedIn).authUserId;
    return SignInWays(email: addressOwners.containsValue(person));
  }

  /// Who signs in with which address (lower case), by the person's id.
  final addressOwners = <String, String>{};

  /// The sessions put in place, in order.
  final usedSessions = <SessionGrant>[];

  @override
  Future<void> useSession(SessionGrant grant) async {
    usedSessions.add(grant);
    _set(SignedIn(authUserId: grant.authUserId, isIdentified: true));
  }

  /// Who may make an account on the instance, as its basics say.
  SignUps offeredSignUps = SignUps.open;

  @override
  Future<SignUps> signUps() async => offeredSignUps;

  /// The waits kept, in order.
  final waits = <AccountWait>[];

  @override
  Future<void> wait(AccountWait wait) async {
    waits.add(wait);
    _set(Waiting(wait));
  }

  /// What the instance says of the wait next: where it stands, unless set.
  AccountWaitState? waitAnswer;

  /// Thrown by the next looks while set, as by an instance out of reach.
  Exception? lookError;

  /// How often the instance was asked where the wait stands.
  int looks = 0;

  AccountWait get _waiting => switch (_status) {
    Waiting(:final wait) => wait,
    _ => throw StateError('Nothing waits here.'),
  };

  @override
  Future<AccountWaitState> lookWhileWaiting() async {
    looks++;
    final wait = _waiting;
    if (lookError case final error?) {
      throw error;
    }
    final state = waitAnswer ?? wait.state;
    if (state != wait.state) {
      _set(Waiting(wait.standing(state)));
    }
    return state;
  }

  /// How often a waiting account's deletion was asked for.
  int waitingDeletions = 0;

  /// Thrown by the next of those while set, which delete nothing.
  Exception? waitingDeletionError;

  @override
  Future<bool> deleteWaitingAccount() async {
    waitingDeletions++;
    final wait = _waiting;
    if (waitingDeletionError case final error?) {
      throw error;
    }
    // As the instance does: only a new account's.
    if ((waitAnswer ?? wait.state) != AccountWaitState.waiting) {
      return false;
    }
    _set(const SignedOut());
    return true;
  }

  /// How often the device stopped waiting.
  int waitsStopped = 0;

  @override
  Future<void> stopWaiting() async {
    waitsStopped++;
    _set(const SignedOut());
  }

  void _set(AuthStatus status) {
    _status = status;
    _changes.add(status);
  }
}
