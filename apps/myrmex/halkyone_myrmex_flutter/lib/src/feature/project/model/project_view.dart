import 'package:equatable/equatable.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';

/// How a project's tasks are laid out (ADR 0033, D17).
enum ProjectLayout() {
  list,
  board,
  calendar,

  /// In columns, on wide windows alone (D36); a list on others.
  table,
}

/// How the Inbox lays out its Calendar (the developer's review, 7 Nov 2026,
/// as Todoist's Display offers it in the Inbox alone): day under day, or
/// three days of hours side by side, as Upcoming's.
enum CalendarLayout() {
  agenda,
  threeDay,
}

/// A column of a project's table (D36); the task's stands among them and
/// moves as they do, but can't be hidden.
enum TaskColumn() {
  task,
  description,
  date,
  deadline,
  priority,
  labels,
  created;

  /// What a table shows at first.
  static const shownAtFirst = [task, date, deadline, priority, labels];

  /// What sorting by it means; none: it doesn't sort.
  TaskSorting? get sorting => switch (this) {
    task => TaskSorting.name,
    date => TaskSorting.date,
    deadline => TaskSorting.deadline,
    priority => TaskSorting.priority,
    created => TaskSorting.addedDate,
    description || labels => null,
  };

  /// Whether it filters.
  bool get filters => this != task && this != description;
}

/// What a table's task cell says of its task beside its name (D36).
enum TaskDetail() {
  subTasks,
  comments,
  reminders,
}

/// What a project's list groups its tasks by (D17); none: its sections.
enum TaskGrouping() {
  none,
  date,
  deadline,
  addedDate,
  priority,
  label,
}

/// What a project's list sorts its tasks by (D17); manual: as placed.
enum TaskSorting() {
  manual,
  name,
  date,
  deadline,
  addedDate,
  priority,
}

/// The days a filter by date or deadline keeps (D17).
enum DayRange() {
  all,
  today,
  thisWeek,
  next7Days,
  thisMonth,
  next30Days,

  /// Only tasks without one.
  none;

  /// Whether [day] (none: the task has none) falls in this range on
  /// [today], the week starting on [weekStart].
  bool holds(Day? day, {required Day today, required Day weekStart}) {
    if (this == DayRange.all) {
      return true;
    }
    if (day == null) {
      return this == DayRange.none;
    }
    return switch (this) {
      DayRange.all => true,
      DayRange.none => false,
      DayRange.today => day == today,
      DayRange.thisWeek => !(day < weekStart) && day < weekStart.plus(7),
      DayRange.next7Days => !(day < today) && day < today.plus(7),
      DayRange.thisMonth => day.year == today.year && day.month == today.month,
      DayRange.next30Days => !(day < today) && day < today.plus(30),
    };
  }
}

/// Whose a task is, to a view's filter by assignee (ADR 0052, D9).
enum Whose() {
  /// Assigned to the person, or in a project of their own.
  mine,

  /// In a shared project, assigned to nobody.
  unassigned,

  /// Assigned to another member.
  others,
}

/// Whose [content] is, the person being [me]: null in a project of their
/// own, where every task is theirs; else their membership in its space,
/// `member` null where it wasn't read yet, so that a task assigned to
/// someone counts as another's.
Whose whoseIn(TaskContent content, {required ({String? member})? me}) =>
    switch ((me, content.assigneeId)) {
      (null, _) => Whose.mine,
      (_, null) => Whose.unassigned,
      ((member: final member?), final to) when to == member => Whose.mine,
      _ => Whose.others,
    };

/// Whose a task is, as the device knows (D9).
typedef WhoseOf = Whose Function(TaskContent content);

Whose _allMine(TaskContent content) => Whose.mine;

/// Whose tasks a view keeps (D9, as Todoist's Display).
enum AssigneeFilter() {
  me,
  meAndUnassigned,
  others,
  everyone;

  /// Whether it keeps a task that is [whose].
  bool keeps(Whose whose) => switch (this) {
    me => whose == Whose.mine,
    meAndUnassigned => whose != Whose.others,
    others => whose == Whose.others,
    everyone => true,
  };
}

