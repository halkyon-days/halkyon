import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_calendar.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/repeat.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';

/// A project's Calendar (ADR 0033, D17): its overdue tasks, then each day
/// with its tasks and, where asked, the later times of repeating ones.
void main() {
  // Sunday, 1 Nov 2026.
  const today = Day(2026, 11, 1);

  OpenTask task(
    String id, {
    Day? day,
    int? time,
    Repeat? repeat,
    bool completed = false,
  }) => (
    id: id,
    content: TaskContent(
      title: id,
      projectId: 'p',
      completedAt: completed ? DateTime(2026, 11) : null,
      date: day == null ? null : TaskDate(day, time: time, repeat: repeat),
    ),
  );

  /// Each day's entries as `id` or, for a later time, `id*`.
  Map<Day, String> shown(ProjectCalendar calendar) => {
    for (final (day, entries) in calendar.days)
      if (entries.isNotEmpty)
        day: [
          for (final entry in entries)
            '${entry.task.id}${entry.occurrence ? '*' : ''}',
        ].join(','),
  };

  test('overdue first, then each day from today on with its tasks, those '
      'without a date and done overdue ones left out', () {
    final calendar = calendarOf(
      [
        task('none'),
        task('late', day: today.plus(-2)),
        task('done late', day: today.plus(-1), completed: true),
        task('later', day: today.plus(3)),
        task('now', day: today, time: 9 * 60),
        task('now early', day: today, time: 7 * 60),
        task('too far', day: today.plus(10)),
      ],
      today,
      days: 7,
    );
    expect([for (final t in calendar.overdue) t.id], ['late']);
    expect(calendar.days, hasLength(7));
    expect(calendar.days.first.$1, today);
    expect(shown(calendar), {
      today: 'now early,now',
      today.plus(3): 'later',
    });
  });

  test('a repeating task is shown on its later days only where asked', () {
    final daily = task(
      'daily',
      day: today,
      repeat: const Repeat(RepeatUnit.day),
    );
    expect(shown(calendarOf([daily], today, days: 3)), {today: 'daily'});
    expect(
      shown(calendarOf([daily], today, days: 3, occurrences: true)),
      {today: 'daily', today.plus(1): 'daily*', today.plus(2): 'daily*'},
    );
  });

  test('an overdue repeating task comes next after today, as done today it '
      'would; a done one, one counted out or one ended no further', () {
    final weekly = task(
      'weekly',
      day: today.plus(-3),
      repeat: const Repeat(RepeatUnit.week),
    );
    expect(
      shown(calendarOf([weekly], today, days: 14, occurrences: true)),
      {today.plus(4): 'weekly*', today.plus(11): 'weekly*'},
    );
    final twice = task(
      'twice',
      day: today,
      repeat: const Repeat(RepeatUnit.day, left: 2),
    );
    final until = task(
      'until',
      day: today,
      repeat: Repeat(RepeatUnit.day, until: today.plus(1)),
    );
    final done = task(
      'done',
      day: today,
      completed: true,
      repeat: const Repeat(RepeatUnit.day),
    );
    expect(
      shown(
        calendarOf(
          [twice, until, done],
          today,
          days: 7,
          occurrences: true,
        ),
      ),
      {
        today: 'done,twice,until',
        today.plus(1): 'twice*,until*',
        today.plus(2): 'twice*',
      },
    );
  });

  test('a later time is the task on that day, its ID kept', () {
    final calendar = calendarOf(
      [
        task(
          'daily',
          day: today,
          time: 6 * 60,
          repeat: const Repeat(RepeatUnit.day),
        ),
      ],
      today,
      days: 2,
      occurrences: true,
    );
    final later = calendar.days[1].$2.single;
    expect(later.occurrence, isTrue);
    expect(later.task.id, 'daily');
    expect(later.task.content.date?.day, today.plus(1));
    expect(later.task.content.date?.time, 6 * 60);
  });

  test('the days with open tasks, beyond those listed too, and with later '
      'times; not those with done ones only', () {
    final calendar = calendarOf(
      [
        task('a', day: today.plus(2)),
        task('b', day: today, completed: true),
        task('c', day: today.plus(5), repeat: const Repeat(RepeatUnit.day)),
        task('d', day: today.plus(40)),
      ],
      today,
      days: 7,
      occurrences: true,
    );
    expect(calendar.busy, {
      today.plus(2),
      today.plus(5),
      today.plus(6),
      today.plus(40),
    });
  });

  test("a day's tasks in another order where asked", () {
    final calendar = calendarOf(
      [
        task('b', day: today, time: 9 * 60),
        task('a', day: today, time: 10 * 60),
      ],
      today,
      days: 1,
      order: (x, y) => x.id.compareTo(y.id),
    );
    expect(shown(calendar), {today: 'a,b'});
  });

  group('a month as a grid (D17)', () {
    test('its weeks from the one with its first day to the one with its '
        'last, starting on the week’s first day', () {
      // November 2026 starts on a Sunday and ends on a Monday.
      expect(monthWeeks(const Day(2026, 11, 1), DateTime.monday), [
        const Day(2026, 10, 26),
        const Day(2026, 11, 2),
        const Day(2026, 11, 9),
        const Day(2026, 11, 16),
        const Day(2026, 11, 23),
        const Day(2026, 11, 30),
      ]);
      expect(monthWeeks(const Day(2026, 11, 20), DateTime.sunday), [
        const Day(2026, 11, 1),
        const Day(2026, 11, 8),
        const Day(2026, 11, 15),
        const Day(2026, 11, 22),
        const Day(2026, 11, 29),
      ]);
      // February 2027 fills four weeks from a Monday.
      expect(monthWeeks(const Day(2027, 2, 1), DateTime.monday), hasLength(4));
    });

    test('each day from its first to before its end with its tasks, past '
        'ones too, done ones where kept, by time', () {
      final days = monthOf(
        [
          task('none'),
          task('late', day: today.plus(-3)),
          task('done', day: today.plus(-1), completed: true),
          task('noon', day: today.plus(2), time: 12 * 60),
          task('morning', day: today.plus(2), time: 8 * 60),
          task('after', day: today.plus(30)),
        ],
        today,
        from: today.plus(-5),
        to: today.plus(30),
      );
      expect(days.keys.first, today.plus(-5));
      expect(days, hasLength(35));
      expect(
        {
          for (final MapEntry(:key, :value) in days.entries)
            if (value.isNotEmpty)
              key: [for (final entry in value) entry.task.id].join(','),
        },
        {
          today.plus(-3): 'late',
          today.plus(-1): 'done',
          today.plus(2): 'morning,noon',
        },
      );
    });

    test('later times of repeating tasks from today on alone, where asked', () {
      final weekly = task(
        'weekly',
        day: today.plus(-7),
        repeat: const Repeat(RepeatUnit.week),
      );
      expect(
        monthOf([weekly], today, from: today.plus(-14), to: today.plus(14))
            .values
            .expand((entries) => entries)
            .map((entry) => entry.task.content.date!.day),
        [today.plus(-7)],
      );
      final days = monthOf(
        [weekly],
        today,
        from: today.plus(-14),
        to: today.plus(14),
        occurrences: true,
      );
      final later = [
        for (final MapEntry(:key, :value) in days.entries)
          for (final entry in value)
            if (entry.occurrence) key,
      ];
      // Overdue a week, done today it would come a week on, then the
      // grid ends.
      expect(later, [today.plus(7)]);
    });
  });
}
