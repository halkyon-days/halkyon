import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/model/snooze.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/model/myrmex_settings.dart';

/// A reminder snoozed (ADR 0033, D4): what its notification carries, so
/// that the system can bring it back with the app closed, and what comes
/// back.
void main() {
  const reminder = (
    id: 41,
    at: null,
    title: 'Feed the dogs',
    body: 'Due at 06:00',
  );
  const snooze = (minutes: 10, label: 'Snooze 10 min', channel: 'Reminders');
  final now = DateTime.utc(2026, 11, 2, 5, 30);

  test('comes back as the same reminder, the snooze later, under an ID of '
      'its own, snoozable again', () {
    final payload = snoozePayload(
      title: reminder.title,
      body: reminder.body,
      snooze: snooze,
    );
    final back = snoozed(id: reminder.id, payload: payload, now: now)!;
    expect(back.notice.at, now.add(const Duration(minutes: 10)));
    expect(back.notice.title, 'Feed the dogs');
    expect(back.notice.body, 'Due at 06:00');
    expect(back.notice.id, isNot(reminder.id));
    expect(back.snooze, snooze);
    expect(isSnoozed(back.payload), isTrue);
    expect(isSnoozed(payload), isFalse);

    final again = snoozed(id: back.notice.id, payload: back.payload, now: now);
    expect(again!.notice.id, back.notice.id, reason: 'replaced, not doubled');
  });

  test("a notification names its task, a reminder's snoozed too, so that "
      'a tap opens it (ADR 0054, D8)', () {
    final payload = snoozePayload(
      title: reminder.title,
      body: reminder.body,
      snooze: snooze,
      taskId: 't1',
    );
    expect(taskOfPayload(payload), 't1');
    final back = snoozed(id: reminder.id, payload: payload, now: now)!;
    expect(back.notice.taskId, 't1');
    expect(taskOfPayload(back.payload), 't1');

    expect(taskOfPayload(taskPayload('t2')), 't2');
    expect(snoozed(id: 1, payload: taskPayload('t2'), now: now), isNull);
    expect(isSnoozed(taskPayload('t2')), isFalse);
    for (final none in [null, '', 'x', '{"task":1}', '[1]']) {
      expect(taskOfPayload(none), isNull);
    }
  });

  test('a payload not of a snoozable reminder brings nothing back', () {
    for (final payload in [null, '', 'x', '{"t":"a"}', '[1]']) {
      expect(snoozed(id: 1, payload: payload, now: now), isNull);
      expect(isSnoozed(payload), isFalse);
    }
  });

  group('the systems’ ways of saying Snooze was pressed (iOS, macOS, '
      'Windows)', () {
    final payload = snoozePayload(
      title: reminder.title,
      body: reminder.body,
      snooze: snooze,
    );

    test('Android’s, Linux’s and Apple’s: the action, with the '
        'notification’s ID and payload', () {
      expect(
        snoozeOf(actionId: snoozeAction, id: 41, payload: payload),
        (id: 41, payload: payload),
      );
    });

    test('Windows’: the button’s arguments alone, carrying both', () {
      final arguments = windowsSnoozeArguments(id: 41, payload: payload);
      expect(
        snoozeOf(actionId: arguments, id: null, payload: arguments),
        (id: 41, payload: payload),
      );
      expect(
        snoozed(id: 41, payload: payload, now: now)!.notice.id,
        snoozed(
          id: snoozeOf(actionId: arguments, id: null, payload: arguments)!.id,
          payload: payload,
          now: now,
        )!.notice.id,
        reason: 'snoozed under the same ID however it was pressed',
      );
    });

    test('anything else is no snooze: the notification tapped, another '
        'action, arguments broken', () {
      for (final (actionId, id) in [
        (null, 41),
        ('', 41),
        ('open', 41),
        (payload, null),
        ('$snoozeAction:', null),
        ('$snoozeAction:x:$payload', null),
      ]) {
        expect(
          snoozeOf(actionId: actionId, id: id, payload: payload),
          isNull,
          reason: '$actionId',
        );
      }
    });

    test('Apple’s categories: one for each length a snooze can be, its '
        'action named for it; none for another length', () {
      expect(snoozeChoices, contains(const ReminderSettings().snooze));
      final categories = snoozeCategories((minutes) => 'Snooze $minutes min');
      expect(categories.map((c) => c.id), [
        for (final minutes in snoozeChoices) snoozeCategory(minutes),
      ]);
      expect(
        categories.firstWhere((c) => c.id == snoozeCategory(10)).label,
        'Snooze 10 min',
      );
      expect(snoozeCategory(10), isNot(snoozeCategory(15)));
      expect(snoozeCategory(7), isNull);
    });
  });
}