/// A project's Display (ADR 0033, D17, as Todoist's): its [layout], whether
/// it shows its done tasks (and, as a Calendar, the later times of
/// repeating ones), how it groups and sorts them, and the tasks it
/// keeps, by date, deadline, priority and label. Kept in the project's
/// sealed row, so every device of the person's shows the project alike.
final class const ProjectView({
  final ProjectLayout layout = ProjectLayout.list,
  final bool completed = false,

  /// Whether a Calendar shows repeating tasks on their later days too.
  final bool occurrences = false,

  /// How a Calendar lays out its days, the Inbox's alone choosing.
  final CalendarLayout calendarLayout = CalendarLayout.agenda,
  final TaskGrouping grouping = TaskGrouping.none,
  final TaskSorting sorting = TaskSorting.manual,
  final DayRange date = DayRange.all,
  final DayRange deadline = DayRange.all,

  /// The priorities kept; none: all.
  final Set<Priority> priorities = const {},

  /// The labels kept, a task with any of them; none: all.
  final Set<String> labelIds = const {},

  /// The days it keeps tasks added on (D36).
  final DayRange created = DayRange.all,

  /// Whether it sorts the other way round; a task without what is sorted by
  /// stays last.
  final bool descending = false,

  /// A table's columns, in their order (D36).
  final List<TaskColumn> columns = TaskColumn.shownAtFirst,

  /// What a table leaves out of its task cell (D36).
  final Set<TaskDetail> hiddenDetails = const {},

  /// Whose tasks it keeps (ADR 0052, D9); none chosen: the view's own
  /// default, everyone's in a project, the person's and nobody's in Today
  /// and Upcoming.
  final AssigneeFilter? assignees,
}) with Equatable {
  /// Whether nothing is changed from how a project shows at first.
  bool get isDefault => this == const ProjectView();

  /// Whether its rows can be dragged into another order: sorted by hand
  /// and grouped by sections.
  bool get canReorder =>
      sorting == TaskSorting.manual && grouping == TaskGrouping.none;

  /// [column] shown or not, shown last where it comes back.
  ProjectView withColumn(TaskColumn column, {required bool shown}) => copyWith(
    columns: [
      for (final kept in columns)
        if (kept != column) kept,
      if (shown) column,
    ],
  );

  /// [column] moved [by] places along, where there is room.
  ProjectView movingColumn(TaskColumn column, int by) {
    final at = columns.indexOf(column);
    final to = at + by;
    if (at < 0 || to < 0 || to >= columns.length) {
      return this;
    }
    return copyWith(
      columns: [...columns]
        ..removeAt(at)
        ..insert(to, column),
    );
  }

  /// Whether it keeps [content], the task [id], on [today], the week
  /// starting on [weekStart], [whose] it is (every task the person's where
  /// not given) by its [assignees], else [assigneesByDefault]. Done tasks
  /// are [completed]'s to keep or not.
  bool shows(
    TaskContent content, {
    required String id,
    required Day today,
    required Day weekStart,
    WhoseOf whose = _allMine,
    AssigneeFilter assigneesByDefault = AssigneeFilter.everyone,
  }) =>
      (assignees ?? assigneesByDefault).keeps(whose(content)) &&
      created.holds(
        switch (addedAt(id)) {
          final at? => Day.of(at.toLocal()),
          null => null,
        },
        today: today,
        weekStart: weekStart,
      ) &&
      date.holds(content.date?.day, today: today, weekStart: weekStart) &&
      deadline.holds(content.deadline, today: today, weekStart: weekStart) &&
      (priorities.isEmpty || priorities.contains(content.priority)) &&
      (labelIds.isEmpty || content.labelIds.any(labelIds.contains));

  /// Orders two tasks as it sorts them; a tie, or a task without what is
  /// sorted by (last), as placed by hand.
  int compare(OpenTask a, OpenTask b) {
    final order = descending ? -1 : 1;
    int nullsLast<T extends Comparable<Object>>(T? x, T? y) => switch ((
      x,
      y,
    )) {
      (null, null) => 0,
      (null, _) => 1,
      (_, null) => -1,
      (final x?, final y?) => order * x.compareTo(y),
    };
    final first = switch (sorting) {
      TaskSorting.manual => 0,
      TaskSorting.name =>
        order *
            a.content.title.toLowerCase().compareTo(
              b.content.title.toLowerCase(),
            ),
      TaskSorting.date => nullsLast(_dateKey(a), _dateKey(b)),
      TaskSorting.deadline => nullsLast(
        a.content.deadline?.toDate(),
        b.content.deadline?.toDate(),
      ),
      TaskSorting.addedDate => nullsLast(addedAt(a.id), addedAt(b.id)),
      TaskSorting.priority =>
        order * a.content.priority.index.compareTo(b.content.priority.index),
    };
    return first != 0 ? first : byPosition(a, b);
  }

  /// A task's date and time as one moment, a day without a time first on
  /// it.
  static DateTime? _dateKey(OpenTask task) => switch (task.content.date) {
    final date? => date.day.toDate().add(Duration(minutes: date.time ?? -1)),
    null => null,
  };

  ProjectView copyWith({
    ProjectLayout? layout,
    bool? completed,
    bool? occurrences,
    CalendarLayout? calendarLayout,
    TaskGrouping? grouping,
    TaskSorting? sorting,
    DayRange? date,
    DayRange? deadline,
    Set<Priority>? priorities,
    Set<String>? labelIds,
    DayRange? created,
    bool? descending,
    List<TaskColumn>? columns,
    Set<TaskDetail>? hiddenDetails,
    AssigneeFilter? assignees,
  }) => ProjectView(
    layout: layout ?? this.layout,
    completed: completed ?? this.completed,
    occurrences: occurrences ?? this.occurrences,
    calendarLayout: calendarLayout ?? this.calendarLayout,
    grouping: grouping ?? this.grouping,
    sorting: sorting ?? this.sorting,
    date: date ?? this.date,
    deadline: deadline ?? this.deadline,
    priorities: priorities ?? this.priorities,
    labelIds: labelIds ?? this.labelIds,
    created: created ?? this.created,
    descending: descending ?? this.descending,
    columns: columns ?? this.columns,
    hiddenDetails: hiddenDetails ?? this.hiddenDetails,
    assignees: assignees ?? this.assignees,
  );

  @override
  List<Object?> get props => [
    layout,
    completed,
    occurrences,
    calendarLayout,
    grouping,
    sorting,
    date,
    deadline,
    priorities,
    labelIds,
    created,
    descending,
    columns,
    hiddenDetails,
    assignees,
  ];
}

