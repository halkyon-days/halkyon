/// A reminder as the system shows it (ADR 0033, D5): its notification's
/// `id`, when, and its words; the task it is of, which a tap opens
/// (Halkyon's ADR 0054, D8), none where not known.
typedef ReminderNotice = ({
  int id,
  DateTime at,
  String title,
  String body,
  String? taskId,
});

/// What a sync brought on a task of the person's in a shared project, as
/// the system shows it at once (ADR 0052, D11; ADR 0054, D8): its
/// notification's `id`, the task, and its words.
typedef TaskNotice = ({int id, String taskId, String title, String body});

/// Where the device's reminders go: the system's notifications, scheduled
/// on the device alone, since the instance can read no task (D5).
abstract interface class ReminderGateway() {
  /// Makes [notices] the reminders scheduled, those scheduled before and no
  /// longer among them cancelled (but those snoozed); [channel] names their
  /// kind where the system lists it (Android's notification channels), and
  /// [snooze] how long a reminder is snoozed for and the action's words
  /// (D4), where the system offers it.
  Future<void> replace(
    List<ReminderNotice> notices, {
    required String channel,
    ({int minutes, String label})? snooze,
  });

  /// Shows [notices] now, each in place of one shown before for its task,
  /// in the channel [channel] names, apart from the reminders (ADR 0054,
  /// D8).
  Future<void> show(List<TaskNotice> notices, {required String channel});

  /// The task of each notification tapped, a reminder's or a notice's,
  /// which the app opens (Halkyon's ADR 0054, D8): the one that started
  /// the app first, to whoever listens first.
  Stream<String> get openedTasks;

  /// Whether the app may show notifications now (ADR 0033, D31): on
  /// Android 13 on, iOS and macOS not until the person allows it.
  Future<bool> notificationsAllowed();

  /// Asks the person to let the app show notifications, where the system
  /// asks; whether it may.
  Future<bool> askPermission();

  /// Opens the system's notification settings of the app, where the person
  /// turns them on once the system no longer asks (D31).
  Future<void> openSettings();
}

/// No reminders at all: a device or test without notifications.
class const NoReminders() implements ReminderGateway {
  @override
  Future<void> replace(
    List<ReminderNotice> notices, {
    required String channel,
    ({int minutes, String label})? snooze,
  }) async {}

  @override
  Future<void> show(
    List<TaskNotice> notices, {
    required String channel,
  }) async {}

  @override
  Stream<String> get openedTasks => const Stream.empty();

  /// Nothing to turn on: nothing is shown either way.
  @override
  Future<bool> notificationsAllowed() async => true;

  @override
  Future<bool> askPermission() async => false;

  @override
  Future<void> openSettings() async {}
}
