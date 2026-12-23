import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise_catalogue.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_plan.dart';

// What the strength tests share.

final squat = catalogued('backSquat')!;
final pullUp = catalogued('pullUp')!;
final dip = catalogued('dip')!;
final pushUp = catalogued('pushUp')!;

StrengthSet reps(int reps, [int? grams]) =>
    StrengthSet(reps: reps, grams: grams);

/// Squats, three sets, then pull-ups and dips as a superset of two rounds.
final plan = StrengthPlanContent(
  name: 'Day A',
  blocks: [
    StrengthBlock(
      exercises: [
        PlannedExercise(
          exercise: squat,
          sets: [reps(5, 60000), reps(5, 80000), reps(5, 100000)],
        ),
      ],
      rest: const Duration(minutes: 3),
    ),
    StrengthBlock(
      exercises: [
        PlannedExercise(exercise: pullUp, sets: [reps(8), reps(8), reps(6)]),
        PlannedExercise(exercise: dip, sets: [reps(10), reps(10)]),
      ],
      restBetween: const Duration(seconds: 15),
    ),
  ],
);