/// What a group of a project's list gathers (D17).
sealed class const TaskGroupKey() with Equatable;

/// Tasks dated, or due by their deadline, before today.
final class const OverdueGroup() extends TaskGroupKey {
  @override
  List<Object?> get props => [];
}

/// Tasks of one day (by date, deadline or when added); none: without one.
final class const DayGroup(final Day? day) extends TaskGroupKey {
  @override
  List<Object?> get props => [day];
}

/// Tasks of one priority.
final class const PriorityGroup(final Priority priority) extends TaskGroupKey {
  @override
  List<Object?> get props => [priority];
}

/// Tasks with one label; none: without any.
final class const LabelGroup(final String? labelId) extends TaskGroupKey {
  @override
  List<Object?> get props => [labelId];
}

/// A group of a project's list and its tasks, in their order.
typedef TaskGroup = ({TaskGroupKey key, List<OpenTask> tasks});

/// [tasks], in their order, grouped by [grouping] on [today] (D17): by date
/// or deadline overdue first, then each day, none last; by when added each
/// day; by priority P1 first; by label in [labelOrder], a task under each
/// of its labels, those without last. Groups without tasks are left out.
List<TaskGroup> groupTasks(
  List<OpenTask> tasks,
  TaskGrouping grouping, {
  required Day today,
  List<String> labelOrder = const [],
}) {
  final groups = <TaskGroupKey, List<OpenTask>>{};
  void put(TaskGroupKey key, OpenTask task) => (groups[key] ??= []).add(task);
  Day? addedDay(OpenTask task) => switch (addedAt(task.id)) {
    final at? => Day.of(at),
    null => null,
  };
  TaskGroupKey byDay(Day? day, {bool overdue = true}) =>
      overdue && day != null && day < today
      ? const OverdueGroup()
      : DayGroup(day);
  for (final task in tasks) {
    switch (grouping) {
      case TaskGrouping.none:
        put(const DayGroup(null), task);
      case TaskGrouping.date:
        put(byDay(task.content.date?.day), task);
      case TaskGrouping.deadline:
        put(byDay(task.content.deadline), task);
      case TaskGrouping.addedDate:
        put(byDay(addedDay(task), overdue: false), task);
      case TaskGrouping.priority:
        put(PriorityGroup(task.content.priority), task);
      case TaskGrouping.label:
        if (task.content.labelIds.isEmpty) {
          put(const LabelGroup(null), task);
        }
        for (final id in task.content.labelIds) {
          put(LabelGroup(id), task);
        }
    }
  }
  int rank(TaskGroupKey key) => switch (key) {
    OverdueGroup() => -1 << 40,
    DayGroup(:final day?) => day.toDate().millisecondsSinceEpoch ~/ 86400000,
    DayGroup(day: null) => 1 << 40,
    PriorityGroup(:final priority) => priority.index,
    LabelGroup(:final labelId?) => switch (labelOrder.indexOf(labelId)) {
      -1 => 1 << 39,
      final index => index,
    },
    LabelGroup(labelId: null) => 1 << 40,
  };
  final keys = groups.keys.toList()..sort((a, b) => rank(a).compareTo(rank(b)));
  return [for (final key in keys) (key: key, tasks: groups[key]!)];
}
