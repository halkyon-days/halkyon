import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/auth/data/auth_repository.dart';
import 'package:halkyone_app/src/auth/model/account_wait.dart';
import 'package:halkyone_app/src/auth/model/auth_status.dart';

/// Keeps a person signed in: follows who is signed in, and signs out on
/// request. Nobody signed in (at a first start, after signing out or
/// deleting the account, or once the server ended the session), it asks
/// how to start: every account has a way in, and nothing is made until the
/// person chooses (ADR 0020, D4). An anonymous account's session left from
/// before they went ends as the app starts, the account deleted (D25). An
/// account that waits for the instance's operator has no session but its
/// wait (Halkyon's ADR 0021, D31).
class SessionBloc(final AuthRepository _auth)
    extends Bloc<SessionEvent, SessionState> {
  this : super(const SessionStateLoading()) {
    on<SessionEventStarted>(_onStarted);
    on<SessionEventSignOutRequested>(_onSignOutRequested);
    on<SessionEventDeleteRequested>(_onDeleteRequested);
  }

  Future<void> _onStarted(
    SessionEventStarted event,
    Emitter<SessionState> emit,
  ) async {
    if (_auth.isAnonymous) {
      try {
        await _auth.endAnonymousSession();
      } on Object catch (error, st) {
        // Only the device's own storage fails it: the session stays, but
        // nothing works in it any more ([_stateOf]).
        addError(error, st);
      }
    }
    emit(_stateOf(_auth.status));
    await emit.forEach<AuthStatus>(_auth.statusChanges, onData: _stateOf);
  }

  Future<void> _onSignOutRequested(
    SessionEventSignOutRequested event,
    Emitter<SessionState> emit,
  ) => _onAccountAction(
    SessionAction.signOut,
    // The instance out of reach signs out on this device all the same
    // (Serverpod's `signOutDevice`), as signing out of a borrowed device
    // must work offline; only the device's own storage fails it.
    _auth.signOut,
    SessionProblem.signOutFailed,
    emit,
  );

  Future<void> _onDeleteRequested(
    SessionEventDeleteRequested event,
    Emitter<SessionState> emit,
  ) => _onAccountAction(
    SessionAction.delete,
    _auth.deleteAccount,
    SessionProblem.deleteFailed,
    emit,
  );

  /// Runs [action] for the signed-in person's account, their app in place
  /// meanwhile, [busy] saying what is under way: never through the launch
  /// screen ([SessionStateLoading]), which would close the app and, should
  /// [action] fail, open it again with no word of why. Done, the status
  /// change to signed out asks how to start; failed, the person stays,
  /// told so by [problem].
  Future<void> _onAccountAction(
    SessionAction busy,
    Future<void> Function() action,
    SessionProblem problem,
    Emitter<SessionState> emit,
  ) async {
    if (_auth.status case final SignedIn person) {
      emit(SessionStateActive(person, busy: busy));
    }
    try {
      await action();
    } on Object catch (error, st) {
      addError(error, st);
      emit(switch (_auth.status) {
        final SignedIn person => SessionStateActive(person, problem: problem),
        final status => _stateOf(status),
      });
    }
  }

  SessionState _stateOf(AuthStatus status) => switch (status) {
    // Nothing works in an anonymous account any more (D25): only one that
    // began before the app started could be signed in, and it has ended.
    SignedIn(isIdentified: false) => const SessionStateSignedOut(),
    SignedIn() => SessionStateActive(status),
    SignedOut() => const SessionStateSignedOut(),
    Waiting(:final wait) => SessionStateWaiting(wait),
  };
}

/// What happens to the session.
sealed class const SessionEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The app starts: follow who is signed in, and end an anonymous account's
/// session left from before (ADR 0020, D25).
final class const SessionEventStarted() extends SessionEvent;

/// The person confirmed that they want to sign out.
final class const SessionEventSignOutRequested() extends SessionEvent;

/// Delete the signed-in person with everything they have; the person has
/// confirmed it.
final class const SessionEventDeleteRequested() extends SessionEvent;

/// Whether the app has a signed-in person to work for.
sealed class const SessionState() with Equatable;

/// Finding out who is signed in.
final class const SessionStateLoading() extends SessionState {
  @override
  List<Object?> get props => const [];
}

/// A person is signed in.
final class const SessionStateActive(
  /// Who is signed in.
  final SignedIn person, {

  /// What is under way for the account (signing out, deleting it), while
  /// the person's app stays; null for nothing.
  final SessionAction? busy,

  /// Why the last of those failed, the person still signed in; null for
  /// none.
  final SessionProblem? problem,
}) extends SessionState {
  @override
  List<Object?> get props => [person, busy, problem];
}

/// What the person asked for their account, under way while their app
/// stays.
enum SessionAction() {
  /// Signing out.
  signOut,

  /// Deleting the account.
  delete,
}

/// Why signing out or deleting the account failed, the person still signed
/// in.
enum SessionProblem() {
  /// Signing out failed on this device: the instance not reached signs out
  /// here all the same, so only the device's own storage fails it.
  signOutFailed,

  /// Deleting the account failed, the instance not reached or refusing:
  /// nothing deleted.
  deleteFailed,
}

/// Nobody is signed in: the app asks how to start.
final class const SessionStateSignedOut() extends SessionState {
  @override
  List<Object?> get props => const [];
}

/// Nobody is signed in: an account signed in or up to here waits for the
/// instance's operator (Halkyon's ADR 0021, D31), and the app shows
/// where its wait stands.
final class const SessionStateWaiting(final AccountWait wait)
    extends SessionState {
  @override
  List<Object?> get props => [wait];
}
