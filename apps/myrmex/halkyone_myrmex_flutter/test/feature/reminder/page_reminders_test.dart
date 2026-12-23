import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/data/page_reminders.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/data/reminder_gateway.dart';

void main() {
  late FakePageNotifications notifications;
  setUp(() => notifications = FakePageNotifications());

  ReminderNotice notice(int id, DateTime at) =>
      (id: id, at: at, title: 'Task $id', body: 'Reminder', taskId: 't$id');

  test('a reminder shows at its time while the page is open', () {
    fakeAsync((async) {
      PageReminders(notifications).replace([
        notice(1, DateTime(2026, 11, 15, 9, 5)),
      ], channel: 'Task reminders');

      async.elapse(const Duration(minutes: 4));
      expect(notifications.shown, isEmpty);
      async.elapse(const Duration(minutes: 1));
      expect(notifications.shown, [
        (title: 'Task 1', body: 'Reminder', tag: 'reminder-1'),
      ]);
    }, initialTime: DateTime(2026, 11, 15, 9));
  });

  test("one whose time is past doesn't show", () {
    fakeAsync((async) {
      PageReminders(notifications).replace([
        notice(1, DateTime(2026, 11, 15, 8)),
      ], channel: '');
      async.elapse(const Duration(days: 1));
      expect(notifications.shown, isEmpty);
    }, initialTime: DateTime(2026, 11, 15, 9));
  });

  test('replacing them cancels those no longer among them', () {
    fakeAsync((async) {
      PageReminders(notifications)
        ..replace([
          notice(1, DateTime(2026, 11, 15, 10)),
          notice(2, DateTime(2026, 11, 15, 11)),
        ], channel: '')
        ..replace([notice(2, DateTime(2026, 11, 15, 11))], channel: '');
      async.elapse(const Duration(hours: 3));
      expect(notifications.shown.map((shown) => shown.tag), ['reminder-2']);
    }, initialTime: DateTime(2026, 11, 15, 9));
  });

  test('one weeks away shows at its time, though a browser fires a timer '
      'beyond about 24 days at once', () {
    fakeAsync((async) {
      PageReminders(notifications).replace([
        notice(1, DateTime(2027, 1, 15, 9)),
      ], channel: '');
      async.elapse(const Duration(days: 60));
      expect(notifications.shown, isEmpty);
      async.elapse(const Duration(days: 1, hours: 1));
      expect(notifications.shown, hasLength(1));
    }, initialTime: DateTime(2026, 11, 15, 9));
  });

  test('nothing shows where the browser may not notify', () {
    fakeAsync((async) {
      notifications.permission = false;
      PageReminders(notifications).replace([
        notice(1, DateTime(2026, 11, 15, 10)),
      ], channel: '');
      async.elapse(const Duration(hours: 2));
      expect(notifications.shown, isEmpty);
    }, initialTime: DateTime(2026, 11, 15, 9));
  });

  test('asks the browser, which says whether it may; there are no settings '
      'of its to open', () async {
    notifications.permission = false;
    final reminders = PageReminders(notifications);
    expect(await reminders.notificationsAllowed(), isFalse);
    notifications.grants = true;
    expect(await reminders.askPermission(), isTrue);
    expect(await reminders.notificationsAllowed(), isTrue);
    await reminders.openSettings();
  });
}

/// The browser's notifications as a test sets them: whether the page may
/// notify, whether asking grants it, and what it showed.
final class FakePageNotifications() implements PageNotifications {
  bool permission = true;
  bool grants = false;
  final shown = <({String title, String body, String tag})>[];

  @override
  bool get allowed => permission;

  @override
  Future<bool> ask() async => permission = permission || grants;

  @override
  void show(String title, {required String body, required String tag}) =>
      shown.add((title: title, body: body, tag: tag));
}
