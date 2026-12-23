import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// What a step of a plan is for (ADR 0030, D42).
enum StepKind() {
  warmUp,
  work,
  recovery,
  coolDown,
}

/// How a step ends: after a time, after a distance, or with a lap tap.
sealed class const StepEnd() with Equatable;

final class const EndAfterTime(final Duration time) extends StepEnd {
  @override
  List<Object?> get props => [time];
}

final class const EndAfterDistance(final int metres) extends StepEnd {
  @override
  List<Object?> get props => [metres];
}

final class const EndWithLap() extends StepEnd {
  @override
  List<Object?> get props => const [];
}

/// What a target measures, and in what: pace in seconds per km, speed in
/// km/h, heart rate in bpm, a heart-rate zone (1 to 5), the rower's split in
/// seconds per 500 m, its watts, its strokes a minute.
enum TargetKind() {
  pace,
  speed,
  heartRate,
  heartZone,
  split,
  watts,
  strokeRate;

  /// Whether a lower figure is the harder: a pace's, a split's.
  bool get lowerIsFaster => this == pace || this == split;
}

/// A step's target: a range of [kind] from [low] to [high], both held;
/// a zone's both its number.
final class const Target(
  final TargetKind kind,
  final double low,
  final double high,
) with Equatable {
  /// Heart-rate zone [zone], 1 to 5.
  new zone(int zone)
    : this(TargetKind.heartZone, zone.toDouble(), zone.toDouble());

  @override
  List<Object?> get props => [kind, low, high];
}

/// One step of a plan.
final class const PlanStep({
  required final StepKind kind,
  required final StepEnd end,
  final Target? target,
}) with Equatable {
  @override
  List<Object?> get props => [kind, end, target];
}

/// Steps run [repeat] times in a row; a single step is a block of one.
final class const PlanBlock({
  required final List<PlanStep> steps,
  final int repeat = 1,
}) with Equatable {
  @override
  List<Object?> get props => [steps, repeat];
}

/// A step as a recording runs it: the step, which round of its block, of how
/// many.
typedef RunStep = ({PlanStep step, int round, int rounds});

/// An interval plan (D42): its name, what it is for (null: any activity),
/// its blocks, and whether a step off its target is told.
final class const PlanContent({
  required final String name,
  required final List<PlanBlock> blocks,
  final Activity? activity,
  final bool offTargetCues = true,
}) with Equatable {
  /// Every step in the order a recording runs them, each block's rounds
  /// spelled out.
  List<RunStep> get run => [
    for (final block in blocks)
      for (var round = 1; round <= block.repeat; round++)
        for (final step in block.steps)
          (step: step, round: round, rounds: block.repeat),
  ];

  /// How long its timed steps take together, and how far its measured
  /// steps go; the rest ends with a lap tap.
  Duration get timed => run.fold(
    Duration.zero,
    (sum, s) => s.step.end is EndAfterTime
        ? sum + (s.step.end as EndAfterTime).time
        : sum,
  );

  int get metres => run.fold(
    0,
    (sum, s) => switch (s.step.end) {
      EndAfterDistance(:final metres) => sum + metres,
      _ => sum,
    },
  );

  @override
  List<Object?> get props => [name, blocks, activity, offTargetCues];
}

/// The heart rates zone [zone] (1 to 5) spans for a highest rate of
/// [maxHeartRate] (D42): Polar's and most watches', 50–60 % up to 90–100 %.
({int low, int high}) heartZone(int zone, int maxHeartRate) => (
  low: (maxHeartRate * (40 + 10 * zone) / 100).round(),
  high: (maxHeartRate * (50 + 10 * zone) / 100).round(),
);
