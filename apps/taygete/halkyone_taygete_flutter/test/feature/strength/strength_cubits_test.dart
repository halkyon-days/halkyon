import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/bloc/strength_editor_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/bloc/strength_session_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_plan_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_session_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise_catalogue.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_session.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_sealed_rows.dart';
import '../../support/memory_workout_gateway.dart';
import 'strength_fixtures.dart';

void main() {
  late TaygeteKeys keys;

  setUp(() async {
    keys = TaygeteKeys(
      MemoryContentKeyGateway(),
      FakeContentCipher(),
      () async => FakeAccountCrypto().keysNumbered(1),
    );
    await keys.refresh();
  });

  tearDown(() => keys.dispose());

  group('the editor (ADR 0035, D2)', () {
    late StrengthPlanRepository plans;

    setUp(
      () => plans = StrengthPlanRepository.sealed(MemorySealedRows(), keys),
    );

    tearDown(() => plans.dispose());

    test('an exercise is a block of its own, a second added to it makes a '
        'superset, a third a circuit; sets are added like the last', () {
      final cubit =
          StrengthEditorCubit(plans, plan: const StrengthPlanContent(name: ''))
            ..addExercise(squat)
            ..addExercise(pullUp)
            ..addToBlock(1, dip)
            ..setSet(0, 0, 0, const StrengthSet(reps: 5, grams: 60000))
            ..addSet(0, 0)
            ..removeSet(0, 0, 1);
      final blocks = cubit.state.plan.blocks;
      expect(blocks.map((block) => block.kind), [
        BlockKind.single,
        BlockKind.superset,
      ]);
      expect(blocks[0].exercises.single.sets, const [
        StrengthSet(reps: 5, grams: 60000),
        StrengthSet(reps: 10),
        StrengthSet(reps: 10),
      ]);
      cubit.addToBlock(1, pushUp);
      expect(cubit.state.plan.blocks[1].kind, BlockKind.circuit);
      cubit
        ..removeExercise(1, 0)
        ..removeExercise(1, 0)
        ..removeExercise(1, 0);
      expect(cubit.state.plan.blocks, hasLength(1));
      cubit.moveBlock(0, up: true);
      expect(cubit.state.changed, isTrue);
    });

    test('a plan is kept only once named and holding a set; kept again, '
        'it changes', () async {
      final cubit = StrengthEditorCubit(
        plans,
        plan: const StrengthPlanContent(name: 'Day A'),
      );
      expect(cubit.state.savable, isFalse);
      cubit.addExercise(catalogued('plank')!);
      expect(
        cubit.state.plan.blocks.single.exercises.single.sets.first,
        const StrengthSet(seconds: 30),
      );
      await cubit.save();
      final id = cubit.state.id!;
      expect(cubit.state.saved, isTrue);

      cubit.rename('Day B');
      await cubit.save();
      expect(await plans.all(), [StoredStrengthPlan(id, cubit.state.plan)]);
    });
  });

  group('a session (ADR 0035, D3)', () {
    late WorkoutRepository workouts;
    late StrengthSessionStore store;
    final start = DateTime.utc(2026, 11, 2, 18);

    setUp(() {
      workouts = WorkoutRepository.sealed(MemoryWorkoutGateway(), keys);
      store = StrengthSessionStore();
    });

    tearDown(() => workouts.dispose());

    test('is kept after every set, rests a second at a time and counts '
        'the rest out, and is saved as a strength workout', () async {
      final quick = plan.copyWith(
        blocks: [plan.blocks.first.copyWith(rest: const Duration(seconds: 1))],
      );
      final cubit = StrengthSessionCubit(
        store,
        workouts,
        session: StrengthSession(plan: quick, startedAt: start),
        place: PlaceContent.home('Home'),
      );
      await cubit.open();
      expect(store.read(), cubit.state.session);

      await cubit.done(reps: 5, grams: 60000);
      expect(cubit.state.restLeft, isNotNull);
      expect(store.read()?.done, hasLength(1));

      await Future<void>.delayed(const Duration(milliseconds: 2100));
      expect(cubit.state.restLeft, isNull);
      expect(cubit.state.restsEnded, 1);

      final id = await cubit.finish();
      expect(cubit.state.phase, SessionPhase.saved);
      expect(store.read(), isNull);
      final workout = (await workouts.all()).single;
      expect(workout.id, id);
      expect(workout.content?.activity, Activity.strength);
      expect(workout.content?.strength?.sets.single.grams, 60000);
      await cubit.close();
    });

    test('one with nothing done is let go rather than saved', () async {
      final cubit = StrengthSessionCubit(
        store,
        workouts,
        session: StrengthSession(plan: plan, startedAt: start),
      );
      await cubit.open();
      expect(await cubit.finish(), isNull);
      expect(cubit.state.phase, SessionPhase.abandoned);
      expect(await workouts.all(), isEmpty);
      expect(store.read(), isNull);
      await cubit.close();
    });
  });
}
