import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_client/halkyone_taygete_client.dart'
    as protocol;
import 'package:halkyone_taygete_flutter/src/core/privacy/sync_content_key_gateway.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/sync_workout_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/stored_workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

// The workouts on the device's own database, as the sync engine keeps them,
// with libsodium as its build hook compiles it.

final _person = protocol.UuidValue.withValidation(
  '01a16000-0000-7000-8000-000000000001',
);

void main() {
  final crypto = SodiumAccountCrypto();
  late UnlockedAccountKeys alice;
  late Directory folder;
  late OfflineSyncDatabaseSession db;
  late SyncService sync;
  late TaygeteKeys keys;
  late WorkoutRepository workouts;

  final start = DateTime.utc(2026, 10, 28, 7, 30);
  final ride = WorkoutContent(
    activity: Activity.cycling,
    startedAt: start,
    endedAt: start.add(const Duration(minutes: 30)),
  );
  final positions = chunksOf(
    SeriesKind.position,
    start: start,
    times: [for (var s = 0; s < 30 * 60; s++) s * 1000],
    columns: {
      'lat': [for (var s = 0; s < 30 * 60; s++) 525200000 + s * 40],
      'lon': [for (var s = 0; s < 30 * 60; s++) 134050000 + s * 25],
    },
  );

  setUpAll(() async {
    alice = (await crypto.newAccount('alice password')).keys;
  });

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('workouts');
    db = await protocol.Client(
      'http://127.0.0.1:9/',
    ).createSyncSession('${folder.path}/db.sqlite', persistentUserId: _person);
    sync = SyncService(
      ({required onMerge}) async {},
      debounce: const Duration(days: 1),
    );
    keys = TaygeteKeys(
      SyncContentKeyGateway(db, sync),
      SodiumContentCipher(),
      () async => alice,
    );
    await keys.refresh();
    workouts = WorkoutRepository.sealed(SyncWorkoutGateway(db, sync), keys);
  });

  tearDown(() async {
    await workouts.dispose();
    keys.dispose();
    await sync.dispose();
    await db.close();
    await folder.delete(recursive: true);
  });

  test('a workout and its series are kept, and read back opened', () async {
    final id = await workouts.save(ride, positions);

    expect(await workouts.all(), [StoredWorkout(id, ride)]);
    expect(await workouts.series(id), positions);
    expect(positions, hasLength(3));
  });

  test("its key is kept too, so the person's other devices open it", () async {
    final id = await workouts.save(ride, positions);

    final laptop = TaygeteKeys(
      SyncContentKeyGateway(db, sync),
      SodiumContentCipher(),
      () async => alice,
    );
    addTearDown(laptop.dispose);
    await laptop.refresh();
    final elsewhere = WorkoutRepository.sealed(
      SyncWorkoutGateway(db, sync),
      laptop,
    );
    addTearDown(elsewhere.dispose);

    expect(await elsewhere.all(), [StoredWorkout(id, ride)]);
  });

  test('an edit changes the workout alone', () async {
    final id = await workouts.save(ride, positions);
    final named = WorkoutContent(
      activity: ride.activity,
      startedAt: ride.startedAt,
      endedAt: ride.endedAt,
      name: 'To the lake',
    );

    await workouts.update(id, named);

    expect(await workouts.all(), [StoredWorkout(id, named)]);
    expect(await workouts.series(id), positions);
  });

  test('deleting a workout deletes it with its series, every payload '
      'blanked first', () async {
    final id = await workouts.save(ride, positions);
    final kept = await workouts.save(ride, positions.take(1).toList());

    await workouts.delete(id);

    expect(await workouts.all(), [StoredWorkout(kept, ride)]);
    expect(await workouts.series(id), isEmpty);
    // The database keeps deleted rows as the sync engine's tombstones, as
    // the instance does: past the engine, they hold nothing but blanks.
    for (final (table, live) in [('workout', 1), ('workout_series', 1)]) {
      final rows = await db.db.unsafeQuery(
        'SELECT length("payload"), "keyId", "nonce" FROM "$table"',
      );
      final blank = [
        for (final row in rows)
          if (row[0] == 0) row,
      ];
      expect(rows.length - blank.length, live, reason: table);
      expect(blank, hasLength(table == 'workout' ? 1 : 3), reason: table);
      expect(blank.every((row) => row[1] == null && row[2] == null), isTrue);
    }
  });

  test('a series added later is kept with its workout (D31)', () async {
    final id = await workouts.save(ride, positions.take(1).toList());

    await workouts.addSeries(id, positions.skip(1).toList());

    expect(await workouts.series(id), positions);
  });
}
