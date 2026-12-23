import 'package:equatable/equatable.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/model/sitting.dart';

/// The figures of the person's practice (ADR 0038, D8), worked out on the
/// device from their sittings: minutes sat in all, sittings, days sat on,
/// the days in a row up to today, and which days of this week were sat on.
final class const PracticeFigures({
  required final int minutes,
  required final int sittings,
  required final int days,
  required final int streak,

  /// The day this week starts on.
  required final DateTime weekStart,

  /// Each day of this week from [weekStart], whether it was sat on.
  required final List<bool> week,
}) with Equatable {
  @override
  List<Object?> get props => [minutes, sittings, days, streak, weekStart, week];
}

/// The figures of [sittings] on [today] (a day as [Sitting.day] gives),
/// weeks starting on [firstWeekday] (`DateTime.monday` to `sunday`). The
/// streak counts the days in a row up to today, or up to yesterday while
/// today has none yet: a streak doesn't end before the day is out.
PracticeFigures practiceFigures(
  Iterable<Sitting> sittings, {
  required DateTime today,
  required int firstWeekday,
}) {
  final days = <DateTime>{};
  var seconds = 0;
  var count = 0;
  for (final sitting in sittings) {
    days.add(sitting.day);
    seconds += sitting.satSeconds;
    count++;
  }
  DateTime before(DateTime day, int by) =>
      DateTime.utc(day.year, day.month, day.day - by);
  var streak = 0;
  var day = days.contains(today) ? today : before(today, 1);
  while (days.contains(day)) {
    streak++;
    day = before(day, 1);
  }
  final weekStart = before(today, (today.weekday - firstWeekday) % 7);
  return PracticeFigures(
    minutes: seconds ~/ 60,
    sittings: count,
    days: days.length,
    streak: streak,
    weekStart: weekStart,
    week: [
      for (var offset = 0; offset < 7; offset++)
        days.contains(before(weekStart, -offset)),
    ],
  );
}
