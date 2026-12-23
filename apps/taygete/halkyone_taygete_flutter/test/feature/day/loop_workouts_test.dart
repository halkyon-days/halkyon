import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/loop_lines.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/loop_workouts.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/loop_session.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_workout_gateway.dart';

/// The Loop's training sessions as workouts (ADR 0030, D39).
void main() {
  late TaygeteKeys keys;
  late WorkoutRepository workouts;
  final start = DateTime.utc(2026, 10, 27, 16, 30);

  LoopSession session({
    String id = '/U/0/20261027/E/173000#0',
    int? sport = 16,
    DateTime? at,
    Duration duration = const Duration(minutes: 45),
  }) => LoopSession(
    id: id,
    date: DateTime.utc(2026, 10, 27),
    start: at ?? start,
    duration: duration,
    sport: sport,
    calories: 380,
    metres: 6012.4,
    interval: const Duration(seconds: 1),
    heart: const [null, 120, 135],
  );

  setUp(() {
    keys = TaygeteKeys(
      MemoryContentKeyGateway(),
      FakeContentCipher(),
      () async => FakeAccountCrypto().keysNumbered(1),
    );
    workouts = WorkoutRepository.sealed(MemoryWorkoutGateway(), keys);
  });

  tearDown(() async {
    await workouts.dispose();
    keys.dispose();
  });

  test('a session line keeps its ID, start, length, sport and heart rate, a '
      'sample of 0 as none', () {
    final lines = LoopLines()
      ..add({
        'kind': 'session',
        'date': '2026-10-27',
        'id': '/U/0/20261027/E/173000#0',
        'start': '2026-10-27T17:30+01:00',
        'seconds': 2700.0,
        'sport': 16,
        'calories': 380,
        'metres': 6012.4,
        'interval': 1.0,
        'heart': [0, 120, 135],
      });

    expect(lines.sessions.values.single, session());
    expect(lines.isEmpty, isFalse);
    expect(lines.dates, isEmpty);
  });

  test("Polar's running and cycling are Taygete's; every other sport is "
      'Other', () {
    expect(activityOfSport(1), Activity.running);
    expect(activityOfSport(2), Activity.cycling);
    expect(activityOfSport(16), Activity.other);
    expect(activityOfSport(null), Activity.other);
  });

  test(
    'a session becomes a workout from the Loop, with its heart rate',
    () async {
      final taken = await takeLoopSessions(workouts, [session()], taken: {});

      final [stored] = await workouts.all();
      expect(taken, {'/U/0/20261027/E/173000#0'});
      expect(stored.content?.activity, Activity.other);
      expect(stored.content?.startedAt, start);
      expect(stored.content?.endedAt, start.add(const Duration(minutes: 45)));
      expect(stored.content?.distanceMetres, 6012);
      expect(stored.content?.origin?.app, loopApp);
      final [heart] = await workouts.series(stored.id);
      expect(heart.kind, SeriesKind.heartRate);
      expect(heart.columns['bpm'], [120, 135]);
    },
  );

  test('a session taken before, or kept as a workout already, is not '
      'brought again', () async {
    await takeLoopSessions(workouts, [session()], taken: {});

    final again = await takeLoopSessions(
      workouts,
      [
        session(),
        session(id: '/other#0', at: start.add(const Duration(hours: 3))),
      ],
      taken: {'/other#0'},
    );

    // Remembered from now on, as already kept.
    expect(again, {'/U/0/20261027/E/173000#0'});
    expect(await workouts.all(), hasLength(1));
  });

  test('a session Taygete recorded too gives the recorded workout its heart '
      'rate where it has none, whatever the sports, and is no workout of its '
      'own', () async {
    final run = WorkoutContent(
      activity: Activity.running,
      startedAt: start.add(const Duration(minutes: 5)),
      endedAt: start.add(const Duration(minutes: 40)),
    );
    final id = await workouts.save(run, const []);

    final taken = await takeLoopSessions(workouts, [session()], taken: {});

    expect(taken, hasLength(1));
    expect(await workouts.all(), hasLength(1));
    expect((await workouts.series(id)).single.kind, SeriesKind.heartRate);
  });

  test('a recorded workout with a heart rate of its own keeps it', () async {
    final run = WorkoutContent(
      activity: Activity.running,
      startedAt: start,
      endedAt: start.add(const Duration(minutes: 45)),
    );
    final own = chunksOf(
      SeriesKind.heartRate,
      start: start,
      times: const [0],
      columns: {
        'bpm': [150],
      },
    );
    final id = await workouts.save(run, own);

    await takeLoopSessions(workouts, [session()], taken: {});

    expect(await workouts.series(id), own);
  });

  test('a session barely overlapping a recorded workout is a workout of its '
      'own', () async {
    await workouts.save(
      WorkoutContent(
        activity: Activity.running,
        startedAt: start.add(const Duration(minutes: 40)),
        endedAt: start.add(const Duration(minutes: 90)),
      ),
      const [],
    );

    await takeLoopSessions(workouts, [session()], taken: {});

    expect(await workouts.all(), hasLength(2));
  });
}
