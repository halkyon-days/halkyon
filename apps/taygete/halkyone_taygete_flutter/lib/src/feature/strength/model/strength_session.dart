import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_done.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// A strength session under way (ADR 0035, D3), a pure state on the time:
/// the [plan] followed at the place named [placeName], since [startedAt];
/// the sets [done] and [skipped], the exercises [swaps] put in place of
/// the plan's (by block and exercise, as `'block.exercise'`), and the rest
/// running until [restUntil].
final class const StrengthSession({
  required final StrengthPlanContent plan,
  final String? placeName,
  required final DateTime startedAt,
  final List<({SetAt at, DoneSet set})> done = const [],
  final Set<SetAt> skipped = const {},
  final Map<String, Exercise> swaps = const {},
  final DateTime? restUntil,
}) with Equatable {
  static String swapKey(int block, int exercise) => '$block.$exercise';

  /// The set to do next; null once every set is done or skipped.
  SetAt? get next {
    final through = {for (final each in done) each.at, ...skipped};
    for (final at in plan.order) {
      if (!through.contains(at)) {
        return at;
      }
    }
    return null;
  }

  /// The exercise done at [at]: its swap, or the plan's.
  Exercise exerciseAt(SetAt at) =>
      swaps[swapKey(at.block, at.exercise)] ??
      plan.blocks[at.block].exercises[at.exercise].exercise;

  /// The set [at] as planned.
  StrengthSet plannedAt(SetAt at) =>
      plan.blocks[at.block].exercises[at.exercise].sets[at.set];

  /// The set done before at [at]'s exercise, in this session; null for its
  /// first.
  DoneSet? doneBefore(SetAt at) {
    DoneSet? last;
    for (final each in done) {
      if (each.at.block == at.block &&
          each.at.exercise == at.exercise &&
          each.at.set < at.set) {
        last = each.set;
      }
    }
    return last;
  }

  /// [set], done at [now], the rest after it started.
  StrengthSession withDone(DoneSet set, DateTime now) {
    final at = next;
    if (at == null) {
      return this;
    }
    final after = _with(done: [...done, (at: at, set: set)]);
    final rest = after._restAfter(at);
    return after._with(
      restUntil: rest == null || rest == Duration.zero ? null : now.add(rest),
      endRest: rest == null || rest == Duration.zero,
    );
  }

  /// The next set left out, no rest after it.
  StrengthSession withSkipped() => switch (next) {
    final at? => _with(skipped: {...skipped, at}, endRest: true),
    null => this,
  };

  /// The exercise at [block], [exercise] swapped for [swap] for the rest of
  /// the session.
  StrengthSession withSwap(int block, int exercise, Exercise swap) =>
      _with(swaps: {...swaps, swapKey(block, exercise): swap});

  /// The rest ended now.
  StrengthSession withoutRest() => _with(endRest: true);

  /// Whether a rest runs at [now].
  bool restsAt(DateTime now) => restUntil?.isAfter(now) ?? false;

  /// The rest due after the set [at], before the next: none where nothing
  /// follows; between a block's exercises within a round its rest between
  /// them; otherwise the block's rest (which also leads into the next
  /// block).
  Duration? _restAfter(SetAt at) {
    final following = next;
    if (following == null) {
      return null;
    }
    final block = plan.blocks[at.block];
    if (following.block == at.block &&
        following.set == at.set &&
        block.exercises.length > 1) {
      return block.restBetween;
    }
    return block.rest;
  }

  /// The session as a workout, ended at [endedAt].
  WorkoutContent toWorkout(DateTime endedAt) => WorkoutContent(
    activity: Activity.strength,
    startedAt: startedAt,
    endedAt: endedAt,
    name: plan.name.isEmpty ? null : plan.name,
    movingTime: endedAt.difference(startedAt),
    strength: WorkoutStrength(
      planName: plan.name.isEmpty ? null : plan.name,
      placeName: placeName,
      sets: [for (final each in done) each.set],
    ),
  );

  StrengthSession _with({
    List<({SetAt at, DoneSet set})>? done,
    Set<SetAt>? skipped,
    Map<String, Exercise>? swaps,
    DateTime? restUntil,
    bool endRest = false,
  }) => StrengthSession(
    plan: plan,
    placeName: placeName,
    startedAt: startedAt,
    done: done ?? this.done,
    skipped: skipped ?? this.skipped,
    swaps: swaps ?? this.swaps,
    restUntil: endRest ? null : restUntil ?? this.restUntil,
  );

  @override
  List<Object?> get props => [
    plan,
    placeName,
    startedAt,
    done,
    skipped,
    swaps,
    restUntil,
  ];
}
