import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/auth/data/auth_repository.dart';
import 'package:halkyone_app/src/auth/model/account_wait.dart';
import 'package:halkyone_app/src/auth/model/auth_status.dart';

/// Why the wait screen's last step failed.
enum WaitProblem() {
  /// The instance wasn't reached: asked again in a while.
  unreachable,

  /// Deleting the account failed: nothing deleted.
  deleteFailed,
}

/// What the wait screen shows besides the wait itself, which the session
/// holds (`SessionStateWaiting`).
final class const WaitState({
  /// Asking the instance, as the person asked to.
  final bool checking = false,

  /// Deleting the account.
  final bool deleting = false,
  final WaitProblem? problem,
}) with Equatable {
  @override
  List<Object?> get props => [checking, deleting, problem];
}

/// Follows an account's wait for the instance's operator (Halkyon's
/// ADR 0021, D31): asks where it stands as it opens, every [every], and
/// whenever the app comes back ([check]) or the person asks ([checkNow]),
/// until the account is approved or the wait ended; deletes a new account
/// with its pass, and stops waiting on this device.
class WaitCubit(
  final AuthRepository _auth, {
  final Duration every = const Duration(seconds: 30),
}) extends Cubit<WaitState> {
  this : super(const WaitState()) {
    _timer = Timer.periodic(every, (_) => unawaited(check()));
    unawaited(check());
  }

  late final Timer _timer;
  var _asking = false;

  /// Asks the instance where the wait stands, quietly.
  Future<void> check() => _look(shown: false);

  /// Asks the instance where the wait stands, as the person asked to.
  Future<void> checkNow() => _look(shown: true);

  Future<void> _look({required bool shown}) async {
    if (_asking || state.deleting || !_stillAsks) {
      return;
    }
    _asking = true;
    if (shown) {
      emit(const WaitState(checking: true));
    }
    try {
      await _auth.lookWhileWaiting();
      if (!isClosed) {
        emit(const WaitState());
      }
    } on Object catch (error) {
      log('Asking for the wait failed: ${error.runtimeType}', name: 'Auth');
      if (!isClosed) {
        emit(const WaitState(problem: WaitProblem.unreachable));
      }
    } finally {
      _asking = false;
    }
  }

  /// Whether there is anything left to ask: approved or ended, the
  /// instance knows the pass no more.
  bool get _stillAsks => switch (_auth.status) {
    Waiting(
      wait: AccountWait(
        state: AccountWaitState.waiting || AccountWaitState.suspended,
      ),
    ) =>
      true,
    _ => false,
  };

  /// Deletes the new account with all it has; the person has confirmed
  /// it. Deleted, the start screen follows; one the operator approved,
  /// refused or suspended meanwhile stays, and the wait is asked anew.
  Future<void> delete() async {
    emit(const WaitState(deleting: true));
    try {
      final deleted = await _auth.deleteWaitingAccount();
      if (isClosed) {
        return;
      }
      emit(const WaitState());
      if (!deleted) {
        await check();
      }
    } on Object catch (error) {
      log('Deleting the account failed: ${error.runtimeType}', name: 'Auth');
      if (!isClosed) {
        emit(const WaitState(problem: WaitProblem.deleteFailed));
      }
    }
  }

  /// Stops waiting on this device: back to the start, where the person
  /// signs in (once approved, as before), or waits anew once they do.
  Future<void> leave() => _auth.stopWaiting();

  @override
  Future<void> close() {
    _timer.cancel();
    return super.close();
  }
}
