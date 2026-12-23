import 'dart:async';

/// Runs actions one after another, each once the one before is done, failed
/// or not: a repository's reads and writes, say, so that none meets another
/// half done.
class SerialQueue() {
  // Null while nothing runs: a completed future kept from before would run
  // what waits for it in the zone it was made in, which a widget test's fake
  // clock never reaches.
  Future<void>? _last;

  /// Runs [action] once everything queued before it is done; completes as
  /// it does.
  Future<T> run<T>(Future<T> Function() action) async {
    final previous = _last;
    final done = Completer<void>();
    _last = done.future;
    try {
      await previous;
      return await action();
    } finally {
      done.complete();
      if (identical(_last, done.future)) {
        _last = null;
      }
    }
  }
}
