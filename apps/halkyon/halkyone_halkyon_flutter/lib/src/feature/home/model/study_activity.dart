import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/study_goal.dart';

/// The local day [instant] falls on, without a time.
DateTime localDay(DateTime instant) {
  final local = instant.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// The local days of many instants, for one working out: each quarter of an
/// hour asked of the system's zone once ([dayOf]), as every zone's offset,
/// and so its midnights and its changes, fall on quarters of an hour. Asking
/// for each instant took Home a seventh of its CPU time as the app started
/// (9 Dec 2026). Kept no longer than its working out, so that a zone changed
/// meanwhile counts from the next.
DateTime Function(DateTime) localDays({
  DateTime Function(DateTime) dayOf = localDay,
}) {
  final known = <int, DateTime>{};
  return (instant) {
    final micros = instant.microsecondsSinceEpoch;
    return known[micros - micros % _quarterHour] ??= dayOf(instant);
  };
}

/// A quarter of an hour, in microseconds.
const _quarterHour = 15 * Duration.microsecondsPerMinute;

/// [day] moved by [days] calendar days, staying a date without a time.
DateTime addDays(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

/// The Monday of the week [day] lies in.
DateTime mondayOf(DateTime day) => addDays(day, -(day.weekday - 1));

/// How much the person studied on each local day: cards rated, crammed
/// included, and cards written by hand (decided 2026-10-01), and steps of
/// learning paths done (decided 2026-10-02).
final class const StudyActivity(
  /// What happened on each day, by the day.
  final Map<DateTime, int> byDay, {

  /// The first day anything happened, imports included; null while nothing
  /// has.
  final DateTime? start,
}) with Equatable {
  /// The activity of [ratings], [written] cards and [steps] done, each an
  /// instant, by the local day it fell on. Cards [imported] count only for
  /// its [start].
  factory of({
    required Iterable<DateTime> ratings,
    required Iterable<DateTime> written,
    Iterable<DateTime> steps = const [],
    Iterable<DateTime> imported = const [],
  }) {
    final dayOf = localDays();
    final byDay = <DateTime, int>{};
    for (final instant in [...ratings, ...written, ...steps]) {
      final day = dayOf(instant);
      byDay[day] = (byDay[day] ?? 0) + 1;
    }
    DateTime? start;
    for (final instant in [...ratings, ...written, ...steps, ...imported]) {
      final day = dayOf(instant);
      if (start == null || day.isBefore(start)) {
        start = day;
      }
    }
    return StudyActivity(byDay, start: start);
  }

  /// No activity at all.
  static const none = StudyActivity({});

  /// How much happened on [day].
  int on(DateTime day) => byDay[day] ?? 0;

  /// Whether the person studied on [day].
  bool studiedOn(DateTime day) => on(day) > 0;

  @override
  List<Object?> get props => [byDay, start];
}

/// The streak: how many days in a row the person studied or rested, up to
/// today when it counts, else up to yesterday (today is still open); 0 once
/// a day without either broke it.
int studyStreak(StudyActivity activity, Set<DateTime> restDays, DateTime now) {
  bool counts(DateTime day) =>
      activity.studiedOn(day) || restDays.contains(day);
  final today = localDay(now);
  var day = counts(today) ? today : addDays(today, -1);
  var streak = 0;
  while (counts(day)) {
    streak++;
    day = addDays(day, -1);
  }
  return streak;
}

/// How a day shows in the week overview and the streak's week.
enum DayState() {
  /// Studied.
  studied,

  /// Rested, keeping the streak.
  rested,

  /// Past, without studying or resting.
  missed,

  /// Past, before the person's first activity: nothing to miss yet
  /// (decided 2026-10-02).
  notStarted,

  /// Today, not studied yet.
  today,

  /// Still to come.
  upcoming,
}

/// A day of a week: its date, how it stands, and how much was studied.
typedef WeekDay = ({DateTime day, DayState state, int studied});

/// Monday to Sunday of the week [day] lies in, as of [now].
List<WeekDay> weekOf(
  DateTime day,
  StudyActivity activity,
  Set<DateTime> restDays,
  DateTime now,
) {
  final today = localDay(now);
  final monday = mondayOf(day);
  final start = activity.start;
  return [
    for (var i = 0; i < 7; i++)
      () {
        final date = addDays(monday, i);
        return (
          day: date,
          studied: activity.on(date),
          state: activity.studiedOn(date)
              ? DayState.studied
              : restDays.contains(date)
              ? DayState.rested
              : date == today
              ? DayState.today
              : date.isAfter(today)
              ? DayState.upcoming
              : start == null || date.isBefore(start)
              ? DayState.notStarted
              : DayState.missed,
        );
      }(),
  ];
}

/// How dark a day shows in the heatmap, 0 (nothing) to 4: coarse, so one
/// card already shows.
int heatLevel(int count) => switch (count) {
  <= 0 => 0,
  <= 4 => 1,
  <= 9 => 2,
  <= 19 => 3,
  _ => 4,
};

/// How many cards fall due on each local day: those overdue on [today].
Map<DateTime, int> dueByDay(Iterable<DateTime> dues, DateTime today) {
  final dayOf = localDays();
  final byDay = <DateTime, int>{};
  for (final due in dues) {
    final day = dayOf(due);
    final counted = day.isBefore(today) ? today : day;
    byDay[counted] = (byDay[counted] ?? 0) + 1;
  }
  return byDay;
}

/// How many cards were rated in [goal]'s period that [now] lies in: since
/// the local midnight, or since Monday's.
int goalProgress(StudyGoal goal, Iterable<DateTime> ratings, DateTime now) {
  final today = localDay(now);
  final start = switch (goal.period) {
    GoalPeriod.day => today,
    GoalPeriod.week => mondayOf(today),
  };
  final dayOf = localDays();
  return ratings.where((rating) => !dayOf(rating).isBefore(start)).length;
}
