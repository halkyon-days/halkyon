import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/stored_workout.dart';

/// The person's workouts as home lists them (ADR 0030, D24): newest first,
/// those this device can't open last; read again whenever they change, here
/// or on another device. A deletion leaves the list at once and can be
/// undone for a moment ([DelayedDeletions]).
class WorkoutsCubit(
  final WorkoutRepository _workouts,
  final DelayedDeletions _deletions,
) extends Cubit<WorkoutsState> {
  this : super(const WorkoutsState());

  StreamSubscription<void>? _changes;
  StreamSubscription<Set<String>>? _pending;

  /// Reads the workouts, and follows them.
  Future<void> open() async {
    _changes = _workouts.changes.listen((_) => unawaited(_read()));
    _pending = _deletions.watchPending().listen((pending) {
      if (!isClosed) {
        emit(state._with(pending: pending));
      }
    });
    await _read();
  }

  /// Deletes the workout [id] once the moment to undo it is over.
  void delete(String id) => _deletions.delete(id);

  /// Keeps the workout [id] after all.
  void undo(String id) => _deletions.undo(id);

  Future<void> _read() async {
    final all = await _workouts.all();
    final opened = [
      for (final workout in all)
        if (workout.content != null) workout,
    ]..sort((a, b) => b.content!.startedAt.compareTo(a.content!.startedAt));
    if (!isClosed) {
      emit(
        state._with(
          all: [
            ...opened,
            for (final workout in all)
              if (workout.content == null) workout,
          ],
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    await _pending?.cancel();
    await super.close();
  }
}

/// The workouts home lists.
final class const WorkoutsState({
  /// Whether they were read once.
  final bool loaded = false,
  final List<StoredWorkout> _all = const [],
  final Set<String> _pending = const {},
}) with Equatable {
  /// The workouts to list: all but those being deleted.
  List<StoredWorkout> get visible => [
    for (final workout in _all)
      if (!_pending.contains(workout.id)) workout,
  ];

  WorkoutsState _with({List<StoredWorkout>? all, Set<String>? pending}) =>
      WorkoutsState(
        loaded: loaded || all != null,
        all: all ?? _all,
        pending: pending ?? _pending,
      );

  @override
  List<Object?> get props => [loaded, _all, _pending];
}
