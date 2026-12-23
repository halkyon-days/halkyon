import 'dart:async';

/// A value a repository reads again after every change, handed to everyone
/// following it (decided 2026-10-17): one starting to follow gets the value
/// last read at once, then every value read after it with the others. Only
/// while there is none, before the first read, after one failed or once
/// nobody followed it, does one starting to follow have it read; everyone
/// following gets what that read brings. Before, every screen opening had
/// everything read again and handed to every screen open.
///
/// While nobody follows it, nothing is kept, so a repository need not read
/// after a change then ([hasListener]).
class LatestValue<T>(
  /// Has the value read and handed on ([add], [addError]).
  final void Function() _read,
) {
  late final _controller = StreamController<T>.broadcast(
    onCancel: () => _last = null,
  );

  /// The value last read; null before the first read, after one failed and
  /// while nobody follows it.
  ({T value})? _last;

  /// The value last read, then every value read after it; a read that fails
  /// arrives as an error.
  Stream<T> get stream => Stream.multi((listener) {
    final subscription = _controller.stream.listen(
      listener.add,
      onError: listener.addError,
    );
    listener.onCancel = subscription.cancel;
    if (_last case (:final value)?) {
      listener.add(value);
    } else {
      _read();
    }
  });

  /// The value last read; null before the first read, after one failed and
  /// while nobody follows it.
  T? get value => _last?.value;

  /// Whether anyone follows it: while nobody does, there is no need to read.
  bool get hasListener => _controller.hasListener;

  bool get isClosed => _controller.isClosed;

  /// Hands [value], just read, to everyone following, and keeps it for
  /// those starting to; with nobody following, it isn't kept, as changes
  /// from now on may not be read.
  void add(T value) {
    _last = hasListener ? (value: value) : null;
    _controller.add(value);
  }

  /// Hands a read that failed to everyone following; the next one starting
  /// to follow has it read again.
  void addError(Object error, StackTrace stackTrace) {
    _last = null;
    _controller.addError(error, stackTrace);
  }

  Future<void> close() => _controller.close();
}
