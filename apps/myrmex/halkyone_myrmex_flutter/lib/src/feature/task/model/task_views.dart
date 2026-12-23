import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';

/// A task that opens here: its ID and what it is.
typedef OpenTask = ({String id, TaskContent content});

/// The tasks of [all] that open here, locked ones left out.
List<OpenTask> openTasks(Iterable<StoredTask> all) => [
  for (final task in all)
    if (task.content case final content?) (id: task.id, content: content),
];

/// Orders tasks as a list shows them: by their position, ties by when they
/// were made.
int byPosition(OpenTask a, OpenTask b) {
  final position = a.content.position.compareTo(b.content.position);
  return position != 0 ? position : a.id.compareTo(b.id);
}

/// Orders tasks as a day shows them (ADR 0033, D8): those with a time first,
/// by it, then by priority, then by their position.
int byTime(OpenTask a, OpenTask b) {
  final (at, bt) = (a.content.date?.time, b.content.date?.time);
  if (at != bt) {
    if (at == null) {
      return 1;
    }
    if (bt == null) {
      return -1;
    }
    return at.compareTo(bt);
  }
  final priority = a.content.priority.index.compareTo(b.content.priority.index);
  return priority != 0 ? priority : byPosition(a, b);
}

/// The tasks of the project [projectId] directly in it (no sub-tasks), in
/// the section [sectionId] (none: above the sections), done ones only where
/// [completed], in their order.
List<OpenTask> tasksIn(
  List<OpenTask> tasks,
  String projectId, {
  String? sectionId,
  bool completed = false,
}) => [
  for (final task in tasks)
    if (task.content.projectId == projectId &&
        task.content.parentId == null &&
        task.content.sectionId == sectionId &&
        (completed || !task.content.completed))
      task,
]..sort(byPosition);

/// The sub-tasks of [parentId], in their order, done ones too.
List<OpenTask> subTasksOf(List<OpenTask> tasks, String parentId) => [
  for (final task in tasks)
    if (task.content.parentId == parentId) task,
]..sort(byPosition);

/// What Today shows on [today] (ADR 0033, D8): the `overdue` tasks not done,
/// dated before it, oldest first; and `due` ones, dated on it, done ones too
/// where [completed].
({List<OpenTask> overdue, List<OpenTask> due}) todayOf(
  List<OpenTask> tasks,
  Day today, {
  bool completed = false,
}) {
  final overdue = <OpenTask>[];
  final due = <OpenTask>[];
  for (final task in tasks) {
    final day = task.content.date?.day;
    if (day == null) {
      continue;
    }
    if (day < today && !task.content.completed) {
      overdue.add(task);
    } else if (day == today && (completed || !task.content.completed)) {
      due.add(task);
    }
  }
  overdue.sort((a, b) {
    final days = a.content.date!.day.compareTo(b.content.date!.day);
    return days != 0 ? days : byTime(a, b);
  });
  return (overdue: overdue, due: due..sort(byTime));
}

/// What Today's Plan holds (ADR 0033, D30, as Todoist's): the `overdue`
/// tasks, today's without a time `toPlan`, today's with one `timed`, and
/// those of no day at all, `noDate` (D34), its sub-tasks staying with theirs.
typedef TodayPlan = ({
  List<OpenTask> overdue,
  List<OpenTask> toPlan,
  List<OpenTask> timed,
  List<OpenTask> noDate,
});

/// [TodayPlan] on [today]: the overdue tasks oldest first, today's by
/// time; none done. Where [projectIds] names projects, only their tasks;
/// none named keeps every project's.
TodayPlan planOf(
  List<OpenTask> tasks,
  Day today, {
  Set<String> projectIds = const {},
}) {
  final (:overdue, :due) = todayOf(tasks, today);
  bool kept(OpenTask task) =>
      projectIds.isEmpty || projectIds.contains(task.content.projectId);
  return (
    overdue: overdue.where(kept).toList(),
    toPlan: [
      for (final task in due)
        if (kept(task) && task.content.date?.time == null) task,
    ],
    timed: [
      for (final task in due)
        if (kept(task) && task.content.date?.time != null) task,
    ],
    noDate: [
      for (final task in tasks)
        if (kept(task) &&
            task.content.date == null &&
            task.content.parentId == null &&
            !task.content.completed)
          task,
    ],
  );
}

/// How many tasks the plan holds for today, as the Plan button counts them;
/// those of no day wait with no such hurry, and count under their heading.
extension PlanCount on TodayPlan {
  int get count => overdue.length + toPlan.length + timed.length;

  /// Whether there is nothing in it at all.
  bool get isEmpty => count == 0 && noDate.isEmpty;
}

/// What Upcoming shows from [today] on (ADR 0033, D8): the overdue tasks,
/// then each of the [days] days with its tasks (none for a day without),
/// done ones too where [completed].
({List<OpenTask> overdue, List<(Day, List<OpenTask>)> days}) upcomingOf(
  List<OpenTask> tasks,
  Day today, {
  int days = 14,
  bool completed = false,
}) {
  final byDay = <Day, List<OpenTask>>{
    for (var i = 0; i < days; i++) today.plus(i): [],
  };
  for (final task in tasks) {
    if (task.content.date?.day case final day?
        when byDay.containsKey(day) && (completed || !task.content.completed)) {
      byDay[day]!.add(task);
    }
  }
  return (
    overdue: todayOf(tasks, today).overdue,
    days: [
      for (final MapEntry(:key, :value) in byDay.entries)
        (key, value..sort(byTime)),
    ],
  );
}

