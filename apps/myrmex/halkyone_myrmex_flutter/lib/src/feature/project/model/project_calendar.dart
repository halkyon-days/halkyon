import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';

/// A row of a project's Calendar (ADR 0033, D17): a task on its own day,
/// or, where `occurrence`, a later time of a repeating one, the task as it
/// will be then (its ID kept, its date moved).
typedef CalendarEntry = ({OpenTask task, bool occurrence});

/// What a project's Calendar shows (D17): the `overdue` tasks, then each of
/// its `days` with its rows; the days with open tasks or later times are
/// `busy`, marked in the week strip.
typedef ProjectCalendar = ({
  List<OpenTask> overdue,
  List<(Day, List<CalendarEntry>)> days,
  Set<Day> busy,
});

/// How many later times of one task at most, so that a daily one doesn't
/// fill a year picked far ahead.
const _occurrencesAtMost = 400;

/// [tasks] (those the project's Display keeps, done ones only where it
/// shows them) as a Calendar from [today] on for [days] days (D17): as
/// Upcoming's, overdue first, a day's tasks by time or [order]; where
/// [occurrences], each repeating task not done also on the days it will
/// come back, the first as if done today (`Repeat.next`), until its
/// recurrence ends.
ProjectCalendar calendarOf(
  List<OpenTask> tasks,
  Day today, {
  required int days,
  bool occurrences = false,
  int Function(OpenTask a, OpenTask b) order = byTime,
}) {
  final (:overdue, days: listed) = upcomingOf(
    tasks,
    today,
    days: days,
    completed: true,
  );
  final byDay = {
    for (final (day, dayTasks) in listed)
      day: <CalendarEntry>[
        for (final task in dayTasks) (task: task, occurrence: false),
      ],
  };
  final busy = {
    for (final task in tasks)
      if (task.content case TaskContent(
        completed: false,
        date: TaskDate(:final day),
      ))
        day,
  };
  if (occurrences) {
    for (final (day, entry) in _laterTimes(tasks, today, today.plus(days))) {
      byDay[day]?.add(entry);
      busy.add(day);
    }
  }
  return (
    overdue: overdue,
    days: [
      for (final MapEntry(:key, :value) in byDay.entries)
        (key, value..sort((a, b) => order(a.task, b.task))),
    ],
    busy: busy,
  );
}

/// The later times of each repeating task of [tasks] not done, from the
/// first as if done [today] (`Repeat.next`) to before [end], each with its
/// day: the task as it will be then.
Iterable<(Day, CalendarEntry)> _laterTimes(
  List<OpenTask> tasks,
  Day today,
  Day end,
) sync* {
  for (final task in tasks) {
    final content = task.content;
    if (content.completed) {
      continue;
    }
    if (content.date case final date? when date.repeat != null) {
      var repeat = date.repeat!;
      var next = repeat.next(date.day, today: today);
      for (
        var count = 0;
        next != null && next < end && count < _occurrencesAtMost;
        count++
      ) {
        final day = next;
        repeat = repeat.counted();
        yield (
          day,
          (
            task: (
              id: task.id,
              content: content.copyWith(
                date: () => date.on(day).repeating(repeat),
              ),
            ),
            occurrence: true,
          ),
        );
        next = repeat.next(day, today: day);
      }
    }
  }
}

/// The weeks a month grid shows for the month of [month] (D17): the first
/// day of each, on [firstWeekday] (`DateTime`'s, or 0 for Sunday), from
/// the week of the month's first day to the week of its last.
List<Day> monthWeeks(Day month, int firstWeekday) {
  final first = Day(month.year, month.month, 1);
  final last = Day(month.year, month.month, first.daysInMonth);
  final weekday = firstWeekday == 0 ? DateTime.sunday : firstWeekday;
  return [
    for (
      var week = first.plus(-((first.weekday - weekday + 7) % 7));
      !(last < week);
      week = week.plus(7)
    )
      week,
  ];
}

/// [tasks] (those the project's Display keeps) on each day from [from] to
/// before [to], as a month grid shows them (D17): past days too, with
/// their tasks overdue or done, a day's by time or [order]; where
/// [occurrences], the later times of repeating tasks not done, from
/// [today] on, as [calendarOf]'s.
Map<Day, List<CalendarEntry>> monthOf(
  List<OpenTask> tasks,
  Day today, {
  required Day from,
  required Day to,
  bool occurrences = false,
  int Function(OpenTask a, OpenTask b) order = byTime,
}) {
  final days = {
    for (var day = from; day < to; day = day.plus(1)) day: <CalendarEntry>[],
  };
  for (final task in tasks) {
    if (task.content.date case TaskDate(:final day)) {
      days[day]?.add((task: task, occurrence: false));
    }
  }
  if (occurrences) {
    for (final (day, entry) in _laterTimes(tasks, today, to)) {
      days[day]?.add(entry);
    }
  }
  for (final entries in days.values) {
    entries.sort((a, b) => order(a.task, b.task));
  }
  return days;
}
