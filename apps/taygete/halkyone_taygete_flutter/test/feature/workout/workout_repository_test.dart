import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/stored_workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_workout_gateway.dart';

/// The person's workouts, sealed on the way to the instance and opened on
/// the way back (ADR 0030, D7 and D14), with libsodium as its build hook
/// compiles it.
void main() {
  final crypto = SodiumAccountCrypto();
  late UnlockedAccountKeys alice;
  late MemoryContentKeyGateway keyRows;
  late MemoryWorkoutGateway rows;
  final opened = <TaygeteKeys>[];

  final start = DateTime.utc(2026, 10, 28, 7, 30);
  final run = WorkoutContent(
    activity: Activity.running,
    startedAt: start,
    endedAt: start.add(const Duration(minutes: 25)),
    name: 'Along the river',
    distanceMetres: 5100,
  );
  final heartRate = chunksOf(
    SeriesKind.heartRate,
    start: start,
    times: [for (var s = 0; s < 25 * 60; s += 10) s * 1000],
    columns: {
      'bpm': [for (var s = 0; s < 25 * 60; s += 10) 110 + s % 50],
    },
  );

  /// A device of the account whose keys are [account] (none: signed in
  /// without them), on the shared rows.
  Future<WorkoutRepository> device(UnlockedAccountKeys? account) async {
    final keys = TaygeteKeys(
      keyRows,
      SodiumContentCipher(),
      () async => account,
    );
    opened.add(keys);
    await keys.refresh();
    return WorkoutRepository.sealed(rows, keys);
  }

  setUpAll(() async {
    alice = (await crypto.newAccount('alice password')).keys;
  });

  setUp(() {
    keyRows = MemoryContentKeyGateway();
    rows = MemoryWorkoutGateway();
  });

  tearDown(() {
    for (final keys in opened) {
      keys.dispose();
    }
    opened.clear();
  });

  test('a workout saved on one device reads on another of the account, its '
      'series in time order', () async {
    final phone = await device(alice);
    final id = await phone.save(run, heartRate.reversed.toList());

    final laptop = await device(alice);

    expect(await laptop.all(), [StoredWorkout(id, run)]);
    expect(await laptop.series(id), heartRate);
  });

  test('nothing the instance gets is readable: every row is sealed, no '
      'name, no JSON', () async {
    final phone = await device(alice);
    await phone.save(run, heartRate);

    expect(rows.written, hasLength(1 + heartRate.length));
    for (final envelope in rows.written) {
      expect(envelope.keyId, startsWith('train1.'));
      expect(envelope.nonce, isNotNull);
      final bytes = Uint8List.sublistView(envelope.payload);
      expect(
        utf8.decode(bytes, allowMalformed: true),
        isNot(contains('river')),
      );
      expect(bytes.take(2), isNot([0x1f, 0x8b]));
    }
  });

  test('an edit replaces the workout and keeps its series', () async {
    final phone = await device(alice);
    final id = await phone.save(run, heartRate);
    final renamed = WorkoutContent(
      activity: run.activity,
      startedAt: run.startedAt,
      endedAt: run.endedAt,
      name: 'Morning run',
      distanceMetres: run.distanceMetres,
    );

    await phone.update(id, renamed);

    expect(await phone.all(), [StoredWorkout(id, renamed)]);
    expect(await phone.series(id), heartRate);
  });

  test("a device without the account's keys sees workouts locked and saves "
      'none', () async {
    final phone = await device(alice);
    final id = await phone.save(run, heartRate);
    final writes = rows.written.length;

    final elsewhere = await device(null);

    expect(await elsewhere.all(), [StoredWorkout(id, null)]);
    expect(await elsewhere.series(id), isEmpty);
    await expectLater(
      elsewhere.save(run, heartRate),
      throwsA(isA<KeysMissing>()),
    );
    expect(rows.written, hasLength(writes));
  });

  test(
    "a series the instance moves to another workout doesn't open there",
    () async {
      final phone = await device(alice);
      final first = await phone.save(run, heartRate.take(1).toList());
      final second = await phone.save(run, heartRate.skip(1).take(1).toList());
      final moved = rows.seriesRows.firstWhere((row) => row.workoutId == first);
      rows.seriesRows
        ..remove(moved)
        ..add((id: moved.id, workoutId: second, envelope: moved.envelope));

      expect(await phone.series(first), isEmpty);
      expect(await phone.series(second), [heartRate[1]]);
    },
  );

  test('a workout the instance made up, readable, or one it changed, is '
      "locked, never the person's", () async {
    final phone = await device(alice);
    final id = await phone.save(run, heartRate);
    final sealed = rows.workoutRows[id]!;
    final changed = Uint8List.fromList(Uint8List.sublistView(sealed.payload));
    changed[changed.length - 1] ^= 1;
    rows.workoutRows[id] = (
      keyId: sealed.keyId,
      nonce: sealed.nonce,
      payload: ByteData.sublistView(changed),
    );
    rows.workoutRows['made-up'] = (
      keyId: null,
      nonce: null,
      payload: ByteData.sublistView(
        Uint8List.fromList(
          utf8.encode(
            '{"schemaVersion":1,"activity":"running","startedAt":0,'
            '"endedAt":0}',
          ),
        ),
      ),
    );

    expect(await phone.all(), [
      StoredWorkout(id, null),
      const StoredWorkout('made-up', null),
    ]);
  });

  test('deleting a workout deletes its series', () async {
    final phone = await device(alice);
    final id = await phone.save(run, heartRate);
    final kept = await phone.save(run, heartRate.take(1).toList());

    await phone.delete(id);

    expect(await phone.all(), [StoredWorkout(kept, run)]);
    expect(rows.seriesRows.map((row) => row.workoutId), [kept]);
  });

  test('changes from other devices are announced', () async {
    final phone = await device(alice);
    final announced = expectLater(phone.changes, emits(null));

    rows.bringRemoteChanges();

    await announced;
  });
}
