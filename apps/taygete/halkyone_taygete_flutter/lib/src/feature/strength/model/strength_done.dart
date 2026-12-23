import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise.dart';

/// A set as it was done (ADR 0035, D3): its [exercise], [reps] repetitions
/// or [seconds] held, at [grams] where it was loaded, finished at [doneAt]
/// (UTC).
final class const DoneSet({
  required final Exercise exercise,
  final int? reps,
  final int? seconds,
  final int? grams,
  required final DateTime doneAt,
}) with Equatable {
  @override
  List<Object?> get props => [exercise, reps, seconds, grams, doneAt];
}

/// What a strength workout did (ADR 0035, D3): the plan it followed, the
/// place it was done at, and its [sets] in the order they were done.
final class const WorkoutStrength({
  final String? planName,
  final String? placeName,
  required final List<DoneSet> sets,
}) with Equatable {
  /// The exercises done, in the order first done, each with its sets.
  List<(Exercise, List<DoneSet>)> get byExercise {
    final groups = <Exercise, List<DoneSet>>{};
    for (final set in sets) {
      (groups[set.exercise] ??= []).add(set);
    }
    return [for (final MapEntry(:key, :value) in groups.entries) (key, value)];
  }

  /// The weight moved: each set's weight times its repetitions, in grams.
  int get volumeGrams => sets.fold(
    0,
    (sum, set) => sum + (set.grams ?? 0) * (set.reps ?? 0),
  );

  @override
  List<Object?> get props => [planName, placeName, sets];
}
