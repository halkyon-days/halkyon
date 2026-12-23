import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/repeat.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';

/// A recurrence (ADR 0033, D7): the day a task done moves on to, counted
/// from its date or from the day it was done, and when it stops.
void main() {
  // Monday 2 Nov 2026.
  const monday = Day(2026, 11, 2);

  group('counted from its date', () {
    test('every n days, weeks, months and years', () {
      expect(
        const Repeat(RepeatUnit.day).next(monday, today: monday),
        const Day(2026, 11, 3),
      );
      expect(
        const Repeat(RepeatUnit.day, every: 3).next(monday, today: monday),
        const Day(2026, 11, 5),
      );
      expect(
        const Repeat(RepeatUnit.week, every: 2).next(monday, today: monday),
        const Day(2026, 11, 16),
      );
      expect(
        const Repeat(RepeatUnit.month).next(monday, today: monday),
        const Day(2026, 12, 2),
      );
      expect(
        const Repeat(RepeatUnit.year).next(monday, today: monday),
        const Day(2027, 11, 2),
      );
    });

    test('on given weekdays, every week or every other one', () {
      const weekdays = Repeat(
        RepeatUnit.week,
        weekdays: {DateTime.monday, DateTime.wednesday, DateTime.friday},
      );
      expect(weekdays.next(monday, today: monday), const Day(2026, 11, 4));
      expect(
        weekdays.next(const Day(2026, 11, 6), today: monday),
        const Day(2026, 11, 9),
      );
      const otherWeek = Repeat(
        RepeatUnit.week,
        every: 2,
        weekdays: {DateTime.monday, DateTime.thursday},
      );
      expect(otherWeek.next(monday, today: monday), const Day(2026, 11, 5));
      // The week after is skipped: Monday 16th, not the 9th.
      expect(
        otherWeek.next(const Day(2026, 11, 5), today: monday),
        const Day(2026, 11, 16),
      );
    });

    test("on a month's day, kept through shorter months", () {
      const lastDay = Repeat(RepeatUnit.month, monthDay: 31);
      final february = lastDay.next(const Day(2027, 1, 31), today: monday);
      expect(february, const Day(2027, 2, 28));
      expect(lastDay.next(february!, today: monday), const Day(2027, 3, 31));
      const leap = Repeat(RepeatUnit.year, monthDay: 29);
      expect(
        leap.next(const Day(2028, 2, 29), today: monday),
        const Day(2029, 2, 28),
      );
    });

    test("on a month's nth or last weekday", () {
      // The first Monday of November 2026 is the 2nd.
      const first = Repeat(RepeatUnit.month, monthWeek: 1);
      expect(first.next(monday, today: monday), const Day(2026, 12, 7));
      const last = Repeat(RepeatUnit.month, monthWeek: -1);
      expect(
        last.next(const Day(2026, 11, 30), today: monday),
        const Day(2026, 12, 28),
      );
    });

    test('past today where it was overdue, never on a day already done', () {
      const daily = Repeat(RepeatUnit.day);
      expect(
        daily.next(const Day(2026, 10, 28), today: monday),
        const Day(2026, 11, 3),
      );
      const weekly = Repeat(RepeatUnit.week);
      expect(
        weekly.next(const Day(2026, 10, 19), today: monday),
        const Day(2026, 11, 9),
      );
      // Done early, it moves on from its own date.
      expect(
        daily.next(const Day(2026, 11, 5), today: monday),
        const Day(2026, 11, 6),
      );
    });
  });

  test('counted from the day it was done, its date aside', () {
    const fromDone = Repeat(RepeatUnit.day, every: 3, fromCompletion: true);
    expect(
      fromDone.next(const Day(2026, 10, 20), today: monday),
      const Day(2026, 11, 5),
    );
    expect(
      const Repeat(
        RepeatUnit.month,
        fromCompletion: true,
      ).next(const Day(2026, 12, 25), today: monday),
      const Day(2026, 12, 2),
    );
  });

  test('stops after its last day or its last time', () {
    const until = Repeat(RepeatUnit.week, until: Day(2026, 11, 12));
    expect(until.next(monday, today: monday), const Day(2026, 11, 9));
    expect(until.next(const Day(2026, 11, 9), today: monday), isNull);
    const twice = Repeat(RepeatUnit.day, left: 1);
    expect(twice.next(monday, today: monday), const Day(2026, 11, 3));
    expect(twice.counted(), const Repeat(RepeatUnit.day, left: 0));
    expect(twice.counted().next(monday, today: monday), isNull);
    expect(
      const Repeat(RepeatUnit.day).counted(),
      const Repeat(RepeatUnit.day),
    );
  });

  test('starts on the first day it falls on', () {
    const weekdays = Repeat(
      RepeatUnit.week,
      weekdays: {
        DateTime.monday,
        DateTime.tuesday,
        DateTime.wednesday,
        DateTime.thursday,
        DateTime.friday,
      },
    );
    // Saturday 7th: Monday 9th.
    expect(weekdays.firstFrom(const Day(2026, 11, 7)), const Day(2026, 11, 9));
    expect(weekdays.firstFrom(monday), monday);
    expect(
      const Repeat(RepeatUnit.month, monthWeek: -1).firstFrom(monday),
      const Day(2026, 11, 30),
    );
    expect(
      const Repeat(RepeatUnit.month, monthDay: 15).firstFrom(monday),
      const Day(2026, 11, 15),
    );
    expect(
      const Repeat(RepeatUnit.month, monthDay: 1).firstFrom(monday),
      const Day(2026, 12, 1),
    );
  });

  test("the nth and last weekday of a day's month", () {
    expect(monday.weekOfMonth, 1);
    expect(const Day(2026, 11, 30).weekOfMonth, 5);
    expect(const Day(2026, 11, 30).lastWeekOfMonth, isTrue);
    expect(const Day(2026, 11, 23).lastWeekOfMonth, isFalse);
  });
}
