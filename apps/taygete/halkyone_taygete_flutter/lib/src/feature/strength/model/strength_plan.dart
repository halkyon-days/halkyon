import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise.dart';

/// A set as planned: [reps] repetitions, or held for [seconds] (a timed
/// exercise's), at [grams] where the exercise is loaded (none: as the
/// person chooses then).
final class const StrengthSet({
  final int? reps,
  final int? seconds,
  final int? grams,
}) with Equatable {
  StrengthSet copyWith({int? reps, int? seconds, int? grams}) => StrengthSet(
    reps: reps ?? this.reps,
    seconds: seconds ?? this.seconds,
    grams: grams ?? this.grams,
  );

  @override
  List<Object?> get props => [reps, seconds, grams];
}

/// An exercise in a plan, with its sets.
final class const PlannedExercise({
  required final Exercise exercise,
  required final List<StrengthSet> sets,
}) with Equatable {
  PlannedExercise copyWith({Exercise? exercise, List<StrengthSet>? sets}) =>
      PlannedExercise(
        exercise: exercise ?? this.exercise,
        sets: sets ?? this.sets,
      );

  @override
  List<Object?> get props => [exercise, sets];
}

/// What a block is, by how many exercises it holds (ADR 0035, D2).
enum BlockKind() {
  single,
  superset,
  circuit,
}

/// A block of a plan (ADR 0035, D2): one exercise, its sets one after the
/// other with [rest] between them; or several done in turn, a round being
/// each one's next set, [rest] after each round and [restBetween] between
/// the exercises of a round. An exercise of fewer sets drops out of the
/// later rounds.
final class const StrengthBlock({
  required final List<PlannedExercise> exercises,
  final Duration rest = const Duration(seconds: 90),
  final Duration restBetween = Duration.zero,
}) with Equatable {
  BlockKind get kind => switch (exercises.length) {
    <= 1 => BlockKind.single,
    2 => BlockKind.superset,
    _ => BlockKind.circuit,
  };

  /// How many rounds it has: its exercises' most sets.
  int get rounds => exercises.fold(
    0,
    (most, exercise) =>
        exercise.sets.length > most ? exercise.sets.length : most,
  );

  StrengthBlock copyWith({
    List<PlannedExercise>? exercises,
    Duration? rest,
    Duration? restBetween,
  }) => StrengthBlock(
    exercises: exercises ?? this.exercises,
    rest: rest ?? this.rest,
    restBetween: restBetween ?? this.restBetween,
  );

  @override
  List<Object?> get props => [exercises, rest, restBetween];
}

/// One set's place in a plan's order: its `block`, the `exercise` within
/// it and the `set` of that exercise (also the block's round).
typedef SetAt = ({int block, int exercise, int set});

/// A strength plan (ADR 0035): its [name] and its [blocks].
final class const StrengthPlanContent({
  required final String name,
  final List<StrengthBlock> blocks = const [],
}) with Equatable {
  /// Every set in the order it is done: a block's rounds, each round its
  /// exercises in turn.
  List<SetAt> get order => [
    for (final (b, block) in blocks.indexed)
      for (var round = 0; round < block.rounds; round++)
        for (final (e, exercise) in block.exercises.indexed)
          if (round < exercise.sets.length) (block: b, exercise: e, set: round),
  ];

  /// Every exercise, in order.
  Iterable<Exercise> get exercises => [
    for (final block in blocks)
      for (final planned in block.exercises) planned.exercise,
  ];

  /// What [place] lacks for this plan's exercises, each need once, in the
  /// order the exercises first need them; nothing where it can all be done
  /// there (ADR 0035, D4).
  List<ExerciseNeed> missingAt(PlaceContent place) => {
    for (final exercise in exercises) ...exercise.missingAt(place),
  }.toList();

  StrengthPlanContent copyWith({String? name, List<StrengthBlock>? blocks}) =>
      StrengthPlanContent(
        name: name ?? this.name,
        blocks: blocks ?? this.blocks,
      );

  @override
  List<Object?> get props => [name, blocks];
}

/// A strength plan as the person's devices keep it; [content] null where
/// it doesn't open here.
final class const StoredStrengthPlan(
  final String id,
  final StrengthPlanContent? content,
) with Equatable {
  @override
  List<Object?> get props => [id, content];
}
