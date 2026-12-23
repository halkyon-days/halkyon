import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/feature/report/model/productivity.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/model/myrmex_settings.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';

/// Reporting (ADR 0033, D36), on what the tasks keep. 6 Nov 2026 is a Friday.
void main() {
  const today = Day(2026, 11, 6);
  const monday = Day(2026, 11, 2);
  const noDaysOff = GoalSettings(daily: 2, weekly: 5, daysOff: {});

  group('what was done', () {
    OpenTask task(String id, {DateTime? done, List<DateTime>? times}) => (
      id: id,
      content: TaskContent(
        title: id,
        projectId: 'p',
        completedAt: done,
        completions: times ?? const [],
      ),
    );

    test('counts a task done, and every time a recurring one was', () {
      final morning = DateTime(2026, 11, 6, 9);
      final tasks = [
        task('once', done: morning),
        task('open'),
        task(
          'daily',
          times: [DateTime(2026, 11, 5, 9), DateTime(2026, 11, 6, 8)],
        ),
      ];

      expect(completedPerDay(tasks), {
        const Day(2026, 11, 5): 1,
        const Day(2026, 11, 6): 2,
      });
      expect(
        completedEntries(tasks).map((entry) => entry.task.id),
        ['once', 'daily', 'daily'],
      );
    });

    test('counts, of a shared project, what the person did alone, by their '
        'membership, each time of a recurring task too (ADR 0052, D8)', () {
      final nine = DateTime(2026, 11, 6, 9);
      final eight = DateTime(2026, 11, 6, 8);
      OpenTask shared(String id, {String? by, Map<DateTime, String>? times}) =>
          (
            id: id,
            content: TaskContent(
              title: id,
              projectId: 'shared',
              completedAt: by == null && times != null ? null : nine,
              completedBy: by,
              completions: times?.keys.toList() ?? const [],
              completers: times ?? const {},
            ),
          );
      final tasks = [
        task('own', done: nine),
        shared('mine', by: 'm-me'),
        shared('theirs', by: 'm-bob'),
        shared('nobody said'),
        shared('daily', times: {eight: 'm-me', nine: 'm-bob'}),
      ];
      String? meIn(String projectId) => switch (projectId) {
        'shared' => 'm-me',
        _ => null,
      };
      bool counts(OpenTask task, String? by) =>
          switch (meIn(task.content.projectId)) {
            null => true,
            final me => by == me,
          };

      expect(
        completedEntries(tasks, counts: counts).map((entry) => entry.task.id),
        ['own', 'mine', 'daily'],
      );
      expect(completedPerDay(tasks, counts: counts), {today: 3});
    });

    test('lists the last days and weeks, nothing done as zero', () {
      final counts = {const Day(2026, 11, 5): 2, const Day(2026, 10, 27): 4};

      expect(lastDays(counts, today, 3), [
        (const Day(2026, 11, 4), 0),
        (const Day(2026, 11, 5), 2),
        (today, 0),
      ]);
      expect(lastWeeks(counts, monday, 2), [
        (const Day(2026, 10, 26), 4),
        (monday, 2),
      ]);
    });
  });

  group('the daily streak', () {
    test('counts the days in a row the goal was reached', () {
      final streak = dailyStreak(
        {
          const Day(2026, 11, 3): 2,
          const Day(2026, 11, 4): 3,
          const Day(2026, 11, 5): 2,
          today: 2,
        },
        noDaysOff,
        today,
      );

      expect(streak.current, 4);
      expect(streak.longest?.from, const Day(2026, 11, 3));
      expect(streak.longest?.to, today);
    });

    test('today not reached yet leaves it standing', () {
      expect(
        dailyStreak({const Day(2026, 11, 5): 2}, noDaysOff, today).current,
        1,
      );
    });

    test('a day missed ends it, and the longest stays', () {
      final streak = dailyStreak(
        {
          const Day(2026, 11, 1): 2,
          const Day(2026, 11, 2): 2,
          const Day(2026, 11, 4): 1,
          const Day(2026, 11, 5): 2,
        },
        noDaysOff,
        today,
      );

      expect(streak.current, 1);
      expect(streak.longest?.length, 2);
    });

    test('a day off breaks nothing, and counts where it was reached', () {
      // 1 Nov is a Sunday, 31 Oct a Saturday.
      const weekendOff = GoalSettings(daily: 2);
      final counts = {
        const Day(2026, 10, 30): 2,
        const Day(2026, 11, 1): 2,
        const Day(2026, 11, 2): 2,
      };

      expect(dailyStreak(counts, weekendOff, monday).current, 3);
    });

    test('a vacation over breaks nothing either', () {
      const away = GoalSettings(
        daily: 2,
        daysOff: {},
        vacations: [Vacation(Day(2026, 11, 2), Day(2026, 11, 4))],
      );
      final counts = {
        const Day(2026, 11, 1): 2,
        const Day(2026, 11, 5): 2,
      };

      expect(dailyStreak(counts, away, today).current, 2);
    });

    test('nothing done is no streak', () {
      expect(dailyStreak({}, noDaysOff, today), (current: 0, longest: null));
    });
  });

  group('the weekly streak', () {
    test('counts the weeks in a row, this one not breaking it', () {
      final counts = {
        const Day(2026, 10, 20): 5,
        const Day(2026, 10, 27): 3,
        const Day(2026, 10, 29): 2,
        today: 1,
      };

      expect(weeklyStreak(counts, noDaysOff, monday).current, 2);
    });

    test('a week short ends it', () {
      final counts = {const Day(2026, 10, 20): 5, today: 1};

      expect(weeklyStreak(counts, noDaysOff, monday).current, 0);
    });

    test('a week wholly away breaks nothing', () {
      const away = GoalSettings(
        weekly: 5,
        daysOff: {},
        vacations: [Vacation(Day(2026, 10, 26), Day(2026, 11, 1))],
      );

      expect(
        weeklyStreak({const Day(2026, 10, 20): 5}, away, monday).current,
        1,
      );
    });
  });

  group('a vacation', () {
    test('runs from the day it starts, and ends the day before', () {
      final away = const GoalSettings().withVacation(on: true, today: monday);
      expect(away.onVacation, isTrue);
      expect(away.isRestDay(today), isTrue);

      final back = away.withVacation(on: false, today: today);
      expect(back.onVacation, isFalse);
      expect(back.vacations, [
        const Vacation(monday, Day(2026, 11, 5)),
      ]);
      expect(back.isRestDay(today), isFalse);
    });

    test('ended the day it started leaves nothing behind', () {
      expect(
        const GoalSettings()
            .withVacation(on: true, today: today)
            .withVacation(on: false, today: today)
            .vacations,
        isEmpty,
      );
    });
  });
}
