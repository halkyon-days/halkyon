import 'dart:async';
import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/data/reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/model/snooze.dart';
import 'package:timezone/timezone.dart' as tz;

/// A reminder snoozed from its notification while the app isn't running
/// (Android, iOS, ADR 0033, D4): scheduled again from what the
/// notification carries, in an isolate of its own, where nothing of the
/// person's opens.
@pragma('vm:entry-point')
Future<void> snoozeInBackground(NotificationResponse response) =>
    _scheduleSnoozed(FlutterLocalNotificationsPlugin(), response);

/// Schedules again the reminder [response] snoozed, where it says Snooze
/// was pressed ([snoozeOf]) and carries how.
Future<void> _scheduleSnoozed(
  FlutterLocalNotificationsPlugin plugin,
  NotificationResponse response, {
  void Function(
    ReminderNotice notice,
    NotificationDetails details,
    String payload,
  )?
  showLater,
}) async {
  final pressed = snoozeOf(
    actionId: response.actionId,
    id: response.id,
    payload: response.payload,
  );
  if (pressed == null) {
    return;
  }
  final back = snoozed(
    id: pressed.id,
    payload: pressed.payload,
    now: DateTime.now(),
  );
  if (back == null) {
    return;
  }
  final details = _details(
    back.snooze.channel,
    back.snooze,
    id: back.notice.id,
    payload: back.payload,
  );
  if (showLater != null) {
    showLater(back.notice, details, back.payload);
    return;
  }
  try {
    // Back at the minute too, where Android lets the app wake then
    // (USE_EXACT_ALARM, D31): an inexact alarm may come many minutes late
    // while the phone idles, longer than a short snooze lasts.
    final exact =
        await plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.canScheduleExactNotifications() ??
        true;
    await plugin.zonedSchedule(
      id: back.notice.id,
      title: back.notice.title,
      body: back.notice.body,
      scheduledDate: tz.TZDateTime.from(back.notice.at.toUtc(), tz.UTC),
      notificationDetails: details,
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      payload: back.payload,
    );
  } on Object catch (error) {
    log('Reminder not snoozed: $error', name: 'Reminders');
  }
}

/// How a reminder shows: in the channel [channel], high, private on a
/// locked screen; with the Snooze action where [snooze] is given (D4): on
/// Android and Linux given with it, on Apple's systems its category's
/// ([snoozeCategory]), on Windows a button carrying the notification's
/// [id] and [payload].
NotificationDetails _details(
  String channel,
  ReminderSnooze? snooze, {
  required int id,
  required String? payload,
}) => NotificationDetails(
  android: AndroidNotificationDetails(
    'reminders',
    channel,
    importance: Importance.high,
    priority: Priority.high,
    category: AndroidNotificationCategory.reminder,
    // Its title is the task's: not on a locked screen.
    visibility: NotificationVisibility.private,
    actions: [
      if (snooze != null) AndroidNotificationAction(snoozeAction, snooze.label),
    ],
  ),
  iOS: DarwinNotificationDetails(
    categoryIdentifier: switch (snooze) {
      final snooze? => snoozeCategory(snooze.minutes),
      null => null,
    },
  ),
  macOS: DarwinNotificationDetails(
    categoryIdentifier: switch (snooze) {
      final snooze? => snoozeCategory(snooze.minutes),
      null => null,
    },
  ),
  linux: LinuxNotificationDetails(
    actions: [
      if (snooze != null)
        LinuxNotificationAction(key: snoozeAction, label: snooze.label),
    ],
  ),
  windows: WindowsNotificationDetails(
    actions: [
      if ((snooze, payload) case (final snooze?, final payload?))
        WindowsAction(
          content: snooze.label,
          arguments: windowsSnoozeArguments(id: id, payload: payload),
        ),
    ],
  ),
);

