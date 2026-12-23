import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/week_summary.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// The week Home sums up above the workouts (ADR 0030, D60): from the day
/// the person's weeks start on, in their own time, each workout counted on
/// the day it started.
void main() {
  // Saturday, 31 October 2026, in the afternoon, local time.
  final now = DateTime(2026, 10, 31, 15);

  WorkoutContent workout(
    DateTime start, {
    Duration length = const Duration(hours: 1),
    Duration? moving,
    int? metres,
  }) => WorkoutContent(
    activity: Activity.running,
    startedAt: start.toUtc(),
    endedAt: start.add(length).toUtc(),
    movingTime: moving,
    distanceMetres: metres,
  );

  test('a week starting on Monday sums the workouts from Monday on', () {
    final week = weekSummary(
      [
        workout(
          DateTime(2026, 10, 26, 7),
          moving: const Duration(minutes: 40),
          metres: 8000,
        ),
        workout(
          DateTime(2026, 10, 31, 9),
          moving: const Duration(minutes: 20),
          metres: 4500,
        ),
        // Sunday before: last week.
        workout(DateTime(2026, 10, 25, 23, 30), metres: 10000),
      ],
      now: now,
      firstDay: DateTime.monday,
    );

    expect(week.start, DateTime(2026, 10, 26));
    expect(week.count, 2);
    expect(week.time, const Duration(hours: 1));
    expect(week.metres, 12500);
    expect(week.days.map((d) => d.weekday), [1, 2, 3, 4, 5, 6, 7]);
    expect(week.days.map((d) => d.time.inMinutes), [40, 0, 0, 0, 0, 20, 0]);
    expect(week.today, 5);
  });

  test('a week starting on Sunday takes in the Sunday before', () {
    final week = weekSummary(
      [
        workout(DateTime(2026, 10, 25, 23, 30)),
      ],
      now: now,
      firstDay: DateTime.sunday,
    );

    expect(week.start, DateTime(2026, 10, 25));
    expect(week.days.first.weekday, DateTime.sunday);
    expect(week.days.first.time, const Duration(hours: 1));
    expect(week.today, 6);
  });

  test('without its moving time a workout counts from start to end; '
      'without a distance, none', () {
    final week = weekSummary(
      [
        workout(
          DateTime(2026, 10, 27, 18),
          length: const Duration(minutes: 45),
        ),
      ],
      now: now,
      firstDay: DateTime.monday,
    );

    expect(week.time, const Duration(minutes: 45));
    expect(week.metres, 0);
    expect(week.count, 1);
  });

  test('a week without workouts is all naught', () {
    final week = weekSummary(const [], now: now, firstDay: DateTime.monday);

    expect(week.count, 0);
    expect(week.time, Duration.zero);
    expect(week.days, hasLength(7));
    expect(week.longestDay, Duration.zero);
  });

  test('the longest day scales the strip', () {
    final week = weekSummary(
      [
        workout(DateTime(2026, 10, 26, 7), moving: const Duration(minutes: 30)),
        workout(
          DateTime(2026, 10, 26, 18),
          moving: const Duration(minutes: 30),
        ),
        workout(DateTime(2026, 10, 28, 7), moving: const Duration(minutes: 20)),
      ],
      now: now,
      firstDay: DateTime.monday,
    );

    expect(week.longestDay, const Duration(hours: 1));
  });

  group('the weeks Profile shows (D60)', () {
    test('twelve, oldest first, the last this one', () {
      final weeks = weeksBack(
        [
          workout(DateTime(2026, 10, 27, 7), moving: const Duration(hours: 1)),
          workout(DateTime(2026, 8, 12, 7), moving: const Duration(hours: 2)),
          // Thirteen weeks back: out.
          workout(DateTime(2026, 7, 29, 7)),
        ],
        now: now,
        firstDay: DateTime.monday,
      );

      expect(weeks, hasLength(12));
      expect(weeks.last.start, DateTime(2026, 10, 26));
      expect(weeks.first.start, DateTime(2026, 8, 10));
      expect(weeks.last.time, const Duration(hours: 1));
      expect(weeks.first.time, const Duration(hours: 2));
      expect(weeks.map((week) => week.count).reduce((a, b) => a + b), 2);
    });

    test('by the calendar across a change of the clocks', () {
      // Clocks went back on 25 October 2026 in Europe.
      final weeks = weeksBack(
        const [],
        now: now,
        firstDay: DateTime.monday,
      );
      for (final week in weeks) {
        expect(week.start.weekday, DateTime.monday);
        expect(week.start.hour, 0);
      }
    });
  });

  group('the year Profile shows (D60)', () {
    test('per activity, the most trained first, this calendar year alone', () {
      final year = yearSummary([
        workout(
          DateTime(2026, 3, 1, 7),
          moving: const Duration(hours: 1),
          metres: 10000,
        ),
        workout(
          DateTime(2026, 10, 30, 7),
          moving: const Duration(hours: 1),
          metres: 12000,
        ),
        WorkoutContent(
          activity: Activity.cycling,
          startedAt: DateTime(2026, 6, 1, 9).toUtc(),
          endedAt: DateTime(2026, 6, 1, 12).toUtc(),
          distanceMetres: 80000,
        ),
        // Last year's.
        workout(DateTime(2025, 12, 31, 20), metres: 5000),
      ], now: now);

      expect(year.year, 2026);
      expect(year.activities, [
        (
          activity: Activity.cycling,
          count: 1,
          time: const Duration(hours: 3),
          metres: 80000,
        ),
        (
          activity: Activity.running,
          count: 2,
          time: const Duration(hours: 2),
          metres: 22000,
        ),
      ]);
    });

    test('a year without workouts lists none', () {
      expect(yearSummary(const [], now: now).activities, isEmpty);
    });
  });
}
