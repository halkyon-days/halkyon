import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorded_workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_analysis.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// What a workout's page shows of its series (ADR 0030, D24): the track in
/// pieces between its pauses, its splits, the elevation gained and its
/// charts, read from the series as they were saved.
void main() {
  final start = DateTime.utc(2026, 10, 28, 7, 30);
  DateTime at(int seconds) => start.add(Duration(seconds: seconds));

  /// A fix [metres] north of where the equator crosses Greenwich.
  Fix north(int seconds, num metres, {int? altitudeCm, int accuracyCm = 500}) =>
      Fix(
        time: at(seconds),
        latE7: (metres * 89.932).round(),
        lonE7: 0,
        accuracyCm: accuracyCm,
        altitudeCm: altitudeCm,
      );

  /// [recording] saved and read back, as the page reads it.
  WorkoutAnalysis analysed(Recording recording) {
    final (content, series) = recordedWorkout(recording);
    return analyse(content, series);
  }

  Recording run(
    List<Fix> fixes, {
    List<PauseMark> pauses = const [],
    List<HeartRate> heartRates = const [],
    Activity activity = Activity.running,
  }) => Recording(
    activity: activity,
    startedAt: start,
    fixes: fixes,
    pauses: pauses,
    heartRates: heartRates,
    endedAt: fixes.isEmpty ? at(600) : fixes.last.time,
  );

  test('the track is in pieces between its pauses, imprecise fixes left '
      'out', () {
    final analysis = analysed(
      run(
        [
          north(0, 0),
          north(10, 50),
          north(15, 300, accuracyCm: 4000),
          north(20, 100),
          north(40, 900),
          north(60, 150),
          north(70, 200),
        ],
        pauses: [
          PauseMark(time: at(30), auto: true),
          PauseMark(time: at(50), paused: false, auto: true),
        ],
      ),
    );

    expect(
      [
        for (final piece in analysis.track) [for (final fix in piece) fix.time],
      ],
      [
        [at(0), at(10), at(20)],
        [at(60), at(70)],
      ],
    );
  });

  test('running splits by the kilometre, the last one as long as it went', () {
    // 2.5 km at 5:00/km, a fix every 10 s.
    final analysis = analysed(
      run([for (var s = 0; s <= 750; s += 10) north(s, s * 10 / 3)]),
    );

    expect(analysis.splits.map((s) => s.metres), [1000, 1000, 500]);
    for (final split in analysis.splits.take(2)) {
      expect(split.movingTime.inSeconds, closeTo(300, 1));
    }
    expect(analysis.splits.last.movingTime.inSeconds, closeTo(150, 1));
  });

  test('a pause is left out of its split', () {
    final analysis = analysed(
      run(
        [
          for (var s = 0; s <= 150; s += 10) north(s, s * 10 / 3),
          // Two minutes standing, then on.
          for (var s = 270; s <= 420; s += 10) north(s, (s - 120) * 10 / 3),
        ],
        pauses: [
          PauseMark(time: at(151), auto: true),
          PauseMark(time: at(269), paused: false, auto: true),
        ],
      ),
    );

    expect(analysis.splits.first.metres, 1000);
    expect(analysis.splits.first.movingTime.inSeconds, closeTo(300, 2));
  });

  test('cycling splits by 5 km', () {
    final analysis = analysed(
      run(
        [for (var s = 0; s <= 1200; s += 10) north(s, s * 25 / 3)],
        activity: Activity.cycling,
      ),
    );

    expect(analysis.splits.map((s) => s.metres), [5000, 5000]);
    expect(analysis.splits.first.movingTime.inSeconds, closeTo(600, 1));
  });

  test('the elevation gained counts climbs above 3 m, not the noise', () {
    final metres = [100, 101, 99, 102, 100, 104, 108, 107, 112, 111, 109];
    final analysis = analysed(
      run([
        for (final (i, m) in metres.indexed)
          north(i * 10, i * 30, altitudeCm: m * 100),
      ]),
    );

    // From 100 m up to 112 m: the wobbles of 3 m or less, up or down, count
    // for nothing.
    expect(analysis.elevationGainMetres, 12);
  });

  group("a ride's sensors (D49)", () {
    test('normalised power: steady watts are their own, surges weigh more', () {
      expect(
        normalisedPowerOf([
          for (var s = 0; s < 120; s++) (200, Duration(seconds: s)),
        ]),
        200,
      );
      final surges = [
        for (var s = 0; s < 600; s++)
          ((s ~/ 60).isEven ? 100 : 300, Duration(seconds: s)),
      ];
      // Averaging 200 W, but the minutes at 300 W weigh more.
      expect(normalisedPowerOf(surges), greaterThan(220));
      expect(normalisedPowerOf(surges.take(50).toList()), isNull);
    });

    test("a ride's page has its power, normalised power and cadence; "
        'coasting left out of the cadence pedalled', () {
      final ride = Recording(
        activity: Activity.cycling,
        startedAt: start,
        fixes: [for (var s = 0; s <= 300; s += 10) north(s, s * 8)],
        power: [
          for (var s = 0; s <= 300; s++) Reading(time: at(s), value: 200),
        ],
        pedalling: [
          for (var s = 0; s <= 300; s++)
            Reading(time: at(s), value: s < 280 ? 90 : 0),
        ],
        endedAt: at(300),
      );

      final analysis = analysed(ride);
      expect(analysis.averageWatts, 200);
      expect(analysis.maxWatts, 200);
      expect(analysis.normalisedPower, 200);
      expect(analysis.averageCadence, 90);
      expect(analysis.pedalling, isNotEmpty);
      expect(analysis.watts, isNotEmpty);
    });
  });

  group("the barometer's elevation (D49)", () {
    /// The pressure, in tenths of a pascal, [metres] above the standard sea
    /// level.
    int pressureAt(num metres) =>
        (1013250 * pow(1 - metres / 44330, 5.255)).round();

    test("it gives the climb, its level the GPS altitudes' median", () {
      // GPS wobbles by 6 m around 100 m; the air says a steady 20 m climb.
      final noisy = [100, 106, 94, 106, 94, 106, 94, 106, 94, 106, 100];
      final recording = Recording(
        activity: Activity.running,
        startedAt: start,
        fixes: [
          for (final (i, m) in noisy.indexed)
            north(i * 10, i * 30, altitudeCm: m * 100),
        ],
        pressures: [
          for (var i = 0; i <= 10; i++)
            Pressure(time: at(i * 10), decipascals: pressureAt(500 + 2 * i)),
        ],
        endedAt: at(100),
      );

      final analysis = analysed(recording);
      // Each 2 m counts: the barometer's noise is a fraction of a metre.
      expect(analysis.elevationGainMetres, 20);
      // 500 m by the standard air, moved by the median of GPS's altitudes
      // less the barometer's (410 m).
      expect(analysis.elevation.first.value, closeTo(90, 0.1));
      expect(analysis.elevation.last.value, closeTo(110, 0.1));

      final gps = analysed(
        Recording(
          activity: Activity.running,
          startedAt: start,
          fixes: recording.fixes,
          endedAt: at(100),
        ),
      );
      expect(gps.elevationGainMetres, greaterThan(20));
    });

    test('without GPS altitudes, it stands by the standard air', () {
      final analysis = analysed(
        Recording(
          activity: Activity.running,
          startedAt: start,
          fixes: [for (var i = 0; i <= 4; i++) north(i * 10, i * 30)],
          pressures: [
            Pressure(time: at(0), decipascals: pressureAt(300)),
            Pressure(time: at(40), decipascals: pressureAt(320)),
          ],
          endedAt: at(40),
        ),
      );
      expect(analysis.elevationGainMetres, 20);
      // Between two readings, the pressure is taken as it went.
      expect(analysis.elevation[2].value, closeTo(310, 0.5));
    });
  });

  test('without altitudes it has no elevation gained, nor its chart', () {
    final analysis = analysed(run([north(0, 0), north(60, 200)]));

    expect(analysis.elevationGainMetres, isNull);
    expect(analysis.elevation, isEmpty);
  });

  test('the charts run over the distance: pace on foot, speed on a bike', () {
    final foot = analysed(
      run([for (var s = 0; s <= 600; s += 10) north(s, s * 10 / 3)]),
    );
    final bike = analysed(
      run(
        [for (var s = 0; s <= 600; s += 10) north(s, s * 25 / 3)],
        activity: Activity.cycling,
      ),
    );

    expect(foot.chart, isNotEmpty);
    expect(foot.chart.length, lessThanOrEqualTo(101));
    expect(foot.chart.last.x, closeTo(2000, 10));
    for (final point in foot.chart) {
      // Seconds a kilometre takes.
      expect(point.value, closeTo(300, 5));
    }
    for (final point in bike.chart) {
      // km/h.
      expect(point.value, closeTo(30, 1));
    }
  });

  test('a workout without fixes has no track, no splits and no charts', () {
    final analysis = analysed(run(const [], activity: Activity.indoorRowing));

    expect(analysis.track, isEmpty);
    expect(analysis.splits, isEmpty);
    expect(analysis.chart, isEmpty);
    expect(analysis.elevationGainMetres, isNull);
  });

  group('heart rate (D27)', () {
    HeartRate bpm(int seconds, int bpm) =>
        HeartRate(time: at(seconds), bpm: bpm);

    test('its average and highest are of the moving time, pauses left out', () {
      final analysis = analysed(
        run(
          [for (var s = 0; s <= 600; s += 10) north(s, s * 10 / 3)],
          pauses: [
            PauseMark(time: at(151), auto: true),
            PauseMark(time: at(269), paused: false, auto: true),
          ],
          heartRates: [
            for (var s = 0; s <= 600; s += 10)
              bpm(s, switch (s) {
                > 151 && < 269 => 190,
                < 300 => 140,
                _ => 160,
              }),
          ],
        ),
      );

      // 19 samples at 140 and 31 at 160; the pause's 190s count for
      // nothing.
      expect(analysis.averageBpm, 152);
      expect(analysis.maxBpm, 160);
    });

    test('its chart runs over the distance with GPS', () {
      final analysis = analysed(
        run(
          [for (var s = 0; s <= 600; s += 10) north(s, s * 10 / 3)],
          heartRates: [for (var s = 0; s <= 600; s += 2) bpm(s, 150)],
        ),
      );

      expect(analysis.heartRateByDistance, isTrue);
      expect(analysis.heartRate, isNotEmpty);
      expect(analysis.heartRate.last.x, closeTo(2000, 30));
      for (final point in analysis.heartRate) {
        expect(point.value, 150);
      }
    });

    test('its chart runs over the moving time without GPS', () {
      final analysis = analysed(
        run(
          const [],
          activity: Activity.indoorRowing,
          heartRates: [for (var s = 0; s <= 600; s += 1) bpm(s, 120)],
        ),
      );

      expect(analysis.heartRateByDistance, isFalse);
      expect(analysis.heartRate.length, lessThanOrEqualTo(101));
      expect(analysis.heartRate.last.x, closeTo(600, 10));
      expect(analysis.averageBpm, 120);
    });

    test('each split has its own average', () {
      final analysis = analysed(
        run(
          [for (var s = 0; s <= 600; s += 10) north(s, s * 10 / 3)],
          heartRates: [
            for (var s = 0; s <= 600; s += 5) bpm(s, s < 300 ? 140 : 160),
          ],
        ),
      );

      expect(
        analysis.splits.map((s) => s.averageBpm),
        [closeTo(140, 1), closeTo(160, 1)],
      );
    });

    test('without a strap there is none', () {
      final analysis = analysed(run([north(0, 0), north(60, 200)]));

      expect(analysis.averageBpm, isNull);
      expect(analysis.maxBpm, isNull);
      expect(analysis.heartRate, isEmpty);
      expect(analysis.splits.single.averageBpm, isNull);
    });
  });

  group('a row (D28)', () {
    // 1250 m at 2:00 a 500 m, a frame every 2 s, 24 strokes a minute,
    // 150 W, then 200 W from 600 m on.
    final rowing = Recording(
      activity: Activity.indoorRowing,
      startedAt: start,
      rowing: [
        for (var s = 0; s <= 300; s += 2)
          RowingSample(
            time: at(s),
            strokeRate: 24,
            strokes: s * 24 ~/ 60,
            metres: (s * 500 / 120).round(),
            watts: s * 500 / 120 < 600 ? 150 : 200,
          ),
      ],
      endedAt: at(300),
    );

    test('it splits by 500 m, each with its split, stroke rate and watts', () {
      final analysis = analysed(rowing);

      expect(analysis.track, isEmpty);
      expect(analysis.splits.map((s) => s.metres), [500, 500, 250]);
      expect(analysis.splits.first.movingTime.inSeconds, closeTo(120, 1));
      expect(analysis.splits.first.strokeRate, closeTo(24, 0.1));
      expect(analysis.splits.first.watts, 150);
      expect(analysis.splits[1].watts, closeTo(190, 5));
      expect(analysis.splits.last.watts, 200);
    });

    test('its totals: the average stroke rate and watts, the highest watts '
        'and the strokes', () {
      final analysis = analysed(rowing);

      expect(analysis.averageStrokeRate, closeTo(24, 0.1));
      expect(analysis.averageWatts, closeTo(176, 2));
      expect(analysis.maxWatts, 200);
      expect(analysis.strokes, 120);
    });

    test('its charts run over the distance: the split, the stroke rate and '
        'the watts', () {
      final analysis = analysed(rowing);

      expect(analysis.chart, isNotEmpty);
      for (final point in analysis.chart) {
        // Seconds 500 m take.
        expect(point.value, closeTo(120, 3));
      }
      expect(analysis.chart.last.x, closeTo(1250, 15));
      expect(analysis.strokeRate.first.value, closeTo(24, 0.1));
      expect(analysis.watts.last.value, 200);
    });
  });

  group('a plan (D43)', () {
    // 3 m/s (5:33 a km) for 600 s, the heart at 150, then 170 from 300 s.
    final fixes = [for (var s = 0; s <= 600; s += 10) north(s, s * 3)];
    final rates = [
      for (var s = 0; s <= 600; s += 10)
        HeartRate(time: at(s), bpm: s < 300 ? 150 : 170),
    ];
    Recording intervals(List<PlanStep> steps, {int? maxHeartRate}) => Recording(
      activity: Activity.running,
      startedAt: start,
      fixes: fixes,
      heartRates: rates,
      plan: PlanContent(
        name: 'Two',
        blocks: [PlanBlock(steps: steps)],
      ),
      planMaxHeartRate: maxHeartRate,
      planSteps: [
        StepMark(time: at(0), index: 0),
        StepMark(time: at(300), index: 1),
      ],
      endedAt: at(600),
    );

    test('each step has its own heart rate, and says whether it held its '
        'target', () {
      final analysis = analysed(
        intervals([
          const PlanStep(
            kind: StepKind.recovery,
            end: EndAfterTime(Duration(minutes: 5)),
            target: Target(TargetKind.pace, 320, 340),
          ),
          const PlanStep(
            kind: StepKind.work,
            end: EndAfterTime(Duration(minutes: 5)),
            target: Target(TargetKind.pace, 270, 300),
          ),
        ]),
      );

      expect(analysis.laps.map((l) => l.averageBpm), [150, 170]);
      expect(analysis.laps.map((l) => l.held), [true, false]);
      expect(analysis.laps.first.lap.metres, 900);
    });

    test(
      'a zone is held on the heart rates it spans for the highest rate it '
      'ran with; without that rate, or without a target, it says nothing',
      () {
        final zones = [
          PlanStep(
            kind: StepKind.work,
            end: const EndAfterTime(Duration(minutes: 5)),
            target: Target.zone(3),
          ),
          const PlanStep(
            kind: StepKind.work,
            end: EndAfterTime(Duration(minutes: 5)),
          ),
        ];

        // Zone 3 of 200 bpm: 140 to 160.
        expect(
          analysed(intervals(zones, maxHeartRate: 200)).laps.map((l) => l.held),
          [true, null],
        );
        expect(analysed(intervals(zones)).laps.first.held, isNull);
      },
    );

    test('its work steps are where the charts shade, over the distance', () {
      final analysis = analysed(
        intervals(const [
          PlanStep(kind: StepKind.warmUp, end: EndWithLap()),
          PlanStep(kind: StepKind.work, end: EndWithLap()),
        ]),
      );

      final band = analysis.workBands.single;
      expect(band.from, closeTo(900, 1));
      expect(band.to, closeTo(1800, 1));
    });
  });
}
