import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise_catalogue.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_done.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_session.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

import 'strength_fixtures.dart';

void main() {
  final start = DateTime.utc(2026, 11, 2, 18);

  group('a plan (ADR 0035, D2)', () {
    test('is done block by block, a superset in rounds, an exercise of '
        'fewer sets dropping out of the later ones', () {
      expect(plan.order, [
        (block: 0, exercise: 0, set: 0),
        (block: 0, exercise: 0, set: 1),
        (block: 0, exercise: 0, set: 2),
        (block: 1, exercise: 0, set: 0),
        (block: 1, exercise: 1, set: 0),
        (block: 1, exercise: 0, set: 1),
        (block: 1, exercise: 1, set: 1),
        (block: 1, exercise: 0, set: 2),
      ]);
      expect(plan.blocks.map((block) => block.kind), [
        BlockKind.single,
        BlockKind.superset,
      ]);
    });

    test('names what a place lacks for it, each need once (D4)', () {
      final home = PlaceContent.home('Home');
      expect(plan.missingAt(home), [ExerciseNeed.rack, ExerciseNeed.dipBars]);
      expect(plan.missingAt(PlaceContent.gym('Gym')), isEmpty);
      expect(
        plan.missingAt(const PlaceContent(name: 'Park')),
        [
          ExerciseNeed.barbell,
          ExerciseNeed.rack,
          ExerciseNeed.pullUpBar,
          ExerciseNeed.dipBars,
        ],
      );
    });

    test('swaps for an exercise move as it does and can be done there', () {
      final home = PlaceContent.home('Home');
      final swaps = swapsFor(
        dip,
        (exercise) => exercise.missingAt(home).isEmpty,
      );
      expect(swaps, contains(catalogued('pikePushUp')));
      expect(swaps, contains(catalogued('dumbbellShoulderPress')));
      expect(swaps, isNot(contains(dip)));
      expect(
        swaps.every((exercise) => exercise.pattern == dip.pattern),
        isTrue,
      );
    });
  });

  group('a session (ADR 0035, D3)', () {
    DoneSet did(Exercise exercise, int reps, DateTime at, [int? grams]) =>
        DoneSet(exercise: exercise, reps: reps, grams: grams, doneAt: at);

    test("rests the block's rest between sets, its rest between within a "
        'round, and leads into the next block with its rest', () {
      var session = StrengthSession(plan: plan, startedAt: start);
      expect(session.next, (block: 0, exercise: 0, set: 0));

      session = session.withDone(did(squat, 5, start, 60000), start);
      expect(session.restUntil, start.add(const Duration(minutes: 3)));
      expect(session.next, (block: 0, exercise: 0, set: 1));

      final later = start.add(const Duration(minutes: 4));
      session = session
          .withDone(did(squat, 5, later, 80000), later)
          .withDone(did(squat, 4, later, 100000), later);
      // The last squat leads into the superset with the squats' rest.
      expect(session.restUntil, later.add(const Duration(minutes: 3)));

      session = session.withDone(did(pullUp, 8, later), later);
      expect(session.next, (block: 1, exercise: 1, set: 0));
      expect(session.restUntil, later.add(const Duration(seconds: 15)));

      session = session.withDone(did(dip, 10, later), later);
      expect(session.restUntil, later.add(const Duration(seconds: 90)));
      expect(session.doneBefore((block: 0, exercise: 0, set: 2))?.grams, 80000);
    });

    test('a set skipped is left out without a rest; the last set leaves no '
        'rest and nothing next', () {
      var session = StrengthSession(plan: plan, startedAt: start);
      for (var i = 0; i < 7; i++) {
        session = session.withSkipped();
      }
      expect(session.restUntil, isNull);
      expect(session.next, (block: 1, exercise: 0, set: 2));
      session = session.withDone(did(pullUp, 6, start), start);
      expect(session.next, isNull);
      expect(session.restUntil, isNull);
    });

    test('a swap holds for the rest of the session, and the workout keeps '
        'what was done', () {
      final pikePushUp = catalogued('pikePushUp')!;
      var session = StrengthSession(
        plan: plan,
        placeName: 'Home',
        startedAt: start,
      ).withSwap(1, 1, pikePushUp);
      expect(session.exerciseAt((block: 1, exercise: 1, set: 1)), pikePushUp);
      expect(session.exerciseAt((block: 1, exercise: 0, set: 1)), pullUp);

      session = session
          .withDone(did(squat, 5, start, 60000), start)
          .withDone(did(squat, 5, start, 80000), start);
      final end = start.add(const Duration(minutes: 40));
      final workout = session.toWorkout(end);
      expect(workout.activity, Activity.strength);
      expect(workout.name, 'Day A');
      expect(workout.movingTime, const Duration(minutes: 40));
      expect(workout.strength?.placeName, 'Home');
      expect(workout.strength?.sets.map((set) => set.grams), [60000, 80000]);
      expect(workout.strength?.volumeGrams, 5 * 60000 + 5 * 80000);
      expect(workout.strength?.byExercise.single.$1, squat);
    });
  });

  test('a pushup needs nothing, a dip needs dip bars', () {
    expect(pushUp.missingAt(const PlaceContent(name: 'Park')), isEmpty);
    expect(dip.missingAt(const PlaceContent(name: 'Park')), [
      ExerciseNeed.dipBars,
    ]);
  });
}
