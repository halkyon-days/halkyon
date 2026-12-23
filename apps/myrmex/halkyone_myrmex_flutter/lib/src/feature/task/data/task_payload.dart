import 'dart:typed_data';

import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/json_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/repeat.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/model/weather_needs.dart';

/// The schema of a task's payload this app writes and reads. It stays 1
/// as fields are added (ADR 0033, D17, D18): an older version reads a task
/// with them, and keeps them as it writes the task (its
/// [TaskContent.unknown]).
const taskSchemaVersion = 1;

/// The fields of a task's payload this version reads; any other is kept as
/// it was (D18).
const _known = {
  'schemaVersion',
  'title',
  'projectId',
  'description',
  'sectionId',
  'parentId',
  'position',
  'date',
  'deadline',
  'priority',
  'labelIds',
  'reminders',
  'reminderTimes',
  'locations',
  'weather',
  'completedAt',
  'completions',
  'hideDoneSubTasks',
  'assigneeId',
  'assignedBy',
  'completedBy',
  'completers',
};

/// [content] as its row's payload, before sealing: UTF-8 JSON, days as
/// `YYYY-MM-DD`, a time as minutes after midnight, a duration in minutes,
/// the priority as its number, when it was done in UTC; a recurrence (D7)
/// within its date, by its unit's name and only what differs from its
/// defaults; reminders at a time of their own as a day and minutes (D18);
/// locations (D32) with what differs from their defaults;
/// what a newer version wrote and this one doesn't know as it was, beneath
/// what this one writes.
ByteData encodeTask(TaskContent content) => encodeJson(taskSchemaVersion, {
  ...content.unknown,
  'title': content.title,
  'projectId': content.projectId,
  'description': ?writeNote(content.description),
  'sectionId': ?content.sectionId,
  'parentId': ?content.parentId,
  'position': content.position,
  if (content.date case final date?)
    'date': {
      'day': '${date.day}',
      'time': ?date.time,
      'minutes': ?date.duration?.inMinutes,
      if (date.repeat case final repeat?) 'repeat': _encodeRepeat(repeat),
    },
  if (content.deadline case final deadline?) 'deadline': '$deadline',
  if (content.priority != Priority.none) 'priority': content.priority.number,
  if (content.labelIds.isNotEmpty) 'labelIds': content.labelIds,
  if (content.reminders.isNotEmpty) 'reminders': content.reminders,
  if (content.reminderTimes.isNotEmpty)
    'reminderTimes': [
      for (final at in content.reminderTimes) encodeReminderTime(at),
    ],
  if (content.locations.isNotEmpty)
    'locations': [for (final at in content.locations) encodeLocation(at)],
  if (content.weather case final weather? when !weather.isEmpty)
    'weather': _encodeWeather(weather),
  if (content.completedAt case final at?)
    'completedAt': at.toUtc().toIso8601String(),
  if (content.completions.isNotEmpty)
    'completions': [
      for (final at in content.completions) at.toUtc().toIso8601String(),
    ],
  if (content.hideDoneSubTasks) 'hideDoneSubTasks': true,
  'assigneeId': ?content.assigneeId,
  'assignedBy': ?content.assignedBy,
  'completedBy': ?content.completedBy,
  if (content.completers.isNotEmpty)
    'completers': {
      for (final MapEntry(key: at, value: by) in content.completers.entries)
        at.toUtc().toIso8601String(): by,
    },
});

/// A location as a payload keeps it (D32): the task's, or the settings'
/// place of the forecast (D40).
Map<String, Object?> encodeLocation(TaskLocation location) => {
  'name': location.name,
  'lat': location.lat,
  'lon': location.lon,
  if (location.address.isNotEmpty) 'address': location.address,
  'osmType': ?location.osmType,
  'osmId': ?location.osmId,
  if (location.trigger != LocationTrigger.none)
    'trigger': location.trigger.name,
};

Map<String, Object?> _encodeWeather(WeatherNeeds needs) => {
  if (needs.dry) 'dry': true,
  if (needs.sunny) 'sunny': true,
  if (needs.calm) 'calm': true,
  'from': ?needs.from,
  'to': ?needs.to,
};

Map<String, Object?> _encodeRepeat(Repeat repeat) => {
  'unit': repeat.unit.name,
  if (repeat.every != 1) 'every': repeat.every,
  if (repeat.weekdays.isNotEmpty) 'weekdays': [...repeat.weekdays]..sort(),
  'monthDay': ?repeat.monthDay,
  'monthWeek': ?repeat.monthWeek,
  if (repeat.fromCompletion) 'fromCompletion': true,
  if (repeat.until case final until?) 'until': '$until',
  'left': ?repeat.left,
};

