import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorded_workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_analysis.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// A recording saved as a workout (ADR 0030, D14, D16, D18, D20): its
/// distance from the fixes precise enough, its moving time without its
/// pauses, and every sample in its series.
void main() {
  final start = DateTime.utc(2026, 10, 28, 7, 30);
  DateTime at(int seconds) => start.add(Duration(seconds: seconds));

  /// A fix [metres] north of the equator's crossing with Greenwich, 1e-7
  /// degrees of latitude being 1.112 cm there.
  Fix north(int seconds, int metres, {int accuracyCm = 500}) => Fix(
    time: at(seconds),
    latE7: (metres * 89.932).round(),
    lonE7: 0,
    accuracyCm: accuracyCm,
  );

  Recording run({
    List<Fix> fixes = const [],
    List<PauseMark> pauses = const [],
    List<HeartRate> heartRates = const [],
    DateTime? endedAt,
    Activity activity = Activity.running,
  }) => Recording(
    activity: activity,
    startedAt: start,
    fixes: fixes,
    heartRates: heartRates,
    pauses: pauses,
    endedAt: endedAt,
  );

  test('its distance is the track through its fixes', () {
    final (content, _) = recordedWorkout(
      run(
        fixes: [north(0, 0), north(30, 100), north(60, 200)],
        endedAt: at(60),
      ),
    );

    expect(content.activity, Activity.running);
    expect(content.startedAt, start);
    expect(content.endedAt, at(60));
    expect(content.distanceMetres, 200);
    expect(content.movingTime, const Duration(seconds: 60));
  });

  test('a fix less accurate than 20 m counts for no distance, though it is '
      'kept', () {
    final imprecise = Fix(
      time: at(30),
      latE7: (100 * 89.932).round(),
      lonE7: 5000,
      accuracyCm: 2001,
    );
    final (content, series) = recordedWorkout(
      run(
        fixes: [north(0, 0), imprecise, north(60, 200, accuracyCm: 2000)],
        endedAt: at(60),
      ),
    );

    expect(content.distanceMetres, 200);
    final positions = series.singleWhere((c) => c.kind == SeriesKind.position);
    expect(positions.columns['acc'], [500, 2001, 2000]);
  });

  test('no distance bridges a pause, and its time is not moving time', () {
    final (content, _) = recordedWorkout(
      run(
        fixes: [
          north(0, 0),
          north(10, 100),
          // Carried on a tram while paused.
          north(30, 900),
          north(40, 1200),
          north(60, 1500),
          north(70, 1600),
        ],
        pauses: [
          PauseMark(time: at(15), auto: true),
          PauseMark(time: at(55), paused: false, auto: true),
        ],
        endedAt: at(70),
      ),
    );

    expect(content.distanceMetres, 200);
    expect(content.movingTime, const Duration(seconds: 30));
  });

  test('a recording cut off ends at its last sample, a pause still open '
      'running to its end', () {
    final (content, _) = recordedWorkout(
      run(
        fixes: [north(0, 0), north(20, 100)],
        pauses: [PauseMark(time: at(30))],
        heartRates: [HeartRate(time: at(50), bpm: 101)],
      ),
    );

    expect(content.endedAt, at(50));
    expect(content.movingTime, const Duration(seconds: 30));
    expect(content.distanceMetres, 100);
  });

  test('a workout without fixes has no distance', () {
    final (content, series) = recordedWorkout(
      run(activity: Activity.indoorRowing, endedAt: at(600)),
    );

    expect(content.distanceMetres, isNull);
    expect(content.movingTime, const Duration(minutes: 10));
    expect(series, isEmpty);
  });

  group("the wheel's distance (D49)", () {
    /// A ride of [seconds] with GPS [gpsMetres] a second, no fix between
    /// the seconds [lostFrom] and [lostTo], and the wheel turning twice a
    /// second, taken for 2.1 m round.
    Recording ride({
      required int seconds,
      required num gpsMetres,
      int? lostFrom,
      int? lostTo,
    }) => Recording(
      activity: Activity.cycling,
      startedAt: start,
      fixes: [
        for (var s = 0; s <= seconds; s += 10)
          if (lostFrom == null || s <= lostFrom || s >= lostTo!)
            north(s, (s * gpsMetres).round()),
      ],
      wheel: [
        for (var s = 0; s <= seconds; s++) Reading(time: at(s), value: s * 2),
      ],
      wheelMm: 2100,
      endedAt: at(seconds),
    );

    test('on a turbo trainer, GPS standing still, the wheel gives it', () {
      final trainer = ride(seconds: 600, gpsMetres: 0);
      expect(rodeByWheel(trainer), isTrue);
      expect(distanceOf(trainer), 2520);
      final (content, series) = recordedWorkout(trainer);
      expect(content.distanceMetres, 2520);
      expect(analyse(content, series).splits, isNotEmpty);
    });

    test(
      'where GPS follows the wheel, GPS gives it, and measures the wheel',
      () {
        final road = ride(seconds: 600, gpsMetres: 4.2);
        expect(rodeByWheel(road), isFalse);
        expect(distanceOf(road), closeTo(2520, 5));
        expect(measuredWheelMm(road), closeTo(2100, 5));
      },
    );

    test(
      'a ride under 2 km, or one whose wheel makes no wheel, measures none',
      () {
        expect(measuredWheelMm(ride(seconds: 200, gpsMetres: 4.2)), isNull);
        expect(measuredWheelMm(ride(seconds: 600, gpsMetres: 8)), isNull);
        expect(measuredWheelMm(ride(seconds: 1200, gpsMetres: 1.6)), isNull);
      },
    );

    test('a smaller wheel than the one taken is measured all the same: '
        "GPS's track is held to time, not to the wheel taken", () {
      // 3 m a second by GPS, two turns: a 20" wheel's 1.5 m.
      final small = ride(seconds: 900, gpsMetres: 3);
      expect(measuredWheelMm(small), closeTo(1500, 5));
      // A child's 16" wheel, 1.25 m.
      expect(
        measuredWheelMm(ride(seconds: 900, gpsMetres: 2.5)),
        closeTo(1250, 5),
      );
    });

    test('one whose GPS was lost for a while (a tunnel) measures none: the '
        'straight line across would read as another wheel', () {
      final tunnel = ride(
        seconds: 1500,
        gpsMetres: 4.2,
        lostFrom: 600,
        lostTo: 720,
      );
      expect(measuredWheelMm(tunnel), isNull);
      // A fix lost now and then, as on any ride, still measures.
      final patchy = ride(
        seconds: 1500,
        gpsMetres: 4.2,
        lostFrom: 600,
        lostTo: 620,
      );
      expect(measuredWheelMm(patchy), closeTo(2100, 5));
    });
  });

  test("the bike's readings are series of their own, read back as they "
      'were (D49)', () {
    final wheel = [
      Reading(time: at(1), value: 2),
      Reading(time: at(2), value: 4),
    ];
    final pedalling = [Reading(time: at(1), value: 90)];
    final power = [Reading(time: at(2), value: 250)];
    final (content, series) = recordedWorkout(
      Recording(
        activity: Activity.cycling,
        startedAt: start,
        fixes: [north(0, 0), north(10, 30)],
        wheel: wheel,
        pedalling: pedalling,
        power: power,
        endedAt: at(10),
      ),
    );

    expect(
      series.singleWhere((c) => c.kind == SeriesKind.power).columns['watts'],
      [250],
    );
    final read = recordingOf(content, series);
    expect(read.wheel, wheel);
    expect(read.pedalling, pedalling);
    expect(read.power, power);
  });

  test("the barometer's pressure is a series of its own, read back as it "
      'was (D49)', () {
    final pressures = [
      Pressure(time: at(5), decipascals: 1001234),
      Pressure(time: at(10), decipascals: 1001200),
    ];
    final (content, series) = recordedWorkout(
      Recording(
        activity: Activity.running,
        startedAt: start,
        fixes: [north(0, 0), north(10, 30)],
        pressures: pressures,
        endedAt: at(10),
      ),
    );

    final chunk = series.singleWhere((c) => c.kind == SeriesKind.pressure);
    expect(chunk.columns['dpa'], [1001234, 1001200]);
    expect(recordingOf(content, series).pressures, pressures);
  });

  test('every sample goes into its series, in chunks of ten minutes', () {
    final (_, series) = recordedWorkout(
      run(
        fixes: [
          for (var s = 0; s < 15 * 60; s += 60)
            Fix(
              time: at(s),
              latE7: s,
              lonE7: -s,
              accuracyCm: 400,
              altitudeCm: (s ~/ 60).isEven ? 3000 : null,
            ),
        ],
        heartRates: [
          HeartRate(time: at(5), bpm: 100),
          HeartRate(time: at(65), bpm: 120),
        ],
        pauses: [
          PauseMark(time: at(100), auto: true),
          PauseMark(time: at(130), paused: false),
        ],
        endedAt: at(15 * 60),
      ),
    );

    final positions = series.where((c) => c.kind == SeriesKind.position);
    expect(positions.map((c) => c.start), [start, at(600)]);
    expect(positions.first.times, [for (var s = 0; s < 600; s += 60) s * 1000]);
    expect(positions.first.columns['lat']!.take(2), [0, 60]);
    expect(positions.first.columns['lon']!.take(2), [0, -60]);
    expect(positions.first.columns['alt']!.take(2), [3000, null]);
    expect(
      series.singleWhere((c) => c.kind == SeriesKind.heartRate),
      SeriesChunk(
        kind: SeriesKind.heartRate,
        start: at(5),
        times: const [0, 60000],
        columns: const {
          'bpm': [100, 120],
        },
      ),
    );
    expect(
      series.singleWhere((c) => c.kind == SeriesKind.pauses),
      SeriesChunk(
        kind: SeriesKind.pauses,
        start: at(100),
        times: const [0, 30000],
        columns: const {
          'paused': [1, 0],
          'auto': [1, 0],
        },
      ),
    );
  });

  test('its steps are its cadence, steps a minute every 10 s while it '
      'moves, its pauses left out (D48)', () {
    final (_, series) = recordedWorkout(
      Recording(
        activity: Activity.running,
        startedAt: start,
        // 170 a minute for 40 s, paused from 40 s to 60 s, then 150.
        steps: [
          for (var ms = 0; ms < 40000; ms += 353)
            start.add(Duration(milliseconds: ms)),
          for (var ms = 60000; ms < 80000; ms += 400)
            start.add(Duration(milliseconds: ms)),
        ],
        pauses: [
          PauseMark(time: at(40)),
          PauseMark(time: at(60), paused: false),
        ],
        endedAt: at(80),
      ),
    );

    final cadence = series.singleWhere((c) => c.kind == SeriesKind.cadence);
    expect(cadence.start, at(10));
    expect(cadence.absoluteTimes, [
      at(10),
      at(20),
      at(30),
      at(40),
      at(70),
      at(80),
    ]);
    expect(cadence.columns['spm'], [174, 168, 168, 174, 150, 150]);
  });

  test('a recording without steps has no cadence', () {
    final (_, series) = recordedWorkout(run(endedAt: at(60)));
    expect(series.where((c) => c.kind == SeriesKind.cadence), isEmpty);
  });

  group('a row (D28)', () {
    RowingSample stroke(int seconds, int metres, {int strokes = 0}) =>
        RowingSample(
          time: at(seconds),
          strokeRate: 24,
          strokes: strokes,
          metres: metres,
          watts: 120,
        );

    test(
      "its distance is the rower's, what it rowed while paused left out",
      () {
        final (content, series) = recordedWorkout(
          Recording(
            activity: Activity.indoorRowing,
            startedAt: start,
            rowing: [
              stroke(0, 0),
              stroke(60, 250),
              // Paused by hand, and rowing on: 50 m that count for nothing.
              stroke(80, 280),
              stroke(120, 300),
              stroke(180, 550),
            ],
            pauses: [
              PauseMark(time: at(61)),
              PauseMark(time: at(121), paused: false),
            ],
            endedAt: at(180),
          ),
        );

        expect(content.distanceMetres, 500);
        expect(content.movingTime, const Duration(seconds: 120));
        final rowing = series.singleWhere((c) => c.kind == SeriesKind.rowing);
        expect(rowing.columns['metres'], [0, 250, 280, 300, 550]);
        // In half strokes, as the rower counts them.
        expect(rowing.columns['rate2'], [48, 48, 48, 48, 48]);
      },
    );
  });

  group('with a plan (D43)', () {
    const work = PlanStep(
      kind: StepKind.work,
      end: EndAfterTime(Duration(seconds: 60)),
    );
    const easy = PlanStep(kind: StepKind.recovery, end: EndWithLap());
    const plan = PlanContent(
      name: 'Twice',
      blocks: [
        PlanBlock(steps: [work, easy], repeat: 2),
      ],
    );

    test('each step run is a lap, its moving time without its pauses and '
        'its distance its own; a step not reached is none', () {
      final (content, _) = recordedWorkout(
        Recording(
          activity: Activity.running,
          startedAt: start,
          fixes: [
            north(0, 0),
            north(19, 100),
            north(31, 110),
            north(70, 300),
            north(100, 400),
          ],
          pauses: [
            PauseMark(time: at(20)),
            PauseMark(time: at(30), paused: false),
          ],
          plan: plan,
          planMaxHeartRate: 185,
          planSteps: [
            StepMark(time: at(0), index: 0),
            StepMark(time: at(70), index: 1),
          ],
          endedAt: at(100),
        ),
      );

      expect(
        content.plan,
        WorkoutPlan(
          name: 'Twice',
          maxHeartRate: 185,
          laps: [
            WorkoutLap(
              step: work,
              rounds: 2,
              startedAt: at(0),
              endedAt: at(70),
              movingTime: const Duration(seconds: 60),
              metres: 290,
            ),
            WorkoutLap(
              step: easy,
              rounds: 2,
              startedAt: at(70),
              endedAt: at(100),
              movingTime: const Duration(seconds: 30),
              metres: 100,
            ),
          ],
        ),
      );
    });

    test('a plan done ends its last lap there; without a distance a lap has '
        'none; without a plan there is none', () {
      final (content, _) = recordedWorkout(
        Recording(
          activity: Activity.indoorRowing,
          startedAt: start,
          plan: plan,
          planSteps: [
            StepMark(time: at(0), index: 0),
            StepMark(time: at(60)),
          ],
          endedAt: at(90),
        ),
      );

      expect(content.plan?.laps.single.endedAt, at(60));
      expect(content.plan?.laps.single.metres, isNull);
      expect(recordedWorkout(run(endedAt: at(5))).$1.plan, isNull);
    });
  });
}
