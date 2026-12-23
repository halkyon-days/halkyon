import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_view.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/data/settings_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/model/myrmex_settings.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';

/// The person's settings as their row's payload (ADR 0033, D17): what
/// differs from how Todo starts, by names.
void main() {
  Map<String, Object?> written(MyrmexSettings settings) =>
      jsonDecode(utf8.decode(Uint8List.sublistView(encodeSettings(settings))))
          as Map<String, Object?>;

  ByteData payload(Object? value) =>
      ByteData.sublistView(Uint8List.fromList(utf8.encode(jsonEncode(value))));

  test('as at first, only the schema is written', () {
    expect(written(const MyrmexSettings()), {'schemaVersion': 1});
    expect(
      decodeSettings(encodeSettings(const MyrmexSettings())),
      const MyrmexSettings(),
    );
  });

  test('the place of the forecast (D40) reads back as it was set; one that '
      "can't be read is none", () {
    const settings = MyrmexSettings(
      weatherPlace: TaskLocation(
        name: 'Lindau',
        lat: 47.546,
        lon: 9.684,
        address: 'Bavaria',
      ),
    );
    expect(written(settings)['weather'], {
      'place': {
        'name': 'Lindau',
        'lat': 47.546,
        'lon': 9.684,
        'address': 'Bavaria',
      },
    });
    expect(decodeSettings(encodeSettings(settings)), settings);
    expect(
      decodeSettings(
        payload({
          'schemaVersion': 1,
          'weather': {
            'place': {'name': 'Nowhere', 'lat': 120, 'lon': 0},
          },
        }),
      ),
      const MyrmexSettings(),
    );
  });

  test('goals, days off and vacations read back as they were set', () {
    const settings = MyrmexSettings(
      goals: GoalSettings(
        daily: 3,
        weekly: 12,
        daysOff: {DateTime.sunday},
        vacations: [
          Vacation(Day(2026, 8, 1), Day(2026, 8, 14)),
          Vacation(Day(2026, 11, 1)),
        ],
        celebrated: Day(2026, 11, 6),
      ),
    );

    expect(decodeSettings(encodeSettings(settings)), settings);
  });

  test('a goal of nothing or a weekday out of range reads as at first', () {
    expect(
      decodeSettings(
        payload({
          'schemaVersion': 1,
          'goals': {
            'daily': 0,
            'weekly': -2,
            'daysOff': [9, DateTime.monday],
            'vacations': [
              {'from': 'soon'},
              3,
            ],
          },
        }),
      )?.goals,
      const GoalSettings(daysOff: {DateTime.monday}),
    );
  });

  test("Upcoming's Display reads back as it was set", () {
    const settings = MyrmexSettings(
      upcoming: UpcomingView(
        layout: UpcomingLayout.threeDay,
        coloring: TaskColoring.project,
        filters: ProjectView(
          completed: true,
          occurrences: true,
          sorting: TaskSorting.priority,
          deadline: DayRange.next7Days,
          priorities: {Priority.p1},
          labelIds: {'l1'},
        ),
      ),
    );
    expect(decodeSettings(encodeSettings(settings)), settings);
    expect(written(settings)['upcoming'], {
      'layout': 'threeDay',
      'coloring': 'project',
      'completed': true,
      'occurrences': true,
      'sorting': 'priority',
      'deadline': 'next7Days',
      'priorities': ['p1'],
      'labelIds': ['l1'],
    });
  });

  test('a value this version does not know reads as at first; a newer '
      'schema not at all', () {
    expect(
      decodeSettings(
        payload({
          'schemaVersion': 1,
          'upcoming': {'layout': 'week', 'coloring': 'mood', 'completed': true},
        }),
      ),
      const MyrmexSettings(
        upcoming: UpcomingView(filters: ProjectView(completed: true)),
      ),
    );
    expect(decodeSettings(payload({'schemaVersion': 2})), isNull);
  });

  test("Today's Display and whether its Plan stands beside the day read "
      'back as they were set (D30); an unknown layout as at first', () {
    const settings = MyrmexSettings(
      today: TodayView(layout: TodayLayout.calendar, plan: false),
    );
    expect(decodeSettings(encodeSettings(settings)), settings);
    expect(written(settings)['today'], {'layout': 'calendar', 'plan': false});
    expect(const MyrmexSettings().today.plan, isTrue, reason: 'open at first');
    expect(
      decodeSettings(
        payload({
          'schemaVersion': 1,
          'today': {'layout': 'board'},
        }),
      ),
      const MyrmexSettings(),
    );
  });

  test('whose tasks Today and Upcoming keep read back as chosen, none '
      'chosen left out (ADR 0052, D9)', () {
    const settings = MyrmexSettings(
      today: TodayView(assignees: AssigneeFilter.everyone),
      upcoming: UpcomingView(
        filters: ProjectView(assignees: AssigneeFilter.me),
      ),
    );
    expect(decodeSettings(encodeSettings(settings)), settings);
    expect(written(settings)['today'], {'assignees': 'everyone'});
    expect(const TodayView(assignees: AssigneeFilter.me).isDefault, isFalse);
    expect(written(const MyrmexSettings()), {'schemaVersion': 1});
  });

  test("D4's settings of tasks and reminders read back as they were set", () {
    const settings = MyrmexSettings(
      tasks: TaskSettings(weekStart: DateTime.sunday, resetSubTasks: false),
      reminders: ReminderSettings(automatic: 30, snooze: 10),
    );
    expect(decodeSettings(encodeSettings(settings)), settings);
    expect(written(settings), {
      'schemaVersion': 1,
      'tasks': {'weekStart': 7, 'resetSubTasks': false},
      'reminders': {'automatic': 30, 'snooze': 10},
    });
    expect(
      decodeSettings(
        encodeSettings(
          const MyrmexSettings(reminders: ReminderSettings(automatic: 0)),
        ),
      ),
      const MyrmexSettings(reminders: ReminderSettings(automatic: 0)),
      reason: 'at the time itself is a reminder too',
    );
  });

  test('at first: the week from the language, sub-tasks reset, no automatic '
      'reminder, snoozed for 15 minutes', () {
    const settings = MyrmexSettings();
    expect(settings.tasks.weekStart, isNull);
    expect(settings.tasks.resetSubTasks, isTrue);
    expect(settings.reminders.automatic, isNull);
    expect(settings.reminders.snooze, 15);
  });

  test('values out of range read as at first', () {
    expect(
      decodeSettings(
        payload({
          'schemaVersion': 1,
          'tasks': {'weekStart': 9, 'resetSubTasks': 'yes'},
          'reminders': {'automatic': -5, 'snooze': 0},
        }),
      ),
      const MyrmexSettings(),
    );
  });
}
