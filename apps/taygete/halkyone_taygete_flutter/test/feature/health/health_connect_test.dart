import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_connect.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/weather/model/workout_weather.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

import '../../support/fake_health_platform.dart';
import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_workout_gateway.dart';

/// Taygete's workouts written to Health Connect (ADR 0030, D31): off until the
/// person turns it on, then every workout this phone holds, each written
/// again as it changes and deleted with it, what was written remembered in
/// the person's folder.
void main() {
  final start = DateTime.utc(2026, 10, 28, 7, 30);
  late Directory folder;
  late TaygeteKeys keys;
  late WorkoutRepository workouts;
  late FakeHealthPlatform platform;
  final opened = <HealthConnect>[];

  WorkoutContent run(int day, {String? name}) => WorkoutContent(
    activity: Activity.running,
    startedAt: start.add(Duration(days: day)),
    endedAt: start.add(Duration(days: day, minutes: 30)),
    name: name,
    distanceMetres: 5000,
  );

  final heartRate = chunksOf(
    SeriesKind.heartRate,
    start: start,
    times: [0, 1000],
    columns: {
      'bpm': [120, 121],
    },
  );

  HealthConnect open() {
    final health = HealthConnect(
      platform,
      HealthStore(File('${folder.path}/health_connect.json')),
      workouts,
    )..start();
    opened.add(health);
    return health;
  }

  /// Once the workouts' changes reached it and nothing is being written.
  Future<void> settled(HealthConnect health) async {
    await pumpEventQueue();
    await health.idle;
  }

  HealthSession? sessionOf(String id) => platform.written[id] as HealthSession?;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('health');
    keys = TaygeteKeys(
      MemoryContentKeyGateway(),
      FakeContentCipher(),
      () async => FakeAccountCrypto().keysNumbered(1),
    );
    workouts = WorkoutRepository.sealed(MemoryWorkoutGateway(), keys);
    platform = FakeHealthPlatform();
  });

  tearDown(() async {
    for (final health in opened) {
      await health.dispose();
    }
    opened.clear();
    await workouts.dispose();
    keys.dispose();
    folder.deleteSync(recursive: true);
  });

  test('nothing is written until the person turns it on', () async {
    await workouts.save(run(0), heartRate);
    final health = open();
    await settled(health);

    expect(health.settings.writes, isFalse);
    expect(platform.written, isEmpty);
    expect(platform.asked, isEmpty);
  });

  test('turned on, it asks to write, then writes every workout, earlier '
      'ones too', () async {
    final first = await workouts.save(run(0, name: 'First'), heartRate);
    final second = await workouts.save(run(1), const []);
    final health = open();

    expect(await health.setWriting(on: true), isTrue);
    await settled(health);

    expect(platform.asked, [
      {HealthAccess.write},
    ]);
    expect(health.settings.writes, isTrue);
    expect(sessionOf(first)?.title, 'First');
    expect(sessionOf(second), isNotNull);
    expect(platform.written, contains('$first/heartRate/0'));
  });

  test("a workout the Loop recorded is Taygete's own and written; one "
      'brought in from Health Connect is not written back (D39)', () async {
    WorkoutContent from(String app) => WorkoutContent(
      activity: Activity.other,
      startedAt: start,
      endedAt: start.add(const Duration(minutes: 45)),
      origin: WorkoutOrigin(app: app, sessionId: 'session'),
    );
    final band = await workouts.save(from(loopApp), heartRate);
    final other = await workouts.save(from('org.example.app'), const []);
    final health = open();

    expect(await health.setWriting(on: true), isTrue);
    await settled(health);

    expect(sessionOf(band), isNotNull);
    expect(sessionOf(other), isNull);
  });

  test('refused, it stays off and writes nothing', () async {
    platform = FakeHealthPlatform(grants: {});
    await workouts.save(run(0), const []);
    final health = open();

    expect(await health.setWriting(on: true), isFalse);
    await settled(health);

    expect(health.settings.writes, isFalse);
    expect(platform.written, isEmpty);
  });

  test('a workout saved, edited or deleted is written so', () async {
    final health = open();
    await health.setWriting(on: true);
    await settled(health);

    final id = await workouts.save(run(0), heartRate);
    await settled(health);
    expect(sessionOf(id)?.version, 1);

    await workouts.update(id, run(0).withText(name: 'Renamed'));
    await settled(health);
    expect(sessionOf(id)?.title, 'Renamed');
    expect(sessionOf(id)?.version, 2);

    await workouts.delete(id);
    await settled(health);
    expect(platform.written, isEmpty);
  });

  test('a workout written as it is now is not written again', () async {
    await workouts.save(run(0), const []);
    final health = open();
    await health.setWriting(on: true);
    await settled(health);
    final writes = platform.writes;

    await workouts.save(run(1), const []);
    await settled(health);

    expect(platform.writes, writes + 1);
  });

  test('its weather kept (ADR 0036, D4), a workout is not written again, '
      'as Health Connect holds none', () async {
    final id = await workouts.save(run(0), const []);
    final health = open();
    await health.setWriting(on: true);
    await settled(health);
    final writes = platform.writes;

    await workouts.update(
      id,
      run(0).withWeather(
        WorkoutWeather([WeatherHour(time: start, temperature: 12)]),
      ),
    );
    await settled(health);

    expect(platform.writes, writes);
  });

  test('written by an earlier Taygete, which wrote less of it, a workout is '
      'written again as the app opens (D51)', () async {
    await workouts.save(run(0), const []);
    final before = open();
    await before.setWriting(on: true);
    await settled(before);
    await before.dispose();
    opened.remove(before);
    // What Taygete before D51 kept: another fingerprint for the same workout.
    final file = File('${folder.path}/health_connect.json');
    file.writeAsStringSync(
      file.readAsStringSync().replaceAllMapped(
        RegExp(r'"fingerprint":(\d+)'),
        (match) => '"fingerprint":${int.parse(match[1]!) ^ 1}',
      ),
    );
    final writes = platform.writes;

    final after = open();
    await settled(after);

    expect(platform.writes, writes + 1);
  });

  test('what was written is remembered when the app opens again', () async {
    await workouts.save(run(0), const []);
    final before = open();
    await before.setWriting(on: true);
    await settled(before);
    await before.dispose();
    opened.remove(before);
    final writes = platform.writes;

    final after = open();
    await settled(after);

    expect(after.settings.writes, isTrue);
    expect(platform.writes, writes);
  });

  test('taken back in Health Connect, writing turns itself off', () async {
    final health = open();
    await health.setWriting(on: true);
    await settled(health);
    platform.grantedNow.clear();

    await workouts.save(run(0), const []);
    await settled(health);

    expect(health.settings.writes, isFalse);
    expect(health.settings.writeRefused, isTrue);
  });

  test('turned off, nothing more is written, what was stays', () async {
    final id = await workouts.save(run(0), const []);
    final health = open();
    await health.setWriting(on: true);
    await settled(health);

    await health.setWriting(on: false);
    await workouts.save(run(1), const []);
    await settled(health);

    expect(platform.written.keys, [id, '$id/distance']);
  });
}
