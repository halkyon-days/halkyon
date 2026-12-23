import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// The time [workout] counts as trained: its moving time, else its start
/// to its end.
Duration trainedTime(WorkoutContent workout) =>
    workout.movingTime ?? workout.endedAt.difference(workout.startedAt);

/// The week [now] is in, summed up for Home (ADR 0030, D60), as Strava's:
/// the workouts started in it, from the day the person's weeks start on
/// ([firstDay], as [DateTime.weekday]), in local time. A workout counts its
/// moving time, else its start to its end, on the day it started.
WeekSummary weekSummary(
  Iterable<WorkoutContent> workouts, {
  required DateTime now,
  required int firstDay,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final back = (today.weekday - firstDay) % DateTime.daysPerWeek;
  // Days by the calendar, not by 24 hours, which a clock change breaks.
  final days = [
    for (var i = 0; i < DateTime.daysPerWeek; i++)
      DateTime(today.year, today.month, today.day - back + i),
  ];
  final times = List.filled(DateTime.daysPerWeek, Duration.zero);
  var count = 0;
  var metres = 0;
  for (final workout in workouts) {
    final started = workout.startedAt.toLocal();
    final day = DateTime(started.year, started.month, started.day);
    final index = days.indexOf(day);
    if (index < 0) {
      continue;
    }
    count++;
    metres += workout.distanceMetres ?? 0;
    times[index] += trainedTime(workout);
  }
  return WeekSummary._(
    start: days.first,
    days: [
      for (var i = 0; i < days.length; i++)
        (weekday: days[i].weekday, time: times[i]),
    ],
    today: back,
    count: count,
    metres: metres,
  );
}

/// One week's workouts, summed up.
final class const WeekSummary._({
  /// The week's first day, at midnight, local time.
  required final DateTime start,

  /// Its seven days in order, each its weekday and the time trained on it.
  required final List<({int weekday, Duration time})> days,

  /// Which of [days] is today.
  required final int today,

  /// How many workouts it holds, and how far they went.
  required final int count,
  required final int metres,
}) with Equatable {
  /// The time trained in all.
  Duration get time => days.fold(Duration.zero, (sum, day) => sum + day.time);

  /// The most trained in one of its days.
  Duration get longestDay => days.fold(
    Duration.zero,
    (longest, day) => day.time > longest ? day.time : longest,
  );

  @override
  List<Object?> get props => [start, days, today, count, metres];
}

/// The [count] weeks up to the one [now] is in, oldest first, as Profile
/// charts them (ADR 0030, D60); each as [weekSummary] sums it up.
List<WeekSummary> weeksBack(
  Iterable<WorkoutContent> workouts, {
  required DateTime now,
  required int firstDay,
  int count = 12,
}) {
  final list = workouts.toList();
  return [
    for (var back = count - 1; back >= 0; back--)
      weekSummary(
        list,
        // Days by the calendar, as a clock change breaks 7 × 24 hours.
        now: DateTime(now.year, now.month, now.day - 7 * back, 12),
        firstDay: firstDay,
      ),
  ];
}

/// The calendar year [now] is in, as Profile sums it up (ADR 0030, D60):
/// for each activity trained in it, the workouts, their time and distance,
/// the most trained first; each workout in the year it started, local time.
YearSummary yearSummary(
  Iterable<WorkoutContent> workouts, {
  required DateTime now,
}) {
  final totals = <Activity, ({int count, Duration time, int metres})>{};
  for (final workout in workouts) {
    if (workout.startedAt.toLocal().year != now.year) {
      continue;
    }
    final (:count, :time, :metres) =
        totals[workout.activity] ?? (count: 0, time: Duration.zero, metres: 0);
    totals[workout.activity] = (
      count: count + 1,
      time: time + trainedTime(workout),
      metres: metres + (workout.distanceMetres ?? 0),
    );
  }
  return YearSummary._(
    year: now.year,
    activities: [
      for (final MapEntry(key: activity, value: total) in totals.entries)
        (
          activity: activity,
          count: total.count,
          time: total.time,
          metres: total.metres,
        ),
    ]..sort((a, b) => b.time.compareTo(a.time)),
  );
}

/// One calendar year's workouts, summed up by activity.
final class const YearSummary._({
  required final int year,

  /// Each activity trained in it, the most trained first.
  required final List<
    ({Activity activity, int count, Duration time, int metres})
  >
  activities,
}) with Equatable {
  @override
  List<Object?> get props => [year, activities];
}
