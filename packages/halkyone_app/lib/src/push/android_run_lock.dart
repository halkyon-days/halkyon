import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_app/src/push/run_lock.dart';

/// [RunLock] held in the app's process by halkyone_app's Android plugin
/// (`HalkyonAppPlugin.java`): an engine gone, crashed or not, lets go of
/// what it held.
class const AndroidRunLock() implements RunLock {
  static const _channel = MethodChannel('one.halky/run');

  /// The device's: Android's, [NoRunLock] elsewhere.
  static RunLock forDevice() =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? const AndroidRunLock()
      : const NoRunLock();

  @override
  Future<void> openApp({Duration limit = const Duration(seconds: 30)}) async {
    final waitUntil = DateTime.now().add(limit);
    var running = await _channel.invokeMethod<bool>('openApp') ?? false;
    while (running && DateTime.now().isBefore(waitUntil)) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      running = await _channel.invokeMethod<bool>('running') ?? false;
    }
  }

  @override
  Future<bool> claimRun() async =>
      await _channel.invokeMethod<bool>('claimRun') ?? false;

  @override
  Future<void> releaseRun() => _channel.invokeMethod<void>('releaseRun');
}
