import 'dart:async';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_session_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_done.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_session.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';

/// Where a session is.
enum SessionPhase() {
  running,
  saving,
  saved,
  abandoned,
}

/// A strength session under way (ADR 0035, D3): each set done as typed
/// over the plan, skipped, or its exercise swapped (D4); the rest counted
/// down a second at a time, [StrengthSessionState.restsEnded] counting up as
/// each rest runs out; kept in [_store] after every change; saved as a
/// workout or let go.
class StrengthSessionCubit(
  final StrengthSessionStore _store,
  final WorkoutRepository _workouts, {
  required StrengthSession session,

  /// The place it is done at, whose equipment makes the weights up; null
  /// where none is chosen.
  final PlaceContent? place,
}) extends Cubit<StrengthSessionState> {
  this
    : super(
        StrengthSessionState(session: session, place: place, now: clock.now()),
      );

  Timer? _ticker;

  /// Keeps the session as it starts, and follows a rest kept with it.
  Future<void> open() async {
    await _store.write(state.session);
    _follow();
  }

  /// The next set done as [reps] repetitions or [seconds], at [grams].
  Future<void> done({int? reps, int? seconds, int? grams}) async {
    final at = state.session.next;
    if (at == null) {
      return;
    }
    final now = clock.now().toUtc();
    await _change(
      state.session.withDone(
        DoneSet(
          exercise: state.session.exerciseAt(at),
          reps: reps,
          seconds: seconds,
          grams: grams,
          doneAt: now,
        ),
        now,
      ),
    );
  }

  Future<void> skip() => _change(state.session.withSkipped());

  /// The next set's exercise swapped for [exercise] for the rest of the
  /// session.
  Future<void> swap(Exercise exercise) async {
    final at = state.session.next;
    if (at != null) {
      await _change(state.session.withSwap(at.block, at.exercise, exercise));
    }
  }

  Future<void> skipRest() => _change(state.session.withoutRest());

  /// Saves what was done as a workout, ended now, and lets the session go;
  /// the workout's id, or null for one with nothing done.
  Future<String?> finish() async {
    if (state.session.done.isEmpty) {
      await abandon();
      return null;
    }
    emit(state._with(phase: SessionPhase.saving));
    final id = await _workouts.save(
      state.session.toWorkout(clock.now().toUtc()),
      const [],
    );
    await _store.clear();
    _ticker?.cancel();
    emit(state._with(phase: SessionPhase.saved, workoutId: id));
    return id;
  }

  /// Lets the session go without saving it.
  Future<void> abandon() async {
    await _store.clear();
    _ticker?.cancel();
    emit(state._with(phase: SessionPhase.abandoned));
  }

  Future<void> _change(StrengthSession session) async {
    emit(state._with(session: session, now: clock.now()));
    await _store.write(session);
    _follow();
  }

  /// Ticks while a rest runs, once more as it ends.
  void _follow() {
    _ticker?.cancel();
    if (!state.session.restsAt(clock.now())) {
      return;
    }
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final now = clock.now();
      if (isClosed) {
        return;
      }
      if (state.session.restsAt(now)) {
        emit(state._with(now: now));
      } else {
        _ticker?.cancel();
        emit(
          state._with(
            session: state.session.withoutRest(),
            now: now,
            restsEnded: state.restsEnded + 1,
          ),
        );
        unawaited(_store.write(state.session));
      }
    });
  }

  @override
  Future<void> close() async {
    _ticker?.cancel();
    await super.close();
  }
}

final class const StrengthSessionState({
  required final StrengthSession session,
  required final PlaceContent? place,
  required final DateTime now,
  final SessionPhase phase = SessionPhase.running,
  final String? workoutId,

  /// How many rests ran out while followed, so the screen rings as it
  /// counts up.
  final int restsEnded = 0,
}) with Equatable {
  /// What is left of the rest; null while none runs.
  Duration? get restLeft => switch (session.restUntil) {
    final until? when until.isAfter(now) => until.difference(now),
    _ => null,
  };

  StrengthSessionState _with({
    StrengthSession? session,
    DateTime? now,
    SessionPhase? phase,
    String? workoutId,
    int? restsEnded,
  }) => StrengthSessionState(
    session: session ?? this.session,
    place: place,
    now: now ?? this.now,
    phase: phase ?? this.phase,
    workoutId: workoutId ?? this.workoutId,
    restsEnded: restsEnded ?? this.restsEnded,
  );

  @override
  List<Object?> get props => [
    session,
    place,
    now,
    phase,
    workoutId,
    restsEnded,
  ];
}
