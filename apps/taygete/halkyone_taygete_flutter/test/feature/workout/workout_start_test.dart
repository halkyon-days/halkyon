import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_start.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:latlong2/latlong.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_workout_gateway.dart';

/// Where the newest workout with a track started (ADR 0030, D63): where a
/// new route's map opens when the phone can't say where it is.
void main() {
  late TaygeteKeys keys;
  late WorkoutRepository workouts;

  setUp(() {
    keys = TaygeteKeys(
      MemoryContentKeyGateway(),
      FakeContentCipher(),
      () async => FakeAccountCrypto().keysNumbered(1),
    );
    workouts = WorkoutRepository.sealed(MemoryWorkoutGateway(), keys);
  });
  tearDown(() => keys.dispose());

  Future<void> save(DateTime start, {LatLng? at}) => workouts.save(
    WorkoutContent(
      activity: at == null ? Activity.indoorRowing : Activity.running,
      startedAt: start,
      endedAt: start.add(const Duration(minutes: 20)),
    ),
    [
      if (at != null)
        ...chunksOf(
          SeriesKind.position,
          start: start,
          times: const [0, 10000],
          columns: {
            'lat': [null, (at.latitude * 1e7).round()],
            'lon': [null, (at.longitude * 1e7).round()],
          },
        ),
    ],
  );

  test('the newest with a track, at its first fix; a newer row without one '
      'passed over', () async {
    await save(DateTime.utc(2026, 10, 2), at: const LatLng(47.55, 9.68));
    await save(DateTime.utc(2026, 10, 20), at: const LatLng(52.52, 13.4));
    await save(DateTime.utc(2026, 10, 30));

    final start = await lastWorkoutStart(workouts);

    expect(start!.latitude, closeTo(52.52, 1e-6));
    expect(start.longitude, closeTo(13.4, 1e-6));
  });

  test('none without a workout with a track', () async {
    await save(DateTime.utc(2026, 10, 30));
    expect(await lastWorkoutStart(workouts), isNull);
  });
}
