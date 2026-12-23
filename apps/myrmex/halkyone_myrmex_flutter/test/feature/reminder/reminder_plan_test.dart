import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/model/reminder_plan.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/repeat.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';

/// Which reminders a device schedules (ADR 0033, D5): each open task's,
/// before its time, from now on, the nearest first, as many as the system
/// keeps.
void main() {
  final now = DateTime(2026, 11, 2, 8);
  const today = Day(2026, 11, 2);

  StoredTask task(
    String id, {
    TaskDate? date,
    List<int> reminders = const [30],
    List<ReminderTime> reminderTimes = const [],
    DateTime? completedAt,
  }) => StoredTask(
    id,
    TaskContent(
      title: 'Task $id',
      projectId: 'p',
      date: date,
      reminders: reminders,
      reminderTimes: reminderTimes,
      completedAt: completedAt,
    ),
  );

  test('each reminder of an open task with a time, before it, the nearest '
      'first', () {
    final plan = planReminders([
      task(
        'a',
        date: const TaskDate(today, time: 10 * 60),
        reminders: [0, 30],
      ),
      task('b', date: const TaskDate(Day(2026, 11, 3), time: 9 * 60)),
    ], now: now);
    expect(
      [for (final r in plan) (r.taskId, r.at, r.minutesBefore)],
      [
        ('a', DateTime(2026, 11, 2, 9, 30), 30),
        ('a', DateTime(2026, 11, 2, 10), 0),
        ('b', DateTime(2026, 11, 3, 8, 30), 30),
      ],
    );
    expect(plan.first.title, 'Task a');
    expect(plan.first.time, 10 * 60);
  });

  test('none for a task done, without a time, past, locked, or too far '
      'ahead', () {
    final plan = planReminders([
      task(
        'done',
        date: const TaskDate(today, time: 10 * 60),
        completedAt: now,
      ),
      task('day only', date: const TaskDate(today)),
      task('undated'),
      task('past', date: const TaskDate(today, time: 8 * 60)),
      const StoredTask('locked', null),
      task('far', date: const TaskDate(Day(2027, 3, 1), time: 9 * 60)),
      task('soon', date: const TaskDate(today, time: 8 * 60 + 10)),
    ], now: now);
    expect([for (final r in plan) r.taskId], isEmpty);
  });

  test('a recurring task reminds before its next time alone', () {
    final plan = planReminders([
      task(
        'daily',
        date: const TaskDate(
          today,
          time: 9 * 60,
          repeat: Repeat(RepeatUnit.day),
        ),
        reminders: [0],
      ),
    ], now: now);
    expect([for (final r in plan) r.at], [DateTime(2026, 11, 2, 9)]);
  });

  test('no more than the limit, the nearest kept', () {
    final plan = planReminders(
      [
        for (var i = 1; i <= 5; i++)
          task('$i', date: TaskDate(today.plus(i), time: 9 * 60)),
      ],
      now: now,
      limit: 3,
    );
    expect([for (final r in plan) r.taskId], ['1', '2', '3']);
  });

  test('a reminder at a time of its own (D18), whatever the date, among '
      'the others by when it comes', () {
    final plan = planReminders([
      task(
        'timed',
        date: const TaskDate(today, time: 10 * 60),
        reminders: [0],
        reminderTimes: const [ReminderTime(today, 9 * 60)],
      ),
      task(
        'undated',
        reminders: const [],
        reminderTimes: const [
          ReminderTime(today, 13 * 60),
          ReminderTime(today, 14 * 60),
          ReminderTime(today, 7 * 60),
        ],
      ),
      task(
        'day only',
        date: const TaskDate(Day(2026, 11, 5)),
        reminderTimes: const [ReminderTime(Day(2026, 11, 3), 8 * 60 + 30)],
      ),
      task(
        'done',
        completedAt: now,
        reminderTimes: const [ReminderTime(today, 12 * 60)],
      ),
    ], now: now);
    expect(
      [for (final r in plan) (r.taskId, r.at, r.minutesBefore, r.time)],
      [
        ('timed', DateTime(2026, 11, 2, 9), null, 10 * 60),
        ('timed', DateTime(2026, 11, 2, 10), 0, 10 * 60),
        ('undated', DateTime(2026, 11, 2, 13), null, null),
        ('undated', DateTime(2026, 11, 2, 14), null, null),
        ('day only', DateTime(2026, 11, 3, 8, 30), null, null),
      ],
      reason: 'the one at 7:00 is past',
    );
    expect(
      plan.map((r) => r.id).toSet(),
      hasLength(plan.length),
      reason: "each its own notification, apart from the task's others",
    );
  });

  test("a reminder's ID is the same on every plan, and differs between a "
      "task's reminders and between tasks", () {
    PlannedReminder only(String id, int before) => planReminders([
      task(
        id,
        date: const TaskDate(today, time: 12 * 60),
        reminders: [before],
      ),
    ], now: now).single;
    expect(only('a', 30).id, only('a', 30).id);
    expect(only('a', 30).id, isNot(only('a', 0).id));
    expect(only('a', 30).id, isNot(only('b', 30).id));
    expect(only('a', 30).id, inInclusiveRange(0, 0x7fffffff));
  });
}
