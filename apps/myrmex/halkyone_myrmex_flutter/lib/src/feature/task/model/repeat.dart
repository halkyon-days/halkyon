import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';

/// What a recurrence counts in (ADR 0033, D7).
enum RepeatUnit() {
  day,
  week,
  month,
  year,
}

/// A task's recurrence (ADR 0033, D7), a rule set through a picker: [every]
/// so many [unit]s, from its date or, where [fromCompletion], from the day
/// it was done; until a day, or for [left] more times.
final class const Repeat(
  final RepeatUnit unit, {
  final int every = 1,

  /// The weekdays (`DateTime.monday` to `sunday`) a weekly one falls on;
  /// none: its date's.
  final Set<int> weekdays = const {},

  /// The day of the month (1 to 31) a monthly or yearly one falls on, in a
  /// shorter month its last; none: its date's.
  final int? monthDay,

  /// Where a monthly one falls on its date's weekday: the month's first to
  /// fourth (1 to 4), or its last (-1); none: on [monthDay].
  final int? monthWeek,

  /// Counted from the day it was done, not from its date: always [every]
  /// units on, on no particular weekday or day.
  final bool fromCompletion = false,

  /// The last day it may fall on.
  final Day? until,

  /// How many times more it comes after the one now due; none: endlessly.
  final int? left,
}) with Equatable {
  /// The day a task due on [date] moves on to when it is done on [today];
  /// none where the recurrence has ended. Counted from its date, it is the
  /// first after both: an overdue task isn't moved onto a day already
  /// past, nor onto the day it was done.
  Day? next(Day date, {required Day today}) {
    if (left == 0) {
      return null;
    }
    final Day next;
    if (fromCompletion) {
      next = _plain(today, today);
    } else {
      final after = date > today ? date : today;
      var day = _after(date, date);
      while (!(day > after)) {
        day = _after(day, date);
      }
      next = day;
    }
    return switch (until) {
      final last? when next > last => null,
      _ => next,
    };
  }

  /// This recurrence once one of its times has come: [left] one fewer.
  Repeat counted() => switch (left) {
    final left? when left > 0 => _with(left: left - 1),
    _ => this,
  };

  /// The first day on or after [day] it falls on, for a task given it
  /// anew: Monday for every weekday given on a Saturday.
  Day firstFrom(Day day) {
    if (fromCompletion) {
      return day;
    }
    switch (unit) {
      case RepeatUnit.week when weekdays.isNotEmpty:
        var first = day;
        while (!weekdays.contains(first.weekday)) {
          first = first.plus(1);
        }
        return first;
      case RepeatUnit.month when monthWeek != null:
        final here = _nthWeekday(day.year, day.month, day.weekday, monthWeek!);
        return here < day
            ? _nthWeekday(day.year, day.month + 1, day.weekday, monthWeek!)
            : here;
      case RepeatUnit.month when monthDay != null:
        final here = _clamped(day.year, day.month, monthDay!);
        return here < day ? _clamped(day.year, day.month + 1, monthDay!) : here;
      case _:
        return day;
    }
  }

  /// The first day after [day] it falls on, for a recurrence that started
  /// on [anchor] (whose week, weekday and day of the month it keeps).
  Day _after(Day day, Day anchor) {
    switch (unit) {
      case RepeatUnit.week when weekdays.isNotEmpty:
        final start = anchor.weekStart;
        var next = day.plus(1);
        while (!weekdays.contains(next.weekday) ||
            (start.daysUntil(next.weekStart) ~/ 7) % every != 0) {
          next = next.plus(1);
        }
        return next;
      case RepeatUnit.month when monthWeek != null:
        return _nthWeekday(
          day.year,
          day.month + every,
          anchor.weekday,
          monthWeek!,
        );
      case _:
        return _plain(day, anchor);
    }
  }

  /// [every] units after [day], on [anchor]'s day of the month (or
  /// [monthDay]) for months and years.
  Day _plain(Day day, Day anchor) => switch (unit) {
    RepeatUnit.day => day.plus(every),
    RepeatUnit.week => day.plus(7 * every),
    RepeatUnit.month => _clamped(
      day.year,
      day.month + every,
      fromCompletion ? day.day : monthDay ?? anchor.day,
    ),
    RepeatUnit.year => _clamped(
      day.year + every,
      day.month,
      fromCompletion ? day.day : monthDay ?? anchor.day,
    ),
  };

  /// The [day] of [month] (past December: of the next year's), or the
  /// month's last day where it is shorter.
  static Day _clamped(int year, int month, int day) {
    final first = Day.of(DateTime(year, month));
    return Day(first.year, first.month, min(day, first.daysInMonth));
  }

  /// The [nth] [weekday] of [month] (-1: its last).
  static Day _nthWeekday(int year, int month, int weekday, int nth) {
    final first = Day.of(DateTime(year, month));
    if (nth > 0) {
      return first.plus((weekday - first.weekday + 7) % 7 + 7 * (nth - 1));
    }
    final last = Day(first.year, first.month, first.daysInMonth);
    return last.plus(-((last.weekday - weekday + 7) % 7));
  }

  Repeat _with({required int left}) => Repeat(
    unit,
    every: every,
    weekdays: weekdays,
    monthDay: monthDay,
    monthWeek: monthWeek,
    fromCompletion: fromCompletion,
    until: until,
    left: left,
  );

  @override
  List<Object?> get props => [
    unit,
    every,
    // Sorted, so that sets in any order compare equal.
    [...weekdays]..sort(),
    monthDay,
    monthWeek,
    fromCompletion,
    until,
    left,
  ];
}
