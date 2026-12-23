import 'dart:typed_data';

import 'package:halkyone_myrmex_flutter/src/core/sealed/json_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/model/own_setting.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/project_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_payload.dart';

/// The schema this app writes a member's own rows in (ADR 0052, D5).
const ownSettingSchemaVersion = 1;

/// [setting] as its row's payload, before sealing: its kind and the
/// project's or task's ID with it, sealed as the rest, so the instance tells
/// neither.
ByteData encodeOwnSetting(OwnSetting setting) =>
    encodeJson(ownSettingSchemaVersion, switch (setting) {
      ProjectOwn() => {
        'kind': 'project',
        'of': setting.projectId,
        'position': setting.position,
        'parentId': ?setting.parentId,
        if (setting.favorite) 'favorite': true,
        if (!setting.view.isDefault) 'view': encodeView(setting.view),
        'calendarUrl': ?setting.calendarUrl,
      },
      TaskOwn() => {
        'kind': 'task',
        'of': setting.taskId,
        if (setting.labelIds.isNotEmpty) 'labelIds': setting.labelIds,
        if (setting.reminders.isNotEmpty) 'reminders': setting.reminders,
        if (setting.reminderTimes.isNotEmpty)
          'reminderTimes': [
            for (final at in setting.reminderTimes) encodeReminderTime(at),
          ],
        if (setting.triggers.isNotEmpty)
          'triggers': {
            for (final MapEntry(key: place, value: trigger)
                in setting.triggers.entries)
              place: trigger.name,
          },
        if (setting.hideDoneSubTasks) 'hideDoneSubTasks': true,
        if (setting.automaticGiven) 'automaticGiven': true,
      },
    });

/// The setting [payload] holds; null for one this app can't read.
OwnSetting? decodeOwnSetting(ByteData payload) => decodeJson(
  payload,
  version: ownSettingSchemaVersion,
  name: 'Own settings',
  read: (json) => switch (json) {
    {'kind': 'project', 'of': final String projectId} => ProjectOwn(
      projectId: projectId,
      position: (json['position'] as num? ?? 0).toDouble(),
      parentId: json['parentId'] as String?,
      favorite: json['favorite'] as bool? ?? false,
      view: decodeView(json['view']),
      calendarUrl: json['calendarUrl'] as String?,
    ),
    {'kind': 'task', 'of': final String taskId} => TaskOwn(
      taskId: taskId,
      labelIds: [
        for (final id in json['labelIds'] as List<Object?>? ?? const [])
          id! as String,
      ],
      reminders: [
        for (final before in json['reminders'] as List<Object?>? ?? const [])
          before! as int,
      ],
      reminderTimes: [
        for (final at in json['reminderTimes'] as List<Object?>? ?? const [])
          decodeReminderTime(at),
      ],
      triggers: {
        for (final MapEntry(key: place, value: trigger)
            in (json['triggers'] as Map<String, Object?>? ?? const {}).entries)
          place: LocationTrigger.values.byName(trigger! as String),
      },
      hideDoneSubTasks: json['hideDoneSubTasks'] as bool? ?? false,
      automaticGiven: json['automaticGiven'] == true,
    ),
    _ => throw const FormatException('Not an own setting'),
  },
);
