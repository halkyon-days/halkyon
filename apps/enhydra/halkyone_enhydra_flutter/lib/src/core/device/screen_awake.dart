import 'dart:developer';

import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen on while a sitting runs, where the person wants it
/// (ADR 0038, D6).
abstract interface class ScreenAwake() {
  /// Keeps the screen on, or lets it go dark again.
  Future<void> keepOn({required bool on});
}

/// [ScreenAwake] that keeps nothing on: where the device can't.
class const NoScreenAwake() implements ScreenAwake {
  @override
  Future<void> keepOn({required bool on}) async {}
}

/// [ScreenAwake] on `wakelock_plus`.
class const WakelockScreenAwake() implements ScreenAwake {
  @override
  Future<void> keepOn({required bool on}) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } on Object catch (error) {
      // The sitting runs on with the screen as the system keeps it.
      log('The screen not kept on: $error', name: 'Sitting');
    }
  }
}
