import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/loop_lines.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';

/// The lines `LoopDays.kt` makes of a read (ADR 0030, D37), as the app
/// takes them: the same names and units as `LoopDaysTest.kt` checks.
void main() {
  final yesterday = DateTime.utc(2026, 10, 27);
  final today = DateTime.utc(2026, 10, 28);

  const read = {
    'kind': 'read',
    'on': '2026-10-28',
    'from': '2026-10-27',
    'to': '2026-10-28',
  };
  const summary = {
    'kind': 'summary',
    'date': '2026-10-27',
    'steps': 9876,
    'metres': 7012.5,
    'activityCalories': 420,
    'trainingCalories': 120,
    'bmrCalories': 1500,
    'goal': 100.0,
    'achieved': 87.5,
    'times': {
      'sleep': 27000,
      'intermittentVigorous': 300,
      'flying': 60,
      'light': null,
    },
  };
  const heart = {
    'kind': 'heart',
    'date': '2026-10-27',
    'runs': [
      {
        'at': 600,
        'trigger': 'timed',
        'bpm': [58, 57, 59],
      },
      {
        'at': 63005,
        'trigger': 'high_activity',
        'bpm': [141],
      },
      {
        'at': 70000,
        'trigger': 'sideways',
        'bpm': [80],
      },
    ],
  };
  const sleep = {
    'kind': 'sleep',
    'date': '2026-10-28',
    'start': '2026-10-27T23:15+01:00',
    'end': '2026-10-28T07:05+01:00',
    'goalMinutes': 480,
    'phases': [
      [0, 'wake'],
      [600, 'nonrem12'],
      [7200, 'nonrem3'],
      [9000, 'rem'],
    ],
    'cycles': [
      [600, 1.5],
    ],
    'rating': 'somewhat_well',
    'batteryRanOut': false,
    'skinCelsius': 33.4,
    'skinDeviation': -0.2,
  };
  const recharge = {
    'kind': 'recharge',
    'date': '2026-10-28',
    'ansStatus': 2.5,
    'recovery': 4,
    'rri': 1050,
    'rmssd': 48,
  };
  const skin = {
    'kind': 'skin',
    'date': '2026-10-28',
    'samples': [
      [0, 33.1],
      [60000, 33.3],
    ],
  };

  test('a summary keeps its figures and its time in each class', () {
    final lines = LoopLines()..add(summary);

    expect(
      lines.summaries[yesterday],
      DayContent(
        date: yesterday,
        steps: 9876,
        metres: 7012.5,
        activityCalories: 420,
        trainingCalories: 120,
        bmrCalories: 1500,
        goal: 100,
        achieved: 87.5,
        times: const {
          ActivityClass.sleep: Duration(hours: 7, minutes: 30),
          ActivityClass.intermittentVigorous: Duration(minutes: 5),
        },
      ),
    );
  });

  test('heart rate keeps each run, a trigger unknown as such', () {
    final lines = LoopLines()..add(heart);

    expect(lines.hearts[yesterday], const [
      HeartRun(
        at: Duration(minutes: 10),
        trigger: HeartTrigger.timed,
        bpm: [58, 57, 59],
      ),
      HeartRun(
        at: Duration(hours: 17, minutes: 30, seconds: 5),
        trigger: HeartTrigger.highActivity,
        bpm: [141],
      ),
      HeartRun(
        at: Duration(seconds: 70000),
        trigger: HeartTrigger.unknown,
        bpm: [80],
      ),
    ]);
  });

  test(
    "a night counts for the day it ended, Polar's stages as light and deep",
    () {
      final lines = LoopLines()..add(sleep);

      expect(
        lines.nights[today],
        NightContent(
          date: today,
          start: DateTime.utc(2026, 10, 27, 22, 15),
          end: DateTime.utc(2026, 10, 28, 6, 5),
          goalMinutes: 480,
          phases: const [
            (Duration.zero, SleepState.wake),
            (Duration(minutes: 10), SleepState.light),
            (Duration(hours: 2), SleepState.deep),
            (Duration(hours: 2, minutes: 30), SleepState.rem),
          ],
          cycles: const [(Duration(minutes: 10), 1.5)],
          rating: SleepRating.somewhatWell,
          batteryRanOut: false,
          skinCelsius: 33.4,
          skinDeviation: -0.2,
        ),
      );
    },
  );

  test('Nightly Recharge and skin temperature keep their figures', () {
    final lines = LoopLines()
      ..add(recharge)
      ..add(skin);

    expect(
      lines.recharges[today],
      const Recharge(ansStatus: 2.5, recovery: 4, rri: 1050, rmssd: 48),
    );
    expect(lines.skins[today], const [
      (Duration.zero, 33.1),
      (Duration(minutes: 1), 33.3),
    ]);
    expect(lines.dates, {today});
  });

  test(
    'a read tells until when every day was seen whole: the day before it',
    () {
      final lines = LoopLines()..add(read);

      expect(lines.isEmpty, isTrue);
      expect(lines.completeUntil, yesterday);
      expect(LoopLines().completeUntil, isNull);
    },
  );

  test('skin temperature comes in time order, a time given twice once '
      '(D65)', () {
    final lines = LoopLines()
      ..add(const {
        'kind': 'skin',
        'date': '2026-10-28',
        'samples': [
          [120000, 33.5],
          [0, 33.1],
          [60000, 33.3],
          [0, 40.0],
          [60000, 33.3],
        ],
      });

    expect(lines.skins[today], const [
      (Duration.zero, 33.1),
      (Duration(minutes: 1), 33.3),
      (Duration(minutes: 2), 33.5),
    ]);
  });

  test("heart rate the band couldn't read, 0 or beyond a heart's, counts "
      'as none read, in its place (D65)', () {
    final lines = LoopLines()
      ..add(const {
        'kind': 'heart',
        'date': '2026-10-27',
        'runs': [
          {
            'at': 600,
            'trigger': 'timed',
            'bpm': [60, 0, 62, 0, 300, -1],
          },
        ],
      });

    final run = lines.hearts[yesterday]!.single;
    expect(run.bpm, [60, 0, 62, 0, 0, 0]);
    expect(run.mean, 61);
  });

  test('a later line of a kind and date replaces an earlier one', () {
    final lines = LoopLines()
      ..add(summary)
      ..add({...summary, 'steps': 10000});

    expect(lines.summaries[yesterday]?.steps, 10000);
  });

  test("lines without a date, of a kind unknown or that aren't JSON are "
      'skipped', () {
    final lines = LoopLines()
      ..add({...summary, 'date': null})
      ..add({'kind': 'weather', 'date': '2026-10-27'})
      ..add('summary')
      ..addText(
        '{"kind":"summary","date":"2026-10-27","steps":5}\n'
        '\n'
        '{"kind":"heart","date":"2026-10-27","runs":[{"at":6',
      );

    expect(lines.dates, {yesterday});
    expect(lines.summaries[yesterday]?.steps, 5);
    expect(lines.hearts, isEmpty);
  });
}
