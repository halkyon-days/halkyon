import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/profile/data/public_profile_repository.dart';
import 'package:halkyone_app/src/profile/model/public_profile.dart';

/// Whether the handle being typed could be the person's.
enum ProfileHandleCheck() {
  /// Nothing typed, or the person's own handle: nothing to say.
  none,

  /// Being asked of the instance.
  checking,

  /// Free.
  free,

  /// Refused: [ProfileHandleState.problem] says why.
  refused,

  /// The instance couldn't be asked; saving will say.
  unknown,
}

/// The handle typed, and what the instance says of it.
final class const ProfileHandleState({
  final String handle = '',
  final ProfileHandleCheck check = ProfileHandleCheck.none,
  final ProfileProblem? problem,
}) with Equatable {
  @override
  List<Object?> get props => [handle, check, problem];
}

/// Asks the instance whether a handle could be the person's while it is
/// typed (decided 2026-10-12), once typing pauses, and says only what it
/// says of the handle typed last. The person's own handle needs
/// no asking.
class ProfileHandleCubit(
  final PublicProfileRepository _profiles, {
  final String? _current,
}) extends Cubit<ProfileHandleState> {
  this : super(ProfileHandleState(handle: _current ?? ''));

  /// How long typing must pause before the instance is asked.
  static const pause = Duration(milliseconds: 300);

  Timer? _pause;

  /// The person typed [handle].
  void typed(String handle) {
    _pause?.cancel();
    final trimmed = handle.trim();
    if (trimmed.isEmpty || trimmed == _current) {
      emit(ProfileHandleState(handle: trimmed));
      return;
    }
    emit(
      ProfileHandleState(handle: trimmed, check: ProfileHandleCheck.checking),
    );
    _pause = Timer(pause, () => unawaited(_ask(trimmed)));
  }

  Future<void> _ask(String handle) async {
    ProfileHandleState answer;
    try {
      answer = switch (await _profiles.checkHandle(handle)) {
        null => ProfileHandleState(
          handle: handle,
          check: ProfileHandleCheck.free,
        ),
        final problem => ProfileHandleState(
          handle: handle,
          check: ProfileHandleCheck.refused,
          problem: problem,
        ),
      };
    } on Object catch (error) {
      log('Checking a handle failed', name: 'Profile', error: error);
      answer = ProfileHandleState(
        handle: handle,
        check: ProfileHandleCheck.unknown,
      );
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
