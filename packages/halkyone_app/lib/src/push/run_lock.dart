/// Keeps a headless run and the open app off one sync database (Halkyon's
/// ADR 0054, D5): both run in one process on Android, where a file's lock
/// excludes nothing, so it is held there, by halkyone_app's plugin.
abstract interface class RunLock() {
  /// The app opens: it waits, at most [limit], for a headless run under
  /// way to end, and holds it from then on.
  Future<void> openApp({Duration limit = const Duration(seconds: 30)});

  /// A headless run starts: whether it may, neither the app nor another
  /// run holding the lock; it holds it until [releaseRun].
  Future<bool> claimRun();

  /// The headless run ended.
  Future<void> releaseRun();
}

/// [RunLock] where no headless run starts, off Android: the app holds it
/// alone.
class const NoRunLock() implements RunLock {
  @override
  Future<void> openApp({Duration limit = const Duration(seconds: 30)}) async {}

  @override
  Future<bool> claimRun() async => false;

  @override
  Future<void> releaseRun() async {}
}
