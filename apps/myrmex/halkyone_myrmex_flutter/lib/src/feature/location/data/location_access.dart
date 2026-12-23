import 'package:flutter/foundation.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_reminder_gateway.dart';

/// Whether the device may watch the places planned (ADR 0033, D32): while
/// places are planned and it may not, Settings says so ([off]) and offers
/// [turnOn], as `NotificationAccess` for notifications. Never asks by itself:
/// the person is told why first, as they choose a reminder.
class LocationReminderAccess(final LocationReminderGateway _gateway)
    extends ChangeNotifier {
  /// Whether this device can watch places at all: else none is offered.
  bool get available => _gateway.available;

  /// Whether the device's position may be read, for the map; asks if not
  /// yet, the app in use, where it can.
  Future<bool> position() async {
    final access = await _gateway.access();
    return access != LocationAccess.none ||
        await _gateway.askWhileInUse() != LocationAccess.none;
  }

  /// Whether the device may watch places now.
  Future<bool> allowed() async {
    final access = await _gateway.access();
    _set(access);
    return access == LocationAccess.always;
  }

  bool _planned = false;
  LocationAccess? _access;

  /// Whether places are planned and the device can't watch them.
  bool get off =>
      _planned && _access != null && _access != LocationAccess.always;

  /// The plan holds places ([any]) or none: what the device allows is read
  /// again, the person may have changed it in the system's settings.
  Future<void> planned({required bool any}) async {
    if (any != _planned) {
      _planned = any;
      notifyListeners();
    }
    if (any) {
      _set(await _gateway.access());
    }
  }

  /// Asks step by step, as Android has it: the position first, then at all
  /// times; whether the device may watch now.
  Future<bool> ask() async {
    var access = await _gateway.access();
    if (access == LocationAccess.none) {
      access = await _gateway.askWhileInUse();
    }
    if (access == LocationAccess.whileInUse) {
      access = await _gateway.askAlways();
    }
    _set(access);
    return access == LocationAccess.always;
  }

  /// Settings' Turn on: asks, and where the system asks no more, opens its
  /// settings of the app.
  Future<void> turnOn() async {
    if (!await ask()) {
      await _gateway.openSettings();
    }
  }

  void _set(LocationAccess access) {
    if (access != _access) {
      _access = access;
      notifyListeners();
    }
  }
}
