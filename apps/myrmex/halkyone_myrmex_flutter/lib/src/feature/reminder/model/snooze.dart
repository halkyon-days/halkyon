import 'dart:convert';

import 'package:halkyone_myrmex_flutter/src/feature/reminder/data/reminder_gateway.dart';

/// How a reminder is snoozed (ADR 0033, D4): for so many `minutes`, the
/// action's `label`, and the `channel` its notification is in, all carried
/// in the notification, so that the system brings it back with the app
/// closed, where the person's settings don't open.
typedef ReminderSnooze = ({int minutes, String label, String channel});

/// The action a reminder's notification is snoozed with.
const snoozeAction = 'snooze';

/// How long a reminder may be snoozed for, in minutes (Settings' choices).
const snoozeChoices = [5, 10, 15, 30, 60];

/// The category of Apple's notifications snoozed for [minutes] (D4): their
/// actions are registered as the app starts, not given with each
/// notification, so there is one for each of [snoozeChoices]; none for
/// another length, which gets no Snooze there.
String? snoozeCategory(int minutes) =>
    snoozeChoices.contains(minutes) ? 'reminder-snooze-$minutes' : null;

/// Apple's categories (D4), each with its Snooze action's words from
/// [labelOf].
List<({String id, String label})> snoozeCategories(
  String Function(int minutes) labelOf,
) => [
  for (final minutes in snoozeChoices)
    (id: snoozeCategory(minutes)!, label: labelOf(minutes)),
];

/// What Snooze's button carries on Windows (D4), which hands back the
/// button's arguments alone: the action, the notification's [id] and its
/// [payload].
String windowsSnoozeArguments({required int id, required String payload}) =>
    '$snoozeAction:$id:$payload';

/// The notification snoozed, where a response says Snooze was pressed: as
/// Android, Linux and Apple's systems say it, [actionId] the action with
/// the notification's [id] and [payload]; as Windows does, [actionId] the
/// button's arguments ([windowsSnoozeArguments]). None for anything else.
({int id, String payload})? snoozeOf({
  required String? actionId,
  required int? id,
  required String? payload,
}) {
  if (actionId == snoozeAction && payload != null) {
    return (id: id ?? 0, payload: payload);
  }
  if (actionId != null && actionId.startsWith('$snoozeAction:')) {
    final rest = actionId.substring(snoozeAction.length + 1);
    final colon = rest.indexOf(':');
    if (colon > 0) {
      if (int.tryParse(rest.substring(0, colon)) case final id?) {
        return (id: id, payload: rest.substring(colon + 1));
      }
    }
  }
  return null;
}

/// What a snoozable reminder's notification carries: its words and how it
/// is snoozed, and its task [taskId], which a tap opens (Halkyon's ADR
/// 0054, D8); [again] for one snoozed already, which the plan of the
/// person's reminders leaves alone.
String snoozePayload({
  required String title,
  required String body,
  required ReminderSnooze snooze,
  String? taskId,
  bool again = false,
}) => jsonEncode({
  't': title,
  'b': body,
  's': snooze.minutes,
  'l': snooze.label,
  'c': snooze.channel,
  'task': ?taskId,
  if (again) 'z': true,
});

/// What a notification of the task [taskId] carries that nothing snoozes:
/// a reminder without Snooze, a notice (Halkyon's ADR 0054, D8).
String taskPayload(String taskId) => jsonEncode({'task': taskId});

/// The task a notification's [payload] names, which a tap opens; none.
String? taskOfPayload(String? payload) => switch (_read(payload)?['task']) {
  final String taskId => taskId,
  _ => null,
};

/// The reminder that comes back when the notification [id] carrying
/// [payload] is snoozed [now]: the same words, the snooze later, under an
/// ID of its own (the same however often it is snoozed), snoozable again;
/// none for a payload that isn't a snoozable reminder's.
({ReminderNotice notice, ReminderSnooze snooze, String payload})? snoozed({
  required int id,
  required String? payload,
  required DateTime now,
}) {
  if (_read(payload)
      case {
        't': final String title,
        'b': final String body,
        's': final int minutes,
        'l': final String label,
        'c': final String channel,
      }
      when minutes > 0) {
    final snooze = (minutes: minutes, label: label, channel: channel);
    final again = _read(payload)!['z'] == true;
    final taskId = taskOfPayload(payload);
    return (
      notice: (
        id: again ? id : _snoozedId(id),
        at: now.add(Duration(minutes: minutes)),
        title: title,
        body: body,
        taskId: taskId,
      ),
      snooze: snooze,
      payload: snoozePayload(
        title: title,
        body: body,
        snooze: snooze,
        taskId: taskId,
        again: true,
      ),
    );
  }
  return null;
}

/// Whether [payload] is a snoozed reminder's.
bool isSnoozed(String? payload) => _read(payload)?['z'] == true;

Map<String, Object?>? _read(String? payload) {
  if (payload == null || payload.isEmpty) {
    return null;
  }
  try {
    return switch (jsonDecode(payload)) {
      final Map<String, Object?> map => map,
      _ => null,
    };
  } on FormatException {
    return null;
  }
}

/// The ID a snoozed reminder of the notification [id] comes back under,
/// apart from the planned ones (31 bits, as theirs).
int _snoozedId(int id) => (id ^ 0x2a5f3c11) & 0x7fffffff;
