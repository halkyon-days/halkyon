import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/study_activity.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/study_goal.dart';

void main() {
  // A Wednesday, in the afternoon, local time.
  final now = DateTime(2026, 10, 7, 15);
  DateTime day(int d) => DateTime(2026, 10, d);
  DateTime at(int d, [int hour = 10]) => DateTime(2026, 10, d, hour);

  StudyActivity studied(List<int> days) =>
      StudyActivity.of(ratings: [for (final d in days) at(d)], written: []);

  test('counts ratings and cards written by the local day they fell on', () {
    final activity = StudyActivity.of(
      ratings: [at(5, 9), at(5, 23)],
      written: [at(6)],
    );

    expect(activity.on(day(5)), 2);
    expect(activity.on(day(6)), 1);
    expect(activity.studiedOn(day(4)), isFalse);
  });

  test('starts on the first day anything happened, imports included, which '
      "don't count as studying", () {
    final activity = StudyActivity.of(
      ratings: [at(6)],
      written: [at(5)],
      imported: [at(4, 23)],
    );

    expect(activity.start, day(4));
    expect(activity.studiedOn(day(4)), isFalse);
    expect(StudyActivity.none.start, isNull);
  });

  // Each instant's local day asked of the system's zone took Home a seventh
  // of its CPU time as the app started, for 26,000 cards and their reviews
  // (9 Dec 2026): within one working out, each quarter of an hour is asked
  // once, as every zone's offset, and so its midnights and its changes,
  // fall on quarters of an hour.
  group('The local days of many instants', () {
    test('ask the zone once a quarter of an hour', () {
      var asked = 0;
      final dayOf = localDays(
        dayOf: (instant) {
          asked++;
          return localDay(instant);
        },
      );
      final start = DateTime.utc(2026, 10, 7, 10);
      for (var s = 0; s < 15 * 60; s++) {
        dayOf(start.add(Duration(seconds: s)));
      }
      expect(asked, 1);
      dayOf(start.add(const Duration(minutes: 15)));
      expect(asked, 2);
    });

    test('fall on the days localDay gives, across midnights and the clocks '
        'changing', () {
      final dayOf = localDays();
      // Europe's changes, and those of zones moving by half an hour
      // (Lord Howe Island's) in early April and October
      for (final from in [
        DateTime.utc(2026, 3, 27),
        DateTime.utc(2026, 4, 3),
        DateTime.utc(2026, 10, 2),
        DateTime.utc(2026, 10, 23),
      ]) {
        for (var m = 0; m < 4 * 24 * 60; m += 7) {
          final instant = from.add(Duration(minutes: m));
          expect(dayOf(instant), localDay(instant), reason: '$instant');
        }
      }
    });
  });

  group('The streak', () {
    test('runs up to today once studied today', () {
      expect(studyStreak(studied([5, 6, 7]), {}, now), 3);
    });

    test('runs up to yesterday while today is still open', () {
      expect(studyStreak(studied([5, 6]), {}, now), 2);
    });

    test('is broken by a day without studying or resting', () {
      expect(studyStreak(studied([4, 6, 7]), {}, now), 2);
      expect(studyStreak(studied([4, 5]), {}, now), 0);
    });

    test('keeps going over a rest day, which counts', () {
      expect(studyStreak(studied([4, 6, 7]), {day(5)}, now), 4);
    });
  });

  test('a week runs Monday to Sunday, each day as it stands', () {
    final week = weekOf(day(7), studied([5, 7]), {day(6)}, now);

    expect(week.map((each) => each.day.day), [5, 6, 7, 8, 9, 10, 11]);
    expect(week.map((each) => each.state), [
      DayState.studied,
      DayState.rested,
      DayState.studied,
      DayState.upcoming,
      DayState.upcoming,
      DayState.upcoming,
      DayState.upcoming,
    ]);
    expect(
      weekOf(day(7), studied([5]), {}, now).take(3).map((each) => each.state),
      [DayState.studied, DayState.missed, DayState.today],
    );
  });

  test('days before the first activity have nothing to miss; a rest day '
      'still shows', () {
    expect(
      weekOf(day(7), studied([6]), {}, now).take(3).map((each) => each.state),
      [DayState.notStarted, DayState.studied, DayState.today],
    );
    expect(
      weekOf(day(7), studied([]), {day(5)}, now).take(3).map((e) => e.state),
      [DayState.rested, DayState.notStarted, DayState.today],
    );
  });

  test('heat starts at one card and darkens in coarse steps', () {
    expect([0, 1, 4, 5, 9, 10, 19, 20].map(heatLevel), [
      0,
      1,
      1,
      2,
      2,
      3,
      3,
      4,
    ]);
  });

  test('cards fall due on their day; overdue ones today', () {
    expect(dueByDay([at(1), at(7), at(9), at(9, 20)], day(7)), {
      day(7): 2,
      day(9): 2,
    });
  });

  test("a goal's progress counts the ratings of its day or week", () {
    final ratings = [at(4), at(5), at(6), at(7), at(7, 14)];

    expect(
      goalProgress(
        const StudyGoal(period: GoalPeriod.day, target: 20),
        ratings,
        now,
      ),
      2,
    );
    expect(
      goalProgress(
        const StudyGoal(period: GoalPeriod.week, target: 20),
        ratings,
        now,
      ),
      4,
    );
  });
}
