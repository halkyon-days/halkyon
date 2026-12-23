import 'dart:async';

/// Runs an action one run at a time: asked again while a run is under way,
/// it runs once more after it, however often it was asked, so a burst of
/// changes (a sync brings many) costs one more run, not one each, and an
/// older result never overtakes a newer one.
class CoalescingRunner(
  /// What a run does.
  final Future<void> Function() _action, {

  /// Hears of a run that failed; a run asked for meanwhile follows anyway.
  required final void Function(Object error, StackTrace stackTrace) _onError,
}) {
  /// The runs under way, one asked for meanwhile included; null while none
  /// is: a completed future kept from before would run what waits for it in
  /// the zone it was made in, which a widget test's fake clock never
  /// reaches.
  Future<void>? _running;

  /// Whether to run once more after the run under way.
  var _again = false;

  /// Runs now, or once more after the run under way; completes once no run
  /// is under way or asked for.
  Future<void> run() {
    if (_running case final running?) {
      _again = true;
      return running;
    }
    final done = Completer<void>();
    // Set before the first run starts, so a call during it waits its turn.
    _running = done.future;
    unawaited(() async {
      do {
        _again = false;
        try {
          await _action();
        } on Object catch (error, st) {
          _onError(error, st);
        }
      } while (_again);
      _running = null;
      done.complete();
    }());
    return done.future;
  }

  /// Completes once no run is under way or asked for; at once when none is.
  Future<void> get idle => _running ?? Future<void>.value();
}
