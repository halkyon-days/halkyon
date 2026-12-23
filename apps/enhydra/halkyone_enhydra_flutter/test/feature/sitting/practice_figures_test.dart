import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/model/practice_figures.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/model/sitting.dart';

/// The figures of the person's practice, worked out on the device (ADR
/// 0038, D8): minutes, sittings, days, the streak and the week.
void main() {
  /// A sitting begun at [hour] on [day] of November 2026 on a wall clock
  /// [offset] hours from UTC, of [minutes].
  Sitting sat(int day, {int hour = 8, int offset = 1, int minutes = 10}) =>
      Sitting(
        startedAt: DateTime.utc(2026, 11, day, hour - offset),
        offsetMinutes: offset * 60,
        plannedSeconds: minutes * 60,
        satSeconds: minutes * 60,
      );

  // Tuesday, 3 Nov 2026.
  final today = DateTime.utc(2026, 11, 3);

  test('nothing sat: no minutes, no streak, an empty week', () {
    final figures = practiceFigures(
      const [],
      today: today,
      firstWeekday: DateTime.monday,
    );
    expect(figures.minutes, 0);
    expect(figures.sittings, 0);
    expect(figures.days, 0);
    expect(figures.streak, 0);
    expect(figures.week, List.filled(7, false));
  });

  test('minutes add up the seconds sat, days count each day once', () {
    final figures = practiceFigures(
      [
        sat(3, minutes: 5),
        sat(3, hour: 20, minutes: 5),
        Sitting(
          startedAt: DateTime.utc(2026, 11, 2, 7),
          offsetMinutes: 60,
          plannedSeconds: 600,
          satSeconds: 90,
        ),
      ],
      today: today,
      firstWeekday: DateTime.monday,
    );
    expect(figures.minutes, 11);
    expect(figures.sittings, 3);
    expect(figures.days, 2);
  });

  test('the streak runs back from today, up to the first day missed', () {
    expect(
      practiceFigures(
        // 3, 2 and 1 Nov, then 30 Oct: 31 Oct was missed.
        [sat(3), sat(2), sat(1), sat(-1)],
        today: today,
        firstWeekday: DateTime.monday,
      ).streak,
      3,
    );
  });

  test('while today has none, the streak up to yesterday still stands; '
      'a day missed before that ends it', () {
    expect(
      practiceFigures(
        [sat(2), sat(1)],
        today: today,
        firstWeekday: DateTime.monday,
      ).streak,
      2,
    );
    expect(
      practiceFigures(
        [sat(1)],
        today: today,
        firstWeekday: DateTime.monday,
      ).streak,
      0,
    );
  });

  test('a sitting counts on the day of the wall clock it was sat by, not '
      "UTC's", () {
    // 00:30 on 3 Nov in Berlin is 23:30 on 2 Nov in UTC.
    final late = Sitting(
      startedAt: DateTime.utc(2026, 11, 2, 23, 30),
      offsetMinutes: 60,
      plannedSeconds: 600,
      satSeconds: 600,
    );
    expect(late.day, DateTime.utc(2026, 11, 3));
    expect(
      practiceFigures(
        [late],
        today: today,
        firstWeekday: DateTime.monday,
      ).week,
      [false, true, false, false, false, false, false],
    );
  });

  test('the week starts on the weekday the language starts it on', () {
    final figures = practiceFigures(
      [sat(1), sat(3)],
      today: today,
      firstWeekday: DateTime.sunday,
    );
    // Sunday 1 Nov to Saturday 7 Nov.
    expect(figures.week, [true, false, true, false, false, false, false]);
    expect(figures.weekStart, DateTime.utc(2026, 11));
  });
}
