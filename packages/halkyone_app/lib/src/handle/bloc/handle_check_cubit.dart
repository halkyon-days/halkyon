import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/handle/model/handle_problem.dart';

/// Whether the handle being typed could be the person's.
enum HandleCheck() {
  /// Nothing typed: nothing to say.
  none,

  /// Being asked of the instance.
  checking,

  /// Free.
  free,

  /// Refused: [HandleCheckState.problem] says why.
  refused,

  /// The instance couldn't be asked; going on will say.
  unknown,
}

/// The handle typed, and what the instance says of it.
final class const HandleCheckState({
  final String handle = '',
  final HandleCheck check = HandleCheck.none,
  final HandleProblem? problem,
}) with Equatable {
  /// Whether the instance refused the handle [typed] names.
  bool refuses(String typed) =>
      check == HandleCheck.refused && handle == handleOf(typed);

  @override
  List<Object?> get props => [handle, check, problem];
}

/// Asks the instance whether a handle could be the person's while it is
/// typed (ADR 0020, D26 and D30), through [_check] once typing pauses, and
/// says only what it says of the handle typed last. [_free], the handle the
/// instance suggested, is free without asking.
class HandleCheckCubit(
  final Future<HandleProblem?> Function(String handle) _check, {
  final String? _free,
}) extends Cubit<HandleCheckState> {
  this : super(const HandleCheckState());

  /// How long typing must pause before the instance is asked.
  static const pause = Duration(milliseconds: 300);

  Timer? _pause;

  /// The field holds [typed] now, typed or filled in.
  void typed(String typed) {
    final handle = handleOf(typed);
    if (handle == state.handle) {
      return;
    }
    _pause?.cancel();
    if (handle.isEmpty) {
      emit(const HandleCheckState());
    } else if (handle == _free) {
      emit(HandleCheckState(handle: handle, check: HandleCheck.free));
    } else {
      emit(HandleCheckState(handle: handle, check: HandleCheck.checking));
      _pause = Timer(pause, () => unawaited(_ask(handle)));
    }
  }

  Future<void> _ask(String handle) async {
    HandleCheckState answer;
    try {
      answer = switch (await _check(handle)) {
        null => HandleCheckState(handle: handle, check: HandleCheck.free),
        final problem => HandleCheckState(
          handle: handle,
          check: HandleCheck.refused,
          problem: problem,
        ),
      };
    } on Object catch (error) {
      log('Checking a handle failed', name: 'Handle', error: error);
      answer = HandleCheckState(handle: handle, check: HandleCheck.unknown);
    }
    // Only what is still typed.
    if (!isClosed && state.handle == handle) {
      emit(answer);
    }
  }

  @override
  Future<void> close() {
    _pause?.cancel();
    return super.close();
  }
}
