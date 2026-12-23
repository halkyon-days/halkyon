import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_view.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';

/// A project's Display (ADR 0033, D17): what it filters, how it sorts and
/// groups.
void main() {
  // Sunday, 1 Nov 2026; weeks from Monday.
  const today = Day(2026, 11, 1);
  const weekStart = Day(2026, 10, 26);

  OpenTask task(
    String id, {
    double position = 0,
    Day? day,
    int? time,
    Day? deadline,
    Priority priority = Priority.none,
    List<String> labels = const [],
    String? section,
  }) => (
    id: id,
    content: TaskContent(
      title: id,
      projectId: 'p',
      sectionId: section,
      position: position,
      date: day == null ? null : TaskDate(day, time: time),
      deadline: deadline,
      priority: priority,
      labelIds: labels,
    ),
  );

  List<String> ids(List<OpenTask> tasks) => [for (final t in tasks) t.id];

  List<String> filtered(List<OpenTask> tasks, ProjectView view) => ids([
    for (final t in tasks)
      if (view.shows(t.content, id: t.id, today: today, weekStart: weekStart))
        t,
  ]);

  test('the default view filters nothing, sorts by hand, groups by '
      'sections, done tasks hidden', () {
    const view = ProjectView();
    expect(view.isDefault, isTrue);
    expect(view.layout, ProjectLayout.list);
    expect(view.completed, isFalse);
    expect(view.occurrences, isFalse, reason: "a Calendar's later times");
    expect(view.grouping, TaskGrouping.none);
    expect(view.sorting, TaskSorting.manual);
    expect(view.canReorder, isTrue);
    expect(view.copyWith(sorting: TaskSorting.name).canReorder, isFalse);
    expect(view.copyWith(grouping: TaskGrouping.date).canReorder, isFalse);
    expect(view.copyWith(completed: true).isDefault, isFalse);
  });

  group('filters by date', () {
    final tasks = [
      task('none'),
      task('past', day: today.plus(-1)),
      task('today', day: today),
      task('in 3', day: today.plus(3)),
      task('in 10', day: today.plus(10)),
      task('in 29', day: today.plus(29)),
      task('in 31', day: today.plus(31)),
    ];

    for (final (range, expected) in [
      (
        DayRange.all,
        ['none', 'past', 'today', 'in 3', 'in 10', 'in 29', 'in 31'],
      ),
      (DayRange.today, ['today']),
      (DayRange.thisWeek, ['past', 'today']),
      (DayRange.next7Days, ['today', 'in 3']),
      (DayRange.thisMonth, ['today', 'in 3', 'in 10', 'in 29']),
      (DayRange.next30Days, ['today', 'in 3', 'in 10', 'in 29']),
      (DayRange.none, ['none']),
    ]) {
      test(range.name, () {
        expect(filtered(tasks, ProjectView(date: range)), expected);
      });
    }
  });

  test('filters by deadline, priority and label, all at once', () {
    final tasks = [
      task('a', deadline: today.plus(2), priority: Priority.p1, labels: ['x']),
      task('b', deadline: today.plus(2), priority: Priority.p2, labels: ['x']),
      task('c', priority: Priority.p1, labels: ['x']),
      task('d', deadline: today, priority: Priority.p1, labels: ['y']),
    ];
    expect(
      filtered(tasks, const ProjectView(deadline: DayRange.next7Days)),
      ['a', 'b', 'd'],
    );
    expect(filtered(tasks, const ProjectView(deadline: DayRange.none)), ['c']);
    expect(
      filtered(tasks, const ProjectView(priorities: {Priority.p1})),
      ['a', 'c', 'd'],
    );
    expect(
      filtered(tasks, const ProjectView(priorities: {Priority.none})),
      isEmpty,
    );
    expect(filtered(tasks, const ProjectView(labelIds: {'y'})), ['d']);
    expect(
      filtered(
        tasks,
        const ProjectView(
          deadline: DayRange.next7Days,
          priorities: {Priority.p1},
          labelIds: {'x'},
        ),
      ),
      ['a'],
    );
  });

  test(
    'sorts by name, date, deadline, priority; ties and the rest by hand',
    () {
      final tasks = [
        task('cherry', position: 1, day: today, time: 9 * 60),
        task('Apple', position: 2, deadline: today.plus(1)),
        task('banana', position: 3, day: today, priority: Priority.p1),
        task('date', day: today.plus(1), priority: Priority.p2),
      ];
      List<String> sorted(TaskSorting sorting) =>
          ids([...tasks]..sort(ProjectView(sorting: sorting).compare));
      expect(sorted(TaskSorting.manual), ['date', 'cherry', 'Apple', 'banana']);
      expect(sorted(TaskSorting.name), ['Apple', 'banana', 'cherry', 'date']);
      expect(
        sorted(TaskSorting.date),
        ['banana', 'cherry', 'date', 'Apple'],
        reason: 'a day without a time first on it, none last',
      );
      expect(sorted(TaskSorting.deadline), [
        'Apple',
        'date',
        'cherry',
        'banana',
      ]);
      expect(sorted(TaskSorting.priority), [
        'banana',
        'date',
        'cherry',
        'Apple',
      ]);
    },
  );

  group('groups', () {
    test('by date: overdue, each day, no date last', () {
      final groups = groupTasks(
        [
          task('later', day: today.plus(3)),
          task('none'),
          task('past', day: today.plus(-2)),
          task('now', day: today),
        ],
        TaskGrouping.date,
        today: today,
      );
      expect(
        [for (final g in groups) g.key],
        [
          const OverdueGroup(),
          const DayGroup(today),
          DayGroup(today.plus(3)),
          const DayGroup(null),
        ],
      );
      expect(ids(groups.first.tasks), ['past']);
    });

    test('by priority, P1 first; by label, a task under each of its '
        'labels, those without last', () {
      final tasks = [
        task('low'),
        task('high', priority: Priority.p1, labels: ['b', 'a']),
        task('mid', priority: Priority.p3, labels: ['a']),
      ];
      expect(
        [
          for (final g in groupTasks(
            tasks,
            TaskGrouping.priority,
            today: today,
          ))
            (g.key, ids(g.tasks).join(',')),
        ],
        [
          (const PriorityGroup(Priority.p1), 'high'),
          (const PriorityGroup(Priority.p3), 'mid'),
          (const PriorityGroup(Priority.none), 'low'),
        ],
      );
      expect(
        [
          for (final g in groupTasks(
            tasks,
            TaskGrouping.label,
            today: today,
            labelOrder: ['a', 'b'],
          ))
            (g.key, ids(g.tasks).join(',')),
        ],
        [
          (const LabelGroup('a'), 'high,mid'),
          (const LabelGroup('b'), 'high'),
          (const LabelGroup(null), 'low'),
        ],
      );
    });

    test('by deadline, as by date', () {
      final groups = groupTasks(
        [task('a', deadline: today), task('b')],
        TaskGrouping.deadline,
        today: today,
      );
      expect(
        [for (final g in groups) g.key],
        [
          const DayGroup(today),
          const DayGroup(null),
        ],
      );
    });
  });

  group("a table's columns (D36)", () {
    test('move along, stopping at the ends', () {
      const view = ProjectView();

      expect(
        view.movingColumn(TaskColumn.date, 1).columns.take(3),
        [TaskColumn.task, TaskColumn.deadline, TaskColumn.date],
      );
      expect(view.movingColumn(TaskColumn.task, -1), view);
      expect(view.movingColumn(TaskColumn.labels, 1), view);
      expect(view.movingColumn(TaskColumn.created, 1), view);
    });

    test('hide, and come back last', () {
      final hidden = const ProjectView().withColumn(
        TaskColumn.date,
        shown: false,
      );

      expect(hidden.columns, isNot(contains(TaskColumn.date)));
      expect(
        hidden.withColumn(TaskColumn.date, shown: true).columns.last,
        TaskColumn.date,
      );
    });

    test('sort or filter only where they say so', () {
      expect(TaskColumn.labels.sorting, isNull);
      expect(TaskColumn.description.sorting, isNull);
      expect(TaskColumn.task.sorting, TaskSorting.name);
      expect(TaskColumn.task.filters, isFalse);
      expect(TaskColumn.description.filters, isFalse);
      expect(TaskColumn.labels.filters, isTrue);
    });

    test('sorting descending keeps tasks without a value last', () {
      OpenTask task(String id, {Day? deadline}) => (
        id: id,
        content: TaskContent(title: id, projectId: 'p', deadline: deadline),
      );
      const view = ProjectView(
        sorting: TaskSorting.deadline,
        descending: true,
      );
      final tasks = [
        task('none'),
        task('early', deadline: const Day(2026, 11, 1)),
        task('late', deadline: const Day(2026, 11, 9)),
      ]..sort(view.compare);

      expect(tasks.map((t) => t.id), ['late', 'early', 'none']);
    });
  });

  group('whose tasks it keeps (ADR 0052, D9)', () {
    OpenTask shared(String id, {String? to}) => (
      id: id,
      content: TaskContent(title: id, projectId: 'shared', assigneeId: to),
    );
    final tasks = [
      task('own'),
      shared('mine', to: 'm-me'),
      shared('nobody'),
      shared('theirs', to: 'm-bob'),
    ];
    Whose whose(TaskContent content) => whoseIn(
      content,
      me: switch (content.projectId) {
        'shared' => (member: 'm-me'),
        _ => null,
      },
    );
    List<String> kept(AssigneeFilter? assignees, {AssigneeFilter? fallback}) =>
        ids([
          for (final t in tasks)
            if (ProjectView(assignees: assignees).shows(
              t.content,
              id: t.id,
              today: today,
              weekStart: weekStart,
              whose: whose,
              assigneesByDefault: fallback ?? AssigneeFilter.everyone,
            ))
              t,
        ]);

    test("each choice; a task of one's own project is one's own", () {
      expect(kept(AssigneeFilter.me), ['own', 'mine']);
      expect(kept(AssigneeFilter.meAndUnassigned), ['own', 'mine', 'nobody']);
      expect(kept(AssigneeFilter.others), ['theirs']);
      expect(kept(AssigneeFilter.everyone), [
        'own',
        'mine',
        'nobody',
        'theirs',
      ]);
    });

    test("unchosen, the view's own default: Everyone in a project, Me and "
        'unassigned in Today and Upcoming', () {
      expect(kept(null), ['own', 'mine', 'nobody', 'theirs']);
      expect(
        kept(null, fallback: AssigneeFilter.meAndUnassigned),
        ['own', 'mine', 'nobody'],
      );
    });

    test("where the person's membership wasn't read yet, a task assigned to "
        "someone counts as theirs, not the person's", () {
      expect(
        whoseIn(shared('x', to: 'm-me').content, me: (member: null)),
        Whose.others,
      );
      expect(
        whoseIn(shared('x').content, me: (member: null)),
        Whose.unassigned,
      );
    });

    test("without anyone to ask, every task is one's own", () {
      expect(
        const ProjectView(assignees: AssigneeFilter.others).shows(
          tasks[3].content,
          id: 'theirs',
          today: today,
          weekStart: weekStart,
        ),
        isFalse,
      );
    });
  });
}
