import 'package:flutter/foundation.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/data/reminder_gateway.dart';

/// Whether the device may show the reminders it plans (ADR 0033, D31): asked
/// for wherever a reminder is planned, typed in quick add, added by the
/// automatic reminder, chosen in a task's sheet or brought by sync, once an
/// app start, so that a person who refused isn't asked again and again
/// (Android itself stops asking after two refusals, iOS after one); and
/// while reminders are planned and notifications are off, Settings says so
/// ([off]) and offers to turn them on ([turnOn]).
///
/// One for the device, made with its [ReminderGateway]: the app start, not
/// the person, counts.
class NotificationAccess(final ReminderGateway _gateway)
    extends ChangeNotifier {
  bool _asked = false;
  bool _planned = false;
  bool? _allowed;

  /// Whether reminders are planned and the device may not show them.
  bool get off => _planned && _allowed == false;

  /// The plan holds reminders ([any]) or none: where it holds some, whether
  /// the device may notify is read again (the person may have changed it in
  /// the system's settings meanwhile), and where it may not, the person is
  /// asked, unless they were since the app started.
  Future<void> planned({required bool any}) async {
    if (any != _planned) {
      _planned = any;
      notifyListeners();
    }
    if (!any) {
      return;
    }
    final allowed = await _gateway.notificationsAllowed();
    if (allowed || _asked) {
      _set(allowed);
      return;
    }
    _asked = true;
    _set(await _gateway.askPermission());
  }

  /// Asks the person to let the app notify, where the system still asks;
  /// whether it may.
  Future<bool> ask() async {
    _asked = true;
    final allowed = await _gateway.askPermission();
    _set(allowed);
    return allowed;
  }

  /// Settings' Turn on: asks again, and where that doesn't allow it (refused
  /// again, or the system asks no more), opens the system's notification
  /// settings of the app, where the person can turn them on.
  Future<void> turnOn() async {
    if (!await ask()) {
      await _gateway.openSettings();
    }
  }

  void _set(bool allowed) {
    if (allowed != _allowed) {
      _allowed = allowed;
      notifyListeners();
    }
  }
}