/// The system's notifications through `flutter_local_notifications` (ADR
/// 0033, D5): scheduled with the system on Android, iOS, macOS and Windows,
/// so they come while the app is closed; on Linux, which schedules none,
/// shown by the running app alone.
///
/// Each is scheduled at its instant (in UTC): a task's time is its wall
/// clock, and the app plans again whenever it runs, so a device moved to
/// another zone has its reminders moved with it once the app is opened.
///
/// A reminder has a Snooze action (D4): the reminder comes back so many
/// minutes later, scheduled from what its notification carries
/// ([snoozePayload]); with the app closed too, on Android and iOS in an
/// isolate of the plugin's ([snoozeInBackground]), on macOS and Windows,
/// which launch the app with it, as it starts; on Linux only while the
/// app runs. The plan of the person's reminders leaves the snoozed ones
/// alone.
class SystemReminderGateway(final FlutterLocalNotificationsPlugin _plugin)
    implements ReminderGateway {
  final _timers = <int, Timer>{};

  /// The reminders snoozed while the app runs on Linux, which schedules
  /// none: shown by the app, as the planned ones.
  final _snoozedTimers = <int, Timer>{};

  final _opened = StreamController<String>.broadcast();

  /// The task of the notification that started the app, until someone
  /// listens.
  String? _launched;

  @override
  Stream<String> get openedTasks => Stream.multi((listener) {
    if (_launched case final taskId?) {
      _launched = null;
      listener.add(taskId);
    }
    final opened = _opened.stream.listen(listener.add);
    listener.onCancel = opened.cancel;
  });

  /// A notification's action, the app running, or tapped: its task opened
  /// (Halkyon's ADR 0054, D8), at once or, where it started the app
  /// ([launched]), once someone listens.
  Future<void> _respond(
    NotificationResponse response, {
    bool launched = false,
  }) async {
    final taskId = taskOfPayload(response.payload);
    if (taskId != null &&
        response.notificationResponseType ==
            NotificationResponseType.selectedNotification) {
      if (launched) {
        _launched = taskId;
      } else {
        _opened.add(taskId);
      }
      return;
    }
    await _scheduleSnoozed(
      _plugin,
      response,
      showLater: _linux ? _showLater : null,
    );
  }

  void _showLater(
    ReminderNotice notice,
    NotificationDetails details,
    String payload,
  ) {
    _snoozedTimers.remove(notice.id)?.cancel();
    _snoozedTimers[notice.id] = Timer(
      notice.at.difference(DateTime.now()),
      () {
        _snoozedTimers.remove(notice.id);
        unawaited(
          _plugin.show(
            id: notice.id,
            title: notice.title,
            body: notice.body,
            notificationDetails: details,
            payload: payload,
          ),
        );
      },
    );
  }

  /// Starts the plugin; [appName] and the Windows IDs name the app where the
  /// system shows whose a notification is, and [snoozeLabel] the Snooze
  /// action of Apple's categories, registered now, in the language the app
  /// starts in. A Snooze that launched the app is done now.
  static Future<SystemReminderGateway> create({
    required String appName,
    required String Function(int minutes) snoozeLabel,
  }) async {
    final plugin = FlutterLocalNotificationsPlugin();
    final categories = [
      for (final (:id, :label) in snoozeCategories(snoozeLabel))
        DarwinNotificationCategory(
          id,
          // Not to the foreground: on iOS snoozed in the background.
          actions: [DarwinNotificationAction.plain(snoozeAction, label)],
        ),
    ];
    late final SystemReminderGateway gateway;
    await plugin.initialize(
      onDidReceiveNotificationResponse: (response) =>
          unawaited(gateway._respond(response)),
      onDidReceiveBackgroundNotificationResponse: snoozeInBackground,
      settings: InitializationSettings(
        android: const AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Asked for once a reminder is planned (D31), not at start.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          notificationCategories: categories,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          notificationCategories: categories,
        ),
        linux: const LinuxInitializationSettings(defaultActionName: 'Open'),
        windows: WindowsInitializationSettings(
          appName: appName,
          appUserModelId: 'HalkyonDays.Myrmex',
          // Fixed for good: Windows knows the app's notifications by it.
          guid: 'b6f1a0c2-6f0e-4d0a-9a51-3c1f2e7d8a41',
        ),
      ),
    );
    gateway = SystemReminderGateway(plugin);
    final launch = await plugin.getNotificationAppLaunchDetails();
    if (launch case NotificationAppLaunchDetails(
      didNotificationLaunchApp: true,
      :final notificationResponse?,
    )) {
      await gateway._respond(notificationResponse, launched: true);
    }
    return gateway;
  }

  bool get _linux => defaultTargetPlatform == TargetPlatform.linux;

  @override
  Future<void> replace(
    List<ReminderNotice> notices, {
    required String channel,
    ({int minutes, String label})? snooze,
  }) async {
    final how = switch (snooze) {
      (:final minutes, :final label) => (
        minutes: minutes,
        label: label,
        channel: channel,
      ),
      null => null,
    };
    String? payloadOf(ReminderNotice notice) => switch (how) {
      final how? => snoozePayload(
        title: notice.title,
        body: notice.body,
        snooze: how,
        taskId: notice.taskId,
      ),
      null => switch (notice.taskId) {
        final taskId? => taskPayload(taskId),
        null => null,
      },
    };
    NotificationDetails detailsOf(ReminderNotice notice) =>
        _details(channel, how, id: notice.id, payload: payloadOf(notice));
    final ids = {for (final notice in notices) notice.id};
    if (_linux) {
      _replaceTimers(notices, detailsOf, payloadOf);
      return;
    }
    try {
      for (final pending in await _plugin.pendingNotificationRequests()) {
        // A snoozed one stays until it comes.
        if (!ids.contains(pending.id) && !isSnoozed(pending.payload)) {
          await _plugin.cancel(id: pending.id);
        }
      }
      final mode = await _exact()
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;
      for (final notice in notices) {
        await _plugin.zonedSchedule(
          id: notice.id,
          title: notice.title,
          body: notice.body,
          scheduledDate: tz.TZDateTime.from(notice.at.toUtc(), tz.UTC),
          notificationDetails: detailsOf(notice),
          androidScheduleMode: mode,
          payload: payloadOf(notice),
        );
      }
    } on Object catch (error) {
      log('Reminders not scheduled: $error', name: 'Reminders');
    }
  }

  @override
  Future<void> show(
    List<TaskNotice> notices, {
    required String channel,
  }) async {
    // Each comment a line of its own, all of them where it is opened out.
    NotificationDetails detailsOf(TaskNotice notice) => NotificationDetails(
      android: AndroidNotificationDetails(
        'shared_projects',
        channel,
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.social,
        // Its title is the task's: not on a locked screen.
        visibility: NotificationVisibility.private,
        styleInformation: BigTextStyleInformation(notice.body),
      ),
      linux: const LinuxNotificationDetails(),
    );
    try {
      for (final notice in notices) {
        await _plugin.show(
          id: notice.id,
          title: notice.title,
          body: notice.body,
          notificationDetails: detailsOf(notice),
          payload: taskPayload(notice.taskId),
        );
      }
    } on Object catch (error) {
      log('Notices not shown: $error', name: 'Reminders');
    }
  }

  /// Whether Android lets the app wake at the minute (ADR 0033, D31): on
  /// Android 13 on through `USE_EXACT_ALARM`, granted with the install to
  /// an app that reminds of what a person planned, on 12 and 12L through
  /// `SCHEDULE_EXACT_ALARM`, granted unless the person took it back (the
  /// manifest declares it up to API 32); `AlarmManager.canScheduleExactAlarms`
  /// is true with either. Elsewhere it always does.
  Future<bool> _exact() async {
    final android = _android;
    return android == null ||
        (await android.canScheduleExactNotifications() ?? false);
  }

  void _replaceTimers(
    List<ReminderNotice> notices,
    NotificationDetails Function(ReminderNotice notice) detailsOf,
    String? Function(ReminderNotice notice) payloadOf,
  ) {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    final now = DateTime.now();
    for (final notice in notices) {
      _timers[notice.id] = Timer(notice.at.difference(now), () {
        _timers.remove(notice.id);
        unawaited(
          _plugin.show(
            id: notice.id,
            title: notice.title,
            body: notice.body,
            notificationDetails: detailsOf(notice),
            payload: payloadOf(notice),
          ),
        );
      });
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _iOS => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  MacOSFlutterLocalNotificationsPlugin? get _macOS => _plugin
      .resolvePlatformSpecificImplementation<
        MacOSFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> notificationsAllowed() async {
    try {
      return switch (defaultTargetPlatform) {
        TargetPlatform.android =>
          await _android?.areNotificationsEnabled() ?? false,
        TargetPlatform.iOS =>
          (await _iOS?.checkPermissions())?.isEnabled ?? false,
        TargetPlatform.macOS =>
          (await _macOS?.checkPermissions())?.isEnabled ?? false,
        // Linux and Windows ask nothing of an app before it notifies.
        _ => true,
      };
    } on Object catch (error) {
      log('Notifications not known: $error', name: 'Reminders');
      // Not known: nothing asked, nothing said.
      return true;
    }
  }

  @override
  Future<void> openSettings() async {
    try {
      await switch (defaultTargetPlatform) {
        TargetPlatform.android => _android?.openAppNotificationSettings(),
        TargetPlatform.iOS => _iOS?.openAppNotificationSettings(),
        TargetPlatform.macOS => _macOS?.openAppNotificationSettings(),
        _ => null,
      };
    } on Object catch (error) {
      log('Notification settings not opened: $error', name: 'Reminders');
    }
  }

  @override
  Future<bool> askPermission() async {
    try {
      return switch (defaultTargetPlatform) {
        TargetPlatform.android =>
          await _android?.requestNotificationsPermission() ?? false,
        TargetPlatform.iOS =>
          await _iOS?.requestPermissions(alert: true, sound: true) ?? false,
        TargetPlatform.macOS =>
          await _macOS?.requestPermissions(alert: true, sound: true) ?? false,
        _ => true,
      };
    } on Object catch (error) {
      log('Notifications not allowed: $error', name: 'Reminders');
      return false;
    }
  }
}
