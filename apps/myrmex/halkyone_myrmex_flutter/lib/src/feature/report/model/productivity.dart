import 'package:halkyone_myrmex_flutter/src/feature/settings/model/myrmex_settings.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';

/// Something done: the task, and when (a recurring task's every time).
typedef CompletedEntry = ({OpenTask task, DateTime at});

/// A run of goals reached, from its first day to its last.
typedef StreakRun = ({int length, Day from, Day to});

/// The streak running now (zero for none) and the longest
/// there has been, none before any.
typedef Streak = ({int current, StreakRun? longest});

/// Whether a task done [by] a member of its shared project, by their
/// membership (none where nobody said), counts as the person's own (ADR
/// 0052, D8).
typedef CountsAsOwn = bool Function(OpenTask task, String? by);

bool _every(OpenTask task, String? by) => true;

/// Everything [tasks] say was done, the latest first (ADR 0033, D36): a task
/// done, and each time a recurring one was, from what the tasks keep, so
/// nothing is logged apart from them and a task deleted leaves the history;
/// of those, what [counts] as the person's own (ADR 0052, D8), all where
/// not given.
List<CompletedEntry> completedEntries(
  Iterable<OpenTask> tasks, {
  CountsAsOwn counts = _every,
}) => [
  for (final task in tasks) ...[
    if (task.content.completedAt case final at?
        when counts(task, task.content.completedBy))
      (task: task, at: at),
    for (final at in task.content.completions)
      if (counts(task, task.content.completers[at])) (task: task, at: at),
  ],
]..sort((a, b) => b.at.compareTo(a.at));

/// How many tasks were done on each day, by the device's time; of those,
/// what [counts] as the person's own.
Map<Day, int> completedPerDay(
  Iterable<OpenTask> tasks, {
  CountsAsOwn counts = _every,
}) {
  final perDay = <Day, int>{};
  for (final (task: _, :at) in completedEntries(tasks, counts: counts)) {
    perDay.update(Day.of(at.toLocal()), (n) => n + 1, ifAbsent: () => 1);
  }
  return perDay;
}

/// The [count] days up to [today] with what was done on each, oldest first.
List<(Day, int)> lastDays(Map<Day, int> counts, Day today, int count) => [
  for (var back = count - 1; back >= 0; back -= 1)
    (today.plus(-back), counts[today.plus(-back)] ?? 0),
];

/// The [count] weeks up to [thisWeek]'s, by their first days, with what was
/// done in each, oldest first.
List<(Day, int)> lastWeeks(Map<Day, int> counts, Day thisWeek, int count) => [
  for (var back = count - 1; back >= 0; back -= 1)
    (thisWeek.plus(-7 * back), _weekCount(counts, thisWeek.plus(-7 * back))),
];

int _weekCount(Map<Day, int> counts, Day week) => [
  for (var day = 0; day < 7; day += 1) counts[week.plus(day)] ?? 0,
].fold(0, (sum, count) => sum + count);

/// A streak of steps from [first] to [last]: [reached] ones lengthen it,
/// [excused] ones and the unfinished [last] leave it standing, any other
/// ends it.
Streak _streak(
  Day first,
  Day last,
  int step, {
  required bool Function(Day) reached,
  required bool Function(Day) excused,
}) {
  var run = 0;
  Day? from;
  Day? to;
  StreakRun? longest;
  for (var at = first; at.compareTo(last) <= 0; at = at.plus(step)) {
    if (reached(at)) {
      run += 1;
      from ??= at;
      to = at;
      if (run > (longest?.length ?? 0)) {
        longest = (length: run, from: from, to: to);
      }
    } else if (!excused(at) && at != last) {
      run = 0;
      from = null;
    }
  }
  return (current: run, longest: longest);
}

/// The streak of days the daily goal was reached on (D36): days off and
/// vacation break nothing and count when the goal was reached anyway; today
/// doesn't break it while it lasts.
Streak dailyStreak(Map<Day, int> counts, GoalSettings goals, Day today) {
  if (counts.isEmpty) {
    return (current: 0, longest: null);
  }
  final days = counts.keys.toList()..sort();
  return _streak(
    days.first,
    today,
    1,
    reached: (day) => (counts[day] ?? 0) >= goals.daily,
    excused: goals.isRestDay,
  );
}

/// The streak of weeks the weekly goal was reached in (D36), each by its
/// first day from [thisWeek]'s back: a week of rest alone breaks nothing,
/// and this one doesn't while it lasts.
Streak weeklyStreak(Map<Day, int> counts, GoalSettings goals, Day thisWeek) {
  if (counts.isEmpty) {
    return (current: 0, longest: null);
  }
  final days = counts.keys.toList()..sort();
  final behind = (days.first.daysUntil(thisWeek) / 7).ceil();
  return _streak(
    thisWeek.plus(-7 * behind),
    thisWeek,
    7,
    reached: (week) => _weekCount(counts, week) >= goals.weekly,
    excused: (week) => [
      for (var day = 0; day < 7; day += 1) week.plus(day),
    ].every(goals.isRestDay),
  );
}
