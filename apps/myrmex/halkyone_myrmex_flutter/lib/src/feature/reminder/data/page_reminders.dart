import 'dart:async';

import 'package:clock/clock.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/data/reminder_gateway.dart';

/// What a page asks of the browser's notifications
/// (`browser_notifications.dart`).
abstract interface class PageNotifications() {
  /// Whether the page may notify now.
  bool get allowed;

  /// Asks the person to let the page notify, where the browser still asks;
  /// whether it may.
  Future<bool> ask();

  /// Shows a notification, one per [tag]: shown again, it replaces the one
  /// before.
  void show(String title, {required String body, required String tag});
}

/// [ReminderGateway] in a browser (Halkyon's ADR 0046, D6): each reminder
/// shown at its time by the page itself, so only while the app is open in a
/// tab; the browser schedules nothing for a page, and Web Push would need
/// the instance to know when each is due. No Snooze: a page's notification
/// has no buttons.
class PageReminders(final PageNotifications _notifications)
    implements ReminderGateway {
  /// The longest a timer waits: a browser fires one of more than 2³¹
  /// milliseconds (about 24.8 days) at once, so reminders further away wait
  /// for a timer that looks again.
  static const _horizon = Duration(days: 20);

  var _notices = const <ReminderNotice>[];
  final _timers = <Timer>[];

  @override
  Future<void> replace(
    List<ReminderNotice> notices, {
    required String channel,
    ({int minutes, String label})? snooze,
  }) async {
    _notices = notices;
    _schedule();
  }

  /// None: a notification clicked brings the page to the front alone.
  @override
  Stream<String> get openedTasks => const Stream.empty();

  /// Shown while the page is open, each under its task's tag, so that the
  /// browser replaces one shown before.
  @override
  Future<void> show(
    List<TaskNotice> notices, {
    required String channel,
  }) async {
    if (!_notifications.allowed) {
      return;
    }
    for (final notice in notices) {
      _notifications.show(
        notice.title,
        body: notice.body,
        tag: 'notice-${notice.taskId}',
      );
    }
  }

  void _schedule() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
    final now = clock.now();
    var later = false;
    for (final notice in _notices) {
      final wait = notice.at.difference(now);
      if (wait.isNegative) {
        continue;
      }
      if (wait > _horizon) {
        later = true;
        continue;
      }
      _timers.add(Timer(wait, () => _show(notice)));
    }
    if (later) {
      _timers.add(Timer(_horizon, _schedule));
    }
  }

  void _show(ReminderNotice notice) {
    if (_notifications.allowed) {
      _notifications.show(
        notice.title,
        body: notice.body,
        tag: 'reminder-${notice.id}',
      );
    }
  }

  @override
  Future<bool> notificationsAllowed() async => _notifications.allowed;

  @override
  Future<bool> askPermission() => _notifications.ask();

  /// A page can't open the browser's settings of its site: Settings says
  /// where they are instead.
  @override
  Future<void> openSettings() async {}
}
