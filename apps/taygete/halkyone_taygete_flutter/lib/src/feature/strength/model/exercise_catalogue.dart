import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise.dart';

// The exercises Taygete knows (ADR 0035, D1). An id never changes, as plans
// and workouts keep it; each is named by the app's texts
// (`exerciseName`), and a new one needs its name in every language.

const _b = ExerciseNeed.barbell;
const _dumbbells = ExerciseNeed.dumbbells;
const _bench = ExerciseNeed.bench;
const _rack = ExerciseNeed.rack;
const _cable = ExerciseNeed.cableMachine;

/// The catalogue, by pattern.
const exerciseCatalogue = <Exercise>[
  // Squats and lunges.
  Exercise(
    id: 'backSquat',
    needs: [_b, _rack],
    load: ExerciseLoad.barbell,
    pattern: MovementPattern.squat,
  ),
  Exercise(
    id: 'frontSquat',
    needs: [_b, _rack],
    load: ExerciseLoad.barbell,
    pattern: MovementPattern.squat,
  ),
  Exercise(
    id: 'gobletSquat',
    needs: [_dumbbells],
    load: ExerciseLoad.dumbbell,
    pattern: MovementPattern.squat,
  ),
  Exercise(
    id: 'kettlebellGobletSquat',
    needs: [ExerciseNeed.kettlebell],
    load: ExerciseLoad.kettlebell,
    pattern: MovementPattern.squat,
  ),
  Exercise(
    id: 'bodyweightSquat',
    load: ExerciseLoad.body,
    pattern: MovementPattern.squat,
  ),
  Exercise(
    id: 'lunge',
    needs: [_dumbbells],
    load: ExerciseLoad.dumbbellPair,
    pattern: MovementPattern.lunge,
  ),
  Exercise(
    id: 'bulgarianSplitSquat',
    needs: [_bench, _dumbbells],
    load: ExerciseLoad.dumbbellPair,
    pattern: MovementPattern.lunge,
  ),
  Exercise(
    id: 'bodyweightLunge',
    load: ExerciseLoad.body,
    pattern: MovementPattern.lunge,
  ),
  // Hinges.
  Exercise(
    id: 'deadlift',
    needs: [_b],
    load: ExerciseLoad.barbell,
    pattern: MovementPattern.hinge,
  ),
  Exercise(
    id: 'romanianDeadlift',
    needs: [_b],
    load: ExerciseLoad.barbell,
    pattern: MovementPattern.hinge,
  ),
  Exercise(
    id: 'trapBarDeadlift',
    needs: [ExerciseNeed.trapBar],
    load: ExerciseLoad.trapBar,
    pattern: MovementPattern.hinge,
  ),
  Exercise(
    id: 'dumbbellRomanianDeadlift',
    needs: [_dumbbells],
    load: ExerciseLoad.dumbbellPair,
    pattern: MovementPattern.hinge,
  ),
  Exercise(
    id: 'kettlebellSwing',
    needs: [ExerciseNeed.kettlebell],
    load: ExerciseLoad.kettlebell,
    pattern: MovementPattern.hinge,
  ),
  Exercise(
    id: 'hipThrust',
    needs: [_b, _bench],
    load: ExerciseLoad.barbell,
    pattern: MovementPattern.hinge,
  ),
  Exercise(
    id: 'gluteBridge',
    load: ExerciseLoad.body,
    pattern: MovementPattern.hinge,
  ),
  // Pushes.
  Exercise(
    id: 'benchPress',
    needs: [_b, _bench, _rack],
    load: ExerciseLoad.barbell,
    pattern: MovementPattern.horizontalPush,
  ),
  Exercise(
    id: 'inclineBenchPress',
    needs: [_b, _bench, _rack],
    load: ExerciseLoad.barbell,
    pattern: MovementPattern.horizontalPush,
  ),
  Exercise(
    id: 'dumbbellBenchPress',
    needs: [_dumbbells, _bench],
    load: ExerciseLoad.dumbbellPair,
    pattern: MovementPattern.horizontalPush,
  ),
  Exercise(
    id: 'pushUp',
    load: ExerciseLoad.body,
    pattern: MovementPattern.horizontalPush,
  ),
  Exercise(
    id: 'dip',
    needs: [ExerciseNeed.dipBars],
    load: ExerciseLoad.body,
    pattern: MovementPattern.verticalPush,
  ),
  Exercise(
    id: 'overheadPress',
    needs: [_b],
    load: ExerciseLoad.barbell,
    pattern: MovementPattern.verticalPush,
  ),
  Exercise(
    id: 'dumbbellShoulderPress',
    needs: [_dumbbells],
    load: ExerciseLoad.dumbbellPair,
    pattern: MovementPattern.verticalPush,
  ),
  Exercise(
    id: 'pikePushUp',
    load: ExerciseLoad.body,
    pattern: MovementPattern.verticalPush,
  ),
  // Pulls.
  Exercise(
    id: 'barbellRow',
    needs: [_b],
    load: ExerciseLoad.barbell,
    pattern: MovementPattern.horizontalPull,
  ),
  Exercise(
    id: 'dumbbellRow',
    needs: [_dumbbells, _bench],
    load: ExerciseLoad.dumbbell,
    pattern: MovementPattern.horizontalPull,
  ),
  Exercise(
    id: 'cableRow',
    needs: [_cable],
    load: ExerciseLoad.cable,
    pattern: MovementPattern.horizontalPull,
  ),
  Exercise(
    id: 'invertedRow',
    needs: [_rack],
    load: ExerciseLoad.body,
    pattern: MovementPattern.horizontalPull,
  ),
  Exercise(
    id: 'bandPullApart',
    needs: [ExerciseNeed.bands],
    load: ExerciseLoad.band,
    pattern: MovementPattern.horizontalPull,
  ),
  Exercise(
    id: 'facePull',
    needs: [_cable],
    load: ExerciseLoad.cable,
    pattern: MovementPattern.horizontalPull,
  ),
  Exercise(
    id: 'pullUp',
    needs: [ExerciseNeed.pullUpBar],
    load: ExerciseLoad.body,
    pattern: MovementPattern.verticalPull,
  ),
  Exercise(
    id: 'chinUp',
    needs: [ExerciseNeed.pullUpBar],
    load: ExerciseLoad.body,
    pattern: MovementPattern.verticalPull,
  ),
  Exercise(
    id: 'latPulldown',
    needs: [_cable],
    load: ExerciseLoad.cable,
    pattern: MovementPattern.verticalPull,
  ),
  Exercise(
    id: 'bandPulldown',
    needs: [ExerciseNeed.bands],
    load: ExerciseLoad.band,
    pattern: MovementPattern.verticalPull,
  ),
  // Arms and shoulders.
  Exercise(
    id: 'barbellCurl',
    needs: [_b],
    load: ExerciseLoad.barbell,
    pattern: MovementPattern.curl,
  ),
  Exercise(
    id: 'ezBarCurl',
    needs: [ExerciseNeed.ezBar],
    load: ExerciseLoad.ezBar,
    pattern: MovementPattern.curl,
  ),
  Exercise(
    id: 'dumbbellCurl',
    needs: [_dumbbells],
    load: ExerciseLoad.dumbbellPair,
    pattern: MovementPattern.curl,
  ),
  Exercise(
    id: 'hammerCurl',
    needs: [_dumbbells],
    load: ExerciseLoad.dumbbellPair,
    pattern: MovementPattern.curl,
  ),
  Exercise(
    id: 'tricepsPushdown',
    needs: [_cable],
    load: ExerciseLoad.cable,
    pattern: MovementPattern.extension,
  ),
  Exercise(
    id: 'skullCrusher',
    needs: [ExerciseNeed.ezBar, _bench],
    load: ExerciseLoad.ezBar,
    pattern: MovementPattern.extension,
  ),
  Exercise(
    id: 'overheadTricepsExtension',
    needs: [_dumbbells],
    load: ExerciseLoad.dumbbell,
    pattern: MovementPattern.extension,
  ),
  Exercise(
    id: 'benchDip',
    needs: [_bench],
    load: ExerciseLoad.body,
    pattern: MovementPattern.extension,
  ),
  Exercise(
    id: 'lateralRaise',
    needs: [_dumbbells],
    load: ExerciseLoad.dumbbellPair,
    pattern: MovementPattern.raise,
  ),
  Exercise(
    id: 'cableLateralRaise',
    needs: [_cable],
    load: ExerciseLoad.cable,
    pattern: MovementPattern.raise,
  ),
  Exercise(
    id: 'calfRaise',
    load: ExerciseLoad.body,
    pattern: MovementPattern.calf,
  ),
  // Core and carries.
  Exercise(
    id: 'plank',
    load: ExerciseLoad.body,
    pattern: MovementPattern.core,
    timed: true,
  ),
  Exercise(
    id: 'sidePlank',
    load: ExerciseLoad.body,
    pattern: MovementPattern.core,
    timed: true,
  ),
  Exercise(
    id: 'hangingLegRaise',
    needs: [ExerciseNeed.pullUpBar],
    load: ExerciseLoad.body,
    pattern: MovementPattern.core,
  ),
  Exercise(
    id: 'crunch',
    load: ExerciseLoad.body,
    pattern: MovementPattern.core,
  ),
  Exercise(
    id: 'farmersCarry',
    needs: [_dumbbells],
    load: ExerciseLoad.dumbbellPair,
    pattern: MovementPattern.carry,
    timed: true,
  ),
];

/// The catalogue's exercise [id]; null for one this app doesn't know.
Exercise? catalogued(String id) => _byId[id];

final _byId = {
  for (final exercise in exerciseCatalogue) exercise.id!: exercise,
};

/// The catalogue's exercises moving as [exercise] does that [canDo] allows,
/// [exercise] itself left out: what it may be swapped for (ADR 0035, D4).
List<Exercise> swapsFor(
  Exercise exercise,
  bool Function(Exercise exercise) canDo,
) => [
  for (final other in exerciseCatalogue)
    if (other.pattern == exercise.pattern &&
        other.id != exercise.id &&
        canDo(other))
      other,
];