/// The task [payload] holds, opened; null for one of a newer schema or one
/// it can't read: a task is never read half, so one whose date can't be
/// read isn't read at all.
TaskContent? decodeTask(ByteData payload) => decodeJson(
  payload,
  version: taskSchemaVersion,
  name: 'Task',
  read: (json) => TaskContent(
    title: json['title']! as String,
    projectId: json['projectId']! as String,
    description: readNote(json['description']),
    sectionId: json['sectionId'] as String?,
    parentId: json['parentId'] as String?,
    position: (json['position'] as num?)?.toDouble() ?? 0,
    date: switch (json['date']) {
      final Map<String, Object?> date => _date(date),
      null => null,
      _ => throw const FormatException('date'),
    },
    deadline: switch (json['deadline']) {
      final String day => Day.tryParse(day) ?? (throw const FormatException()),
      null => null,
      _ => throw const FormatException('deadline'),
    },
    priority: Priority.ofNumber(json['priority'] as int?),
    labelIds: [
      for (final id in json['labelIds'] as List<Object?>? ?? const [])
        id! as String,
    ],
    completedAt: switch (json['completedAt']) {
      final String at => DateTime.parse(at).toLocal(),
      _ => null,
    },
    reminders: [
      for (final before in json['reminders'] as List<Object?>? ?? const [])
        switch (before) {
          final int minutes when minutes >= 0 => minutes,
          _ => throw const FormatException('reminders'),
        },
    ],
    reminderTimes: [
      for (final at in json['reminderTimes'] as List<Object?>? ?? const [])
        decodeReminderTime(at),
    ],
    locations: [
      for (final at in json['locations'] as List<Object?>? ?? const [])
        decodeLocation(at),
    ],
    weather: switch (json['weather']) {
      final Map<String, Object?> weather => _weather(weather),
      null => null,
      _ => throw const FormatException('weather'),
    },
    completions: [
      for (final at in json['completions'] as List<Object?>? ?? const [])
        DateTime.parse(at! as String).toLocal(),
    ],
    hideDoneSubTasks: json['hideDoneSubTasks'] as bool? ?? false,
    assigneeId: json['assigneeId'] as String?,
    assignedBy: json['assignedBy'] as String?,
    completedBy: json['completedBy'] as String?,
    completers: {
      for (final MapEntry(:key, :value)
          in (json['completers'] as Map<String, Object?>? ?? const {}).entries)
        DateTime.parse(key).toLocal(): value! as String,
    },
    unknown: {
      for (final MapEntry(:key, :value) in json.entries)
        if (!_known.contains(key)) key: value,
    },
  ),
);

/// A reminder at a time of its own as a task's payload keeps it.
Map<String, Object?> encodeReminderTime(ReminderTime at) => {
  'day': '${at.day}',
  'time': at.time,
};

/// A reminder at a time of its own as [encodeReminderTime] wrote it; throws
/// for one that isn't a day and a time within it.
ReminderTime decodeReminderTime(Object? json) {
  if (json case {'day': final String day, 'time': final int time}
      when time >= 0 && time < 24 * 60) {
    if (Day.tryParse(day) case final day?) {
      return ReminderTime(day, time);
    }
  }
  throw const FormatException('reminderTimes');
}

/// A location as [encodeLocation] wrote it (D32); throws for one that
/// isn't, so that its task isn't read half.
TaskLocation decodeLocation(Object? json) {
  if (json
      case {
        'name': final String name,
        'lat': final num lat,
        'lon': final num lon,
      }
      when lat.abs() <= 90 && lon.abs() <= 180) {
    final at = json as Map<String, Object?>;
    return TaskLocation(
      name: name,
      lat: lat.toDouble(),
      lon: lon.toDouble(),
      address: at['address'] as String? ?? '',
      osmType: at['osmType'] as String?,
      osmId: at['osmId'] as int?,
      trigger: switch (at['trigger']) {
        null => LocationTrigger.none,
        final String name =>
          LocationTrigger.values.asNameMap()[name] ??
              (throw const FormatException('trigger')),
        _ => throw const FormatException('trigger'),
      },
    );
  }
  throw const FormatException('locations');
}

/// The weather a task needs as [_encodeWeather] wrote it (D40); none where
/// it needs nothing. A temperature that isn't a number throws.
WeatherNeeds? _weather(Map<String, Object?> json) {
  double? degrees(Object? value) => switch (value) {
    final num celsius when celsius.isFinite => celsius.toDouble(),
    null => null,
    _ => throw const FormatException('weather'),
  };
  final needs = WeatherNeeds(
    dry: json['dry'] == true,
    sunny: json['sunny'] == true,
    calm: json['calm'] == true,
    from: degrees(json['from']),
    to: degrees(json['to']),
  );
  return needs.isEmpty ? null : needs;
}

TaskDate _date(Map<String, Object?> json) {
  final day = Day.tryParse(json['day']! as String);
  final time = json['time'] as int?;
  if (day == null || (time != null && (time < 0 || time >= 24 * 60))) {
    throw const FormatException('date');
  }
  return TaskDate(
    day,
    time: time,
    duration: switch (json['minutes']) {
      final int minutes => Duration(minutes: minutes),
      _ => null,
    },
    repeat: switch (json['repeat']) {
      final Map<String, Object?> repeat => _repeat(repeat),
      null => null,
      _ => throw const FormatException('repeat'),
    },
  );
}

/// A recurrence as [_encodeRepeat] wrote it; throws for one it can't
/// follow, so that its task isn't read half.
Repeat _repeat(Map<String, Object?> json) {
  final unit = RepeatUnit.values.byName(json['unit']! as String);
  final every = json['every'] as int? ?? 1;
  final weekdays = {
    for (final day in json['weekdays'] as List<Object?>? ?? const [])
      day! as int,
  };
  final monthDay = json['monthDay'] as int?;
  final monthWeek = json['monthWeek'] as int?;
  final left = json['left'] as int?;
  final until = switch (json['until']) {
    final String day => Day.tryParse(day) ?? (throw const FormatException()),
    null => null,
    _ => throw const FormatException('until'),
  };
  if (every < 1 ||
      weekdays.any((day) => day < 1 || day > 7) ||
      (monthDay != null && (monthDay < 1 || monthDay > 31)) ||
      (monthWeek != null &&
          monthWeek != -1 &&
          (monthWeek < 1 || monthWeek > 4)) ||
      (left != null && left < 0)) {
    throw const FormatException('repeat');
  }
  return Repeat(
    unit,
    every: every,
    weekdays: weekdays,
    monthDay: monthDay,
    monthWeek: monthWeek,
    fromCompletion: json['fromCompletion'] as bool? ?? false,
    until: until,
    left: left,
  );
}