/// How many of [tasks] in the project [projectId] are still to be done,
/// sub-tasks counted.
int openCountIn(List<OpenTask> tasks, String projectId) => tasks
    .where(
      (task) => task.content.projectId == projectId && !task.content.completed,
    )
    .length;

/// When the task [id] was added, as its UUID v7 says (its first 48 bits,
/// milliseconds since 1970), in local time; null for an ID of another kind.
/// The instance knows as much from the row, so the payload needn't say it.
DateTime? addedAt(String id) {
  final hex = id.replaceAll('-', '');
  if (hex.length != 32 || hex[12] != '7') {
    return null;
  }
  return switch (int.tryParse(hex.substring(0, 12), radix: 16)) {
    final ms? => DateTime.fromMillisecondsSinceEpoch(ms),
    null => null,
  };
}

/// [ids] and every task of [tasks] below them, sub-tasks of sub-tasks too.
Set<String> withSubTasks(Set<String> ids, List<OpenTask> tasks) {
  final found = {...ids};
  var grew = true;
  while (grew) {
    grew = false;
    for (final task in tasks) {
      if (task.content.parentId case final parent?
          when found.contains(parent) && found.add(task.id)) {
        grew = true;
      }
    }
  }
  return found;
}

/// [tasks] with the contents [changed] names in place of theirs: the
/// changes a write is making, shown before it is done.
List<OpenTask> withChanges(
  List<OpenTask> tasks,
  Map<String, TaskContent> changed,
) => [
  for (final task in tasks)
    (id: task.id, content: changed[task.id] ?? task.content),
];

/// The tasks [ids] moved to the project [projectId] with their sub-tasks,
/// theirs too, out of any section, as the contents they get; one whose
/// parent stays behind becomes a task of its own there.
Map<String, TaskContent> movedTo(
  List<OpenTask> tasks,
  Iterable<String> ids,
  String projectId,
) {
  final moving = withSubTasks({...ids}, tasks);
  return {
    for (final task in tasks)
      if (moving.contains(task.id))
        task.id: task.content.copyWith(
          projectId: projectId,
          sectionId: () => null,
          parentId: () => moving.contains(task.content.parentId)
              ? task.content.parentId
              : null,
        ),
  };
}

/// The task [id] placed at [position] in [sectionId] of its project, under
/// [parentId], its sub-tasks, theirs too, into that section with it (D16),
/// as the contents of those it changes.
Map<String, TaskContent> placedAt(
  List<OpenTask> tasks,
  String id, {
  required String? sectionId,
  required double position,
  String? parentId,
}) {
  final moving = withSubTasks({id}, tasks);
  return {
    for (final task in tasks)
      if (moving.contains(task.id))
        if (task.id == id
                ? task.content.copyWith(
                    sectionId: () => sectionId,
                    parentId: () => parentId,
                    position: position,
                  )
                : task.content.copyWith(sectionId: () => sectionId)
            case final placed when placed != task.content)
          task.id: placed,
  };
}

/// [content] marked done at [now], or not done where [done] is false; done
/// [by] a member of its shared project where given (ADR 0052, D8), nobody
/// once not done.
///
/// A recurring task (ADR 0033, D7) done isn't marked done but moves on to
/// its next day, its deadline as far, its time kept, with when it was done
/// kept in its [TaskContent.completions] and by whom in its
/// [TaskContent.completers]; done its last time, it is done as any other.
TaskContent completedContent(
  TaskContent content, {
  required DateTime now,
  bool done = true,
  String? by,
}) {
  final date = content.date;
  final repeat = date?.repeat;
  final next = done && date != null && repeat != null
      ? repeat.next(date.day, today: Day.of(now))
      : null;
  if (date == null || repeat == null || next == null) {
    return content.copyWith(
      completedAt: () => done ? now : null,
      completedBy: () => done ? by : null,
    );
  }
  return content.copyWith(
    date: () => date.on(next).repeating(repeat.counted()),
    deadline: () => content.deadline?.plus(date.day.daysUntil(next)),
    completions: [...content.completions, now],
    completers: {...content.completers, now: ?by},
  );
}

/// The done tasks a list's Delete completed tasks deletes (the developer's
/// review, 9 Nov 2026): those of the project [projectId], sub-tasks too,
/// and those dated from [from] to [until], each where given.
List<OpenTask> completedIn(
  List<OpenTask> tasks, {
  String? projectId,
  Day? from,
  Day? until,
}) => [
  for (final task in tasks)
    if (task.content.completed &&
        (projectId == null || task.content.projectId == projectId) &&
        (from == null && until == null ||
            switch (task.content.date?.day) {
              final day? =>
                (from == null || day.compareTo(from) >= 0) &&
                    (until == null || day.compareTo(until) <= 0),
              null => false,
            }))
      task,
];
