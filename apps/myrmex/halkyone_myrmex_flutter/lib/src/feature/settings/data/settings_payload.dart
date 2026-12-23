import 'dart:typed_data';

import 'package:halkyone_myrmex_flutter/src/core/sealed/json_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/project_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_view.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/model/myrmex_settings.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';

/// The schema of the settings' payload this app writes and reads.
const settingsSchemaVersion = 1;

/// [settings] as their row's payload, before sealing: only what differs
/// from how Todo starts, by names.
ByteData encodeSettings(MyrmexSettings settings) =>
    encodeJson(settingsSchemaVersion, {
      if (!settings.upcoming.isDefault)
        'upcoming': _encodeUpcoming(settings.upcoming),
      if (settings.today != const TodayView())
        'today': {
          if (settings.today.layout != TodayLayout.list)
            'layout': settings.today.layout.name,
          if (!settings.today.plan) 'plan': false,
          if (settings.today.assignees case final assignees?)
            'assignees': assignees.name,
        },
      if (settings.tasks != const TaskSettings())
        'tasks': {
          'weekStart': ?settings.tasks.weekStart,
          if (!settings.tasks.resetSubTasks) 'resetSubTasks': false,
        },
      if (settings.reminders != const ReminderSettings())
        'reminders': {
          'automatic': ?settings.reminders.automatic,
          if (settings.reminders.snooze != const ReminderSettings().snooze)
            'snooze': settings.reminders.snooze,
        },
      if (settings.goals != const GoalSettings())
        'goals': {
          'daily': settings.goals.daily,
          'weekly': settings.goals.weekly,
          'daysOff': (settings.goals.daysOff.toList()..sort()),
          'vacations': [
            for (final vacation in settings.goals.vacations)
              {'from': '${vacation.from}', 'to': ?vacation.to?.toString()},
          ],
          'celebrated': ?settings.goals.celebrated?.toString(),
        },
      if (settings.weatherPlace case final place?)
        'weather': {'place': encodeLocation(place)},
    });

Map<String, Object?> _encodeUpcoming(UpcomingView view) => {
  if (view.layout != UpcomingLayout.agenda) 'layout': view.layout.name,
  if (view.coloring != TaskColoring.priority) 'coloring': view.coloring.name,
  ...encodeView(view.filters),
};

/// The settings [payload] holds, opened; null for a newer schema or one it
/// can't read. A value this version doesn't know reads as at first.
MyrmexSettings? decodeSettings(ByteData payload) => decodeJson(
  payload,
  version: settingsSchemaVersion,
  name: 'Settings',
  read: (json) => MyrmexSettings(
    upcoming: _decodeUpcoming(json['upcoming']),
    today: _decodeToday(json['today']),
    tasks: _decodeTasks(json['tasks']),
    reminders: _decodeReminders(json['reminders']),
    goals: _decodeGoals(json['goals']),
    weatherPlace: _decodeWeatherPlace(json['weather']),
  ),
);

/// The place of the forecast (D40); none where it can't be read, as any
/// setting this version doesn't understand reads as at first.
TaskLocation? _decodeWeatherPlace(Object? json) {
  if (json case {'place': final Object place}) {
    try {
      return decodeLocation(place);
    } on FormatException {
      return null;
    }
  }
  return null;
}

GoalSettings _decodeGoals(Object? json) {
  if (json is! Map<String, Object?>) {
    return const GoalSettings();
  }
  int goal(String key, int fallback) => switch (json[key]) {
    final int count when count > 0 => count,
    _ => fallback,
  };
  Day? day(Object? text) => text is String ? Day.tryParse(text) : null;
  const first = GoalSettings();
  return GoalSettings(
    daily: goal('daily', first.daily),
    weekly: goal('weekly', first.weekly),
    daysOff: switch (json['daysOff']) {
      final List<Object?> days => {
        for (final day in days)
          if (day case final int weekday
              when weekday >= DateTime.monday && weekday <= DateTime.sunday)
            weekday,
      },
      _ => first.daysOff,
    },
    vacations: switch (json['vacations']) {
      final List<Object?> vacations => [
        for (final vacation in vacations)
          if (vacation case {'from': final from}
              when vacation is Map<String, Object?>)
            if (day(from) case final start?)
              Vacation(start, day(vacation['to'])),
      ],
      _ => const [],
    },
    celebrated: day(json['celebrated']),
  );
}

TodayView _decodeToday(Object? json) {
  if (json is! Map<String, Object?>) {
    return const TodayView();
  }
  return TodayView(
    layout: TodayLayout.values.asNameMap()[json['layout']] ?? TodayLayout.list,
    plan: json['plan'] != false,
    assignees: AssigneeFilter.values.asNameMap()[json['assignees']],
  );
}

TaskSettings _decodeTasks(Object? json) {
  if (json is! Map<String, Object?>) {
    return const TaskSettings();
  }
  return TaskSettings(
    weekStart: switch (json['weekStart']) {
      final int day when day >= DateTime.monday && day <= DateTime.sunday =>
        day,
      _ => null,
    },
    resetSubTasks: json['resetSubTasks'] != false,
  );
}

ReminderSettings _decodeReminders(Object? json) {
  if (json is! Map<String, Object?>) {
    return const ReminderSettings();
  }
  return ReminderSettings(
    automatic: switch (json['automatic']) {
      final int minutes when minutes >= 0 => minutes,
      _ => null,
    },
    snooze: switch (json['snooze']) {
      final int minutes when minutes > 0 => minutes,
      _ => const ReminderSettings().snooze,
    },
  );
}

UpcomingView _decodeUpcoming(Object? json) {
  if (json is! Map<String, Object?>) {
    return const UpcomingView();
  }
  return UpcomingView(
    layout:
        UpcomingLayout.values.asNameMap()[json['layout']] ??
        UpcomingLayout.agenda,
    coloring:
        TaskColoring.values.asNameMap()[json['coloring']] ??
        TaskColoring.priority,
    filters: decodeView(json),
  );
}
