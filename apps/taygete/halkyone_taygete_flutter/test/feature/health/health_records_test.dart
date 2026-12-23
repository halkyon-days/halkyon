import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_records.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorded_workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// What a workout becomes in Health Connect (ADR 0030, D31, D51): its
/// session with its pauses and route, its heart rate, speed, watts and
/// cadences as samples, its distance and elevation gained as totals, each record's
/// client ID made from the workout's.
void main() {
  final start = DateTime.utc(2026, 10, 28, 7, 30);
  DateTime at(int seconds) => start.add(Duration(seconds: seconds));

  /// A fix [metres] north of where the equator crosses Greenwich.
  Fix north(int seconds, num metres, {int? altitudeCm}) => Fix(
    time: at(seconds),
    latE7: (metres * 89.932).round(),
    lonE7: 0,
    accuracyCm: 500,
    altitudeCm: altitudeCm,
  );

  List<HealthRecord> recordsOf(Recording recording, {int version = 1}) {
    final (content, series) = recordedWorkout(recording);
    return healthRecordsOf(
      'w1',
      content.withText(name: 'Morning run', notes: 'Easy'),
      series,
      version: version,
    );
  }

  T only<T extends HealthRecord>(List<HealthRecord> records) =>
      records.whereType<T>().single;

  test('a run is a session with its pauses and route, and its distance', () {
    final records = recordsOf(
      Recording(
        activity: Activity.running,
        startedAt: start,
        fixes: [for (var s = 0; s <= 120; s += 10) north(s, s * 3)],
        pauses: [
          PauseMark(time: at(40), auto: true),
          PauseMark(time: at(50), paused: false, auto: true),
          // Paused as it ended: the pause runs to the end.
          PauseMark(time: at(110)),
        ],
        endedAt: at(120),
      ),
      version: 4,
    );

    final session = only<HealthSession>(records);
    expect(session.clientId, 'w1');
    expect(session.version, 4);
    expect(session.activity, Activity.running);
    expect(session.title, 'Morning run');
    expect(session.notes, 'Easy');
    expect((session.start, session.end), (at(0), at(120)));
    expect(session.pauses, [(at(40), at(50)), (at(110), at(120))]);
    expect(session.route.map((fix) => fix.time), contains(at(0)));
    final distance = records.whereType<HealthTotal>().singleWhere(
      (total) => total.kind == HealthRecordKind.distance,
    );
    expect(distance.clientId, 'w1/distance');
    // The saved distance, as the page shows it: the paused stretches left
    // out.
    expect(distance.metres, 240);
    expect(records.every((record) => record.version == 4), isTrue);
  });

  test('its speed is a sample at each fix after the first of a piece', () {
    final records = recordsOf(
      Recording(
        activity: Activity.running,
        startedAt: start,
        fixes: [for (var s = 0; s <= 60; s += 10) north(s, s * 3)],
        endedAt: at(60),
      ),
    );

    final speed = only<HealthSamples>(records);
    expect(speed.kind, HealthRecordKind.speed);
    expect(speed.clientId, 'w1/speed/0');
    expect(speed.samples.first.$1, at(10));
    expect(
      speed.samples.map((sample) => sample.$2),
      everyElement(closeTo(3, 0.05)),
    );
  });

  test('the heart rate goes in records of ten minutes at most', () {
    final records = recordsOf(
      Recording(
        activity: Activity.running,
        startedAt: start,
        heartRates: [
          for (var s = 0; s < 1500; s += 60) HeartRate(time: at(s), bpm: 140),
        ],
        endedAt: at(1500),
      ),
    );

    final hearts = [
      for (final record in records.whereType<HealthSamples>())
        if (record.kind == HealthRecordKind.heartRate) record,
    ];
    expect(hearts.map((record) => record.clientId), [
      'w1/heartRate/0',
      'w1/heartRate/1',
      'w1/heartRate/2',
    ]);
    expect(hearts.first.samples, hasLength(10));
    expect((hearts.last.start, hearts.last.end), (at(1200), at(1440)));
  });

  test('a climb is its elevation gained', () {
    final records = recordsOf(
      Recording(
        activity: Activity.hiking,
        startedAt: start,
        fixes: [
          for (var s = 0; s <= 600; s += 10)
            north(s, s, altitudeCm: s < 300 ? 10000 : 15000),
        ],
        endedAt: at(600),
      ),
    );

    final elevation = records.whereType<HealthTotal>().singleWhere(
      (total) => total.kind == HealthRecordKind.elevation,
    );
    expect(elevation.clientId, 'w1/elevation');
    expect(elevation.metres, 50);
  });

  test('a row has no route, its power as samples', () {
    final records = recordsOf(
      Recording(
        activity: Activity.indoorRowing,
        startedAt: start,
        rowing: [
          for (var s = 0; s <= 60; s += 2)
            RowingSample(
              time: at(s),
              strokeRate: 24,
              strokes: s ~/ 2,
              metres: s * 4,
              watts: s == 0 ? null : 150,
            ),
        ],
        endedAt: at(60),
      ),
    );

    expect(only<HealthSession>(records).route, isEmpty);
    final power = only<HealthSamples>(records);
    expect(power.kind, HealthRecordKind.power);
    expect(power.samples, hasLength(30));
    expect(power.samples.first, (at(2), 150));
  });

  test('a workout without samples is its session alone', () {
    final records = recordsOf(
      Recording(
        activity: Activity.indoorRowing,
        startedAt: start,
        endedAt: at(60),
      ),
    );

    expect(records, [isA<HealthSession>()]);
  });

  test('client IDs are by kind, so a deletion finds them all', () {
    final records = recordsOf(
      Recording(
        activity: Activity.running,
        startedAt: start,
        fixes: [for (var s = 0; s <= 60; s += 10) north(s, s * 3)],
        heartRates: [HeartRate(time: at(5), bpm: 120)],
        endedAt: at(60),
      ),
    );

    expect(clientIdsOf(records), {
      HealthRecordKind.session: ['w1'],
      HealthRecordKind.heartRate: ['w1/heartRate/0'],
      HealthRecordKind.speed: ['w1/speed/0'],
      HealthRecordKind.distance: ['w1/distance'],
    });
  });

  test("a ride's power meter, crank and wheel: watts, pedalling, and the "
      "wheel's speed where GPS stood still (D51)", () {
    final trainer = Recording(
      activity: Activity.cycling,
      startedAt: start,
      fixes: [for (var s = 0; s <= 60; s += 10) north(s, 0)],
      wheel: [for (var s = 0; s <= 60; s++) Reading(time: at(s), value: s * 4)],
      wheelMm: 2100,
      pedalling: [
        for (var s = 0; s <= 60; s++) Reading(time: at(s), value: 90),
      ],
      power: [for (var s = 0; s <= 60; s++) Reading(time: at(s), value: 210)],
      endedAt: at(60),
    );
    final records = recordsOf(trainer);

    final power = records.whereType<HealthSamples>().singleWhere(
      (r) => r.kind == HealthRecordKind.power,
    );
    expect(power.samples.first.$2, 210);
    expect(power.clientId, 'w1/power/0');
    final pedalling = records.whereType<HealthSamples>().singleWhere(
      (r) => r.kind == HealthRecordKind.pedalling,
    );
    expect(pedalling.samples, hasLength(61));
    expect(pedalling.samples.first.$2, 90);
    final speed = records.whereType<HealthSamples>().singleWhere(
      (r) => r.kind == HealthRecordKind.speed,
    );
    // Four turns of 2.1 m a second.
    expect(speed.samples, hasLength(12));
    for (final (_, metresPerSecond) in speed.samples) {
      expect(metresPerSecond, closeTo(8.4, 0.01));
    }
  });

  test("a run's steps go as its cadence (D51)", () {
    final runner = Recording(
      activity: Activity.running,
      startedAt: start,
      fixes: [for (var s = 0; s <= 60; s += 10) north(s, s * 3)],
      steps: [
        for (var i = 0; i < 170; i++)
          at(0).add(Duration(milliseconds: i * 353)),
      ],
      endedAt: at(60),
    );
    final cadence = recordsOf(runner)
        .whereType<HealthSamples>()
        .singleWhere((r) => r.kind == HealthRecordKind.stepsCadence);

    expect(cadence.samples, isNotEmpty);
    for (final (_, spm) in cadence.samples) {
      expect(spm, closeTo(170, 6));
    }
    expect(cadence.clientId, 'w1/stepsCadence/0');
  });
}
