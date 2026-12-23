import 'dart:async';
import 'dart:developer';

import 'package:halkyone_app/src/auth/data/account_wait_store.dart';
import 'package:halkyone_app/src/auth/data/auth_gateway.dart';
import 'package:halkyone_app/src/auth/model/account_wait.dart';
import 'package:halkyone_app/src/auth/model/auth_status.dart';
import 'package:halkyone_app/src/auth/model/session_grant.dart';
import 'package:halkyone_app/src/auth/model/sign_in_ways.dart';
import 'package:halkyone_app/src/auth/model/sign_ups.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as base_client;
import 'package:serverpod_auth_core_flutter/serverpod_auth_core_flutter.dart';

/// [AuthGateway] on top of an app's Serverpod client and its session
/// manager, which keeps the session on the device (secure storage). Signing
/// in and the account are the instance's halkyone_base's, called through
/// [_base], the module's endpoints on that client
/// (`client.modules.base`). An account's wait for the instance's operator
/// is kept in [_waits] (Halkyon's ADR 0021, D31).
class ServerpodAuthGateway(
  final ServerpodClientShared _client, {
  required final base_client.Caller _base,
  required final AccountWaitStore _waits,
}) implements AuthGateway {
  this {
    _client.auth.authInfoListenable.addListener(_onAuthInfoChanged);
  }

  final _changes = StreamController<AuthStatus>.broadcast();

  /// The wait this device keeps; null for none.
  AccountWait? _wait;

  /// The scope every account has (ADR 0020, D4): a session without it is
  /// an anonymous account's, left from before they went.
  static const _identifiedScope = 'identified';

  /// Reads the wait the device keeps, before anything asks who is signed in
  /// (as `client.auth.initialize()` restores the session), so the app
  /// doesn't ask how to start while someone waits. A keyring that can't be
  /// read leaves none: the person signs in again, and waits anew.
  Future<void> initialize() async {
    try {
      _wait = await _waits.read();
    } on Object catch (error) {
      // Its type only: never what the keyring held.
      log('Reading the wait failed: ${error.runtimeType}', name: 'Auth');
    }
  }

  @override
  AuthStatus get status => switch (_client.auth.authInfo) {
    null => switch (_wait) {
      final wait? => Waiting(wait),
      null => const SignedOut(),
    },
    final authInfo => SignedIn(
      authUserId: authInfo.authUserId.toString(),
      isIdentified: authInfo.scopeNames.contains(_identifiedScope),
    ),
  };

  @override
  Stream<AuthStatus> get statusChanges => _changes.stream;

  @override
  Future<void> signOut() async {
    await _client.auth.signOutDevice();
  }

  @override
  Future<void> deleteAccount() async {
    await _base.account.delete();
    // The server ended every session of the person; forget this device's
    // copy.
    await _client.auth.updateSignedInUser(null);
  }

  @override
  Future<SignInWays> signInWays() async {
    final ways = await _base.account.signInWays();
    return SignInWays(email: ways.email);
  }

  @override
  Future<void> useSession(SessionGrant grant) async {
    if (_wait != null) {
      _wait = null;
      await _keep(null);
    }
    await _client.auth.updateSignedInUser(grant.session as AuthSuccess);
  }

  @override
  Future<SignUps> signUps() async =>
      switch ((await _base.instance.basics()).signUp) {
        base_client.SignUpMode.open => SignUps.open,
        base_client.SignUpMode.approval => SignUps.approval,
        base_client.SignUpMode.closed => SignUps.closed,
      };

  @override
  Future<void> wait(AccountWait wait) => _setWait(wait);

  @override
  Future<AccountWaitState> lookWhileWaiting() async {
    final wait = _waiting();
    final state = switch (await _base.waiting.look(pass: wait.pass)) {
      base_client.WaitingState.waiting => AccountWaitState.waiting,
      base_client.WaitingState.suspended => AccountWaitState.suspended,
      base_client.WaitingState.approved => AccountWaitState.approved,
      base_client.WaitingState.unknown => AccountWaitState.ended,
    };
    // Unless the device stopped waiting meanwhile.
    if (_wait == wait && state != wait.state) {
      await _setWait(wait.standing(state));
    }
    return state;
  }

  @override
  Future<bool> deleteWaitingAccount() async {
    final wait = _waiting();
    final deleted = await _base.waiting.deleteAccount(pass: wait.pass);
    if (deleted && _wait == wait) {
      await _setWait(null);
    }
    return deleted;
  }

  @override
  Future<void> stopWaiting() async {
    final wait = _wait;
    if (wait == null) {
      return;
    }
    // Approved or ended, the instance knows the pass no more.
    if (wait.state
        case AccountWaitState.waiting || AccountWaitState.suspended) {
      try {
        await _base.waiting.forget(pass: wait.pass);
      } on Exception catch (error) {
        // Out of reach: the pass runs out within 30 days all the same.
        log('Forgetting the pass failed: ${error.runtimeType}', name: 'Auth');
      }
    }
    await _setWait(null);
  }

  AccountWait _waiting() => _wait ?? (throw StateError('Nothing waits here.'));

  /// Puts [wait] in place of the device's, kept even where the keyring
  /// can't take it: the wait screen shows it all the same, until the app
  /// starts again.
  Future<void> _setWait(AccountWait? wait) async {
    _wait = wait;
    _changes.add(status);
    await _keep(wait);
  }

  Future<void> _keep(AccountWait? wait) async {
    try {
      await _waits.keep(wait);
    } on Object catch (error) {
      // Its type only: never what the keyring was to hold.
      log('Keeping the wait failed: ${error.runtimeType}', name: 'Auth');
    }
  }

  /// Stops listening; the owner calls it when the app shuts down.
  Future<void> dispose() async {
    _client.auth.authInfoListenable.removeListener(_onAuthInfoChanged);
    await _changes.close();
  }

  void _onAuthInfoChanged() => _changes.add(status);
}
