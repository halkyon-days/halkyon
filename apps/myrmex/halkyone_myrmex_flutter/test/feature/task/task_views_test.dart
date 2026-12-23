import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';

/// What Todo's lists show of the person's tasks (ADR 0033, D8).
void main() {
  const today = Day(2026, 11, 1);
  final done = DateTime(2026, 11, 1, 8);

  OpenTask task(
    String id, {
    String project = 'inbox',
    String? section,
    String? parent,
    double position = 0,
    Day? day,
    int? time,
    Priority priority = Priority.none,
    bool completed = false,
  }) => (
    id: id,
    content: TaskContent(
      title: id,
      projectId: project,
      sectionId: section,
      parentId: parent,
      position: position,
      date: day == null ? null : TaskDate(day, time: time),
      priority: priority,
      completedAt: completed ? done : null,
    ),
  );

  test("a project's list: its own tasks above its sections or in one, no "
      'sub-tasks, done ones only when asked, in their order', () {
    final tasks = [
      task('b', position: 2),
      task('a', position: 1),
      task('sub', parent: 'a'),
      task('in section', section: 's'),
      task('done', completed: true),
      task('elsewhere', project: 'home'),
    ];

    expect(tasksIn(tasks, 'inbox').map((t) => t.id), ['a', 'b']);
    expect(
      tasksIn(tasks, 'inbox', completed: true).map((t) => t.id),
      ['done', 'a', 'b'],
    );
    expect(tasksIn(tasks, 'inbox', sectionId: 's').map((t) => t.id), [
      'in section',
    ]);
    expect(subTasksOf(tasks, 'a').map((t) => t.id), ['sub']);
    expect(openCountIn(tasks, 'inbox'), 4);
  });

  test("Today: what is overdue, oldest first, never done ones; then today's, "
      'timed first by their time, then by priority', () {
    final tasks = [
      task('late', day: today.plus(-2)),
      task('later', day: today.plus(-1)),
      task('late but done', day: today.plus(-3), completed: true),
      task('any time', day: today),
      task('urgent', day: today, priority: Priority.p1),
      task('at 9', day: today, time: 9 * 60),
      task('at 7', day: today, time: 7 * 60),
      task('done today', day: today, completed: true),
      task('tomorrow', day: today.plus(1)),
      task('no date'),
    ];

    final (:overdue, :due) = todayOf(tasks, today);
    expect(overdue.map((t) => t.id), ['late', 'later']);
    expect(due.map((t) => t.id), ['at 7', 'at 9', 'urgent', 'any time']);
    expect(
      todayOf(tasks, today, completed: true).due.map((t) => t.id),
      contains('done today'),
    );
  });

  test('Upcoming: the overdue ones, then every day from today on, empty '
      'days kept', () {
    final tasks = [
      task('late', day: today.plus(-1)),
      task('today', day: today),
      task('in three days', day: today.plus(3)),
      task('too far', day: today.plus(30)),
    ];

    final (:overdue, :days) = upcomingOf(tasks, today, days: 5);
    expect(overdue.map((t) => t.id), ['late']);
    expect(
      [for (final (day, _) in days) day],
      [
        for (var i = 0; i < 5; i++) today.plus(i),
      ],
    );
    expect(
      [for (final (_, list) in days) list.map((t) => t.id).toList()],
      [
        ['today'],
        <String>[],
        <String>[],
        ['in three days'],
        <String>[],
      ],
    );
  });

  test('a task was added when its UUID v7 says, its first 48 bits the '
      'milliseconds since 1970; another ID says nothing', () {
    expect(
      addedAt('019a3e2f-8c00-7000-8000-000000000000'),
      DateTime.fromMillisecondsSinceEpoch(0x019a3e2f8c00),
    );
    expect(addedAt('not-an-id'), isNull);
    expect(addedAt('019a3e2f-8c00-4000-8000-000000000000'), isNull);
  });

  test("Today's Plan (D30): overdue, today's without a time to plan, and "
      "today's with a time, done ones left out; narrowed to the projects "
      'picked, none picked keeping all', () {
    final tasks = [
      task('late', day: today.plus(-2), time: 9 * 60),
      task('open', day: today, project: 'home'),
      task('nine', day: today, time: 9 * 60),
      task('eight', day: today, time: 8 * 60, project: 'home'),
      task('done', day: today, time: 7 * 60, completed: true),
      task('tomorrow', day: today.plus(1), time: 9 * 60),
      task('undated'),
    ];

    final plan = planOf(tasks, today);
    expect(plan.overdue.map((t) => t.id), ['late']);
    expect(plan.toPlan.map((t) => t.id), ['open']);
    expect(plan.timed.map((t) => t.id), ['eight', 'nine']);
    expect(plan.count, 4);
    expect(plan.noDate.map((t) => t.id), ['undated']);

    final home = planOf(tasks, today, projectIds: {'home'});
    expect(home.overdue, isEmpty);
    expect(home.toPlan.map((t) => t.id), ['open']);
    expect(home.timed.map((t) => t.id), ['eight']);
    expect(home.count, 2);
  });

  test('the Plan keeps the tasks of no day apart, uncounted (D34)', () {
    const today = Day(2026, 11, 5);
    OpenTask task(String id, {String? parentId, bool completed = false}) => (
      id: id,
      content: TaskContent(
        title: id,
        projectId: id == 'other' ? 'home' : 'inbox',
        parentId: parentId,
        completedAt: completed ? DateTime(2026, 11, 4) : null,
      ),
    );
    final tasks = [
      task('free'),
      task('other'),
      task('sub', parentId: 'free'),
      task('done', completed: true),
    ];

    final plan = planOf(tasks, today);
    expect([for (final task in plan.noDate) task.id], ['free', 'other']);
    expect(plan.count, 0);
    expect(plan.isEmpty, isFalse);
    expect(
      [
        for (final task in planOf(tasks, today, projectIds: {'home'}).noDate)
          task.id,
      ],
      ['other'],
    );
  });

  group('Given done and open tasks (Delete completed tasks; the '
      "developer's review, 9 Nov 2026),", () {
    final tasks = [
      task('open'),
      task('done', completed: true),
      task('done sub', parent: 'open', completed: true),
      task('done elsewhere', project: 'work', completed: true),
      task('done today', project: 'work', day: today, completed: true),
      task('done yesterday', day: today.plus(-1), completed: true),
      task('done next week', day: today.plus(7), completed: true),
      task('open today', day: today),
    ];
    List<String> ids(List<OpenTask> found) => [
      for (final task in found) task.id,
    ];

    test("then a project's are its done tasks, sub-tasks too.", () {
      expect(
        ids(completedIn(tasks, projectId: 'inbox')),
        unorderedEquals([
          'done',
          'done sub',
          'done yesterday',
          'done next week',
        ]),
      );
    });

    test("then Today's are the done tasks dated today.", () {
      expect(ids(completedIn(tasks, from: today, until: today)), [
        'done today',
      ]);
    });

    test("then Upcoming's are the done tasks dated from today on.", () {
      expect(
        ids(completedIn(tasks, from: today)),
        unorderedEquals(['done today', 'done next week']),
      );
    });
  });
}
