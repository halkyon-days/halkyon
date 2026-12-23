import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/bloc/workouts_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/stored_workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_workout_gateway.dart';

/// The person's workouts as home lists them (ADR 0030, D24): newest first,
/// the locked ones last, a deletion leaving the list at once and undone for
/// a moment.
void main() {
  final start = DateTime.utc(2026, 10, 28, 7, 30);
  late MemoryWorkoutGateway rows;
  late TaygeteKeys keys;
  late WorkoutRepository workouts;
  late DelayedDeletions deletions;
  late WorkoutsCubit cubit;

  WorkoutContent on(int day, Activity activity) => WorkoutContent(
    activity: activity,
    startedAt: start.add(Duration(days: day)),
    endedAt: start.add(Duration(days: day, hours: 1)),
  );

  setUp(() {
    rows = MemoryWorkoutGateway();
    keys = TaygeteKeys(
      MemoryContentKeyGateway(),
      FakeContentCipher(),
      () async => FakeAccountCrypto().keysNumbered(1),
    );
    workouts = WorkoutRepository.sealed(rows, keys);
    deletions = DelayedDeletions(
      workouts.delete,
      undoWindow: const Duration(milliseconds: 50),
    );
    cubit = WorkoutsCubit(workouts, deletions);
  });

  tearDown(() async {
    await cubit.close();
    await deletions.dispose();
    await workouts.dispose();
    keys.dispose();
  });

  test("newest first, those this device can't open last", () async {
    final older = await workouts.save(on(0, Activity.running), const []);
    final newer = await workouts.save(on(2, Activity.cycling), const []);
    rows.workoutRows['locked'] = (
      keyId: 'train1.1.elsewhere',
      nonce: null,
      payload: rows.workoutRows[older]!.payload,
    );

    await cubit.open();

    expect(cubit.state.loaded, isTrue);
    expect(cubit.state.visible.map((w) => w.id), [newer, older, 'locked']);
  });

  test('a workout saved, here or on another device, comes in', () async {
    await cubit.open();
    expect(cubit.state.visible, isEmpty);

    final id = await workouts.save(on(0, Activity.hiking), const []);
    await pumpEventQueue();

    expect(cubit.state.visible, [StoredWorkout(id, on(0, Activity.hiking))]);
  });

  test('a deletion leaves the list at once, and is undone within its '
      'moment', () async {
    final id = await workouts.save(on(0, Activity.running), const []);
    await cubit.open();

    cubit.delete(id);
    await pumpEventQueue();
    expect(cubit.state.visible, isEmpty);

    cubit.undo(id);
    await pumpEventQueue();
    expect(cubit.state.visible.map((w) => w.id), [id]);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(await workouts.all(), hasLength(1));
  });

  test('once its moment is over, the workout is deleted', () async {
    final id = await workouts.save(on(0, Activity.running), const []);
    await cubit.open();

    cubit.delete(id);
    await Future<void>.delayed(const Duration(milliseconds: 150));
    await pumpEventQueue();

    expect(await workouts.all(), isEmpty);
    expect(cubit.state.visible, isEmpty);
  });
}
