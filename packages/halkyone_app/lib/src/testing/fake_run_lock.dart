import 'package:halkyone_app/src/push/run_lock.dart';

/// A [RunLock] a test opens the app on, or runs under.
class FakeRunLock() implements RunLock {
  /// Whether the app is open.
  bool appOpen = false;

  /// Whether a headless run holds the lock.
  bool running = false;

  /// How often a run was released.
  int released = 0;

  @override
  Future<void> openApp({Duration limit = const Duration(seconds: 30)}) async =>
      appOpen = true;

  @override
  Future<bool> claimRun() async {
    if (appOpen || running) {
      return false;
    }
    return running = true;
  }

  @override
  Future<void> releaseRun() async {
    running = false;
    released++;
  }
}
