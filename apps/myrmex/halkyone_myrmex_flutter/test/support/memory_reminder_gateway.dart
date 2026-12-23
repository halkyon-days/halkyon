import 'dart:async';

import 'package:halkyone_myrmex_flutter/src/feature/reminder/data/reminder_gateway.dart';

/// The system's notifications in memory: what is scheduled, and whether the
/// person let the app show them.
class MemoryReminderGateway() implements ReminderGateway {
  /// What is scheduled now.
  List<ReminderNotice> scheduled = [];

  /// What was shown at once, oldest first (ADR 0054, D8), and the channel
  /// last named.
  final shown = <TaskNotice>[];
  String? shownChannel;

  /// How often the scheduled ones were replaced.
  int replaced = 0;

  /// How the scheduled ones are snoozed.
  ({int minutes, String label})? snooze;

  /// What the person answers when asked.
  bool allowed = true;

  /// Whether the app may notify now: not on a fresh install until the
  /// person is asked and allows it (Android 13 on, iOS, macOS), or allows
  /// it in the system's settings meanwhile.
  bool enabled = false;

  /// How often they were asked.
  int asked = 0;

  /// How often the system's notification settings of the app were opened.
  int openedSettings = 0;

  @override
  Future<void> replace(
    List<ReminderNotice> notices, {
    required String channel,
    ({int minutes, String label})? snooze,
  }) async {
    scheduled = [...notices];
    this.snooze = snooze;
    replaced++;
  }

  @override
  Future<void> show(List<TaskNotice> notices, {required String channel}) async {
    shown.addAll(notices);
    shownChannel = channel;
  }

  final _opened = StreamController<String>.broadcast();

  /// The person taps a notification of the task [taskId].
  void tap(String taskId) => _opened.add(taskId);

  @override
  Stream<String> get openedTasks => _opened.stream;

  @override
  Future<bool> notificationsAllowed() async => enabled;

  @override
  Future<bool> askPermission() async {
    asked++;
    return enabled = allowed;
  }

  @override
  Future<void> openSettings() async {
    openedSettings++;
  }
}
