import 'dart:async';
import 'dart:developer';

/// Deletions that can be undone for a moment (decided 2026-10-01): what is
/// deleted leaves every list at once ([pending]), and only once the time to
/// undo is over (for a deletion held, counted from when [delete] lets it go)
/// does [_deleteNow] run, since blanking can't be undone (ADR 0002, rule 2).
///
/// It belongs to the person's data, so a deletion outlives the screen it
/// started on, and it closes with the person's data: a deletion still
/// waiting then is dropped, and what it would have deleted stays.
class DelayedDeletions(
  /// Deletes an item, given its id, for good.
  final Future<void> Function(String id) _deleteNow, {

  /// Names the log a failed deletion goes to.
  final String _logName = 'Deletions',

  /// How long a deletion can be undone: the three seconds the message
  /// offering it shows, and a moment for a late tap.
  final Duration _undoWindow = const Duration(seconds: 4),
}) {
  /// The deletions that can still be undone, by the item's id: with the
  /// timer that starts it, or none while it is held.
  final _waiting = <String, Timer?>{};

  /// The deletions under way, too late to undo.
  final _deleting = <String, Future<void>>{};

  final _changes = StreamController<Set<String>>.broadcast();

  /// The items whose deletion waits or is under way: lists leave them out.
  Set<String> get pending => {..._waiting.keys, ..._deleting.keys};

  /// [pending], now and after every change.
  Stream<Set<String>> watchPending() => Stream.multi((listener) {
    listener.add(pending);
    final subscription = _changes.stream.listen(listener.add);
    listener.onCancel = subscription.cancel;
  });

  /// Deletes the item [id] once the time to undo that is over.
  void delete(String id) {
    if (_deleting.containsKey(id)) {
      return;
    }
    _waiting[id]?.cancel();
    _waiting[id] = Timer(_undoWindow, () => _start(id));
    _changed();
  }

  /// Takes the item [id] out of every list as [delete] does, but deletes it
  /// only once [delete] is called for it, however long that takes: e.g. at
  /// the end of a study session, which can undo it until then. Closing drops
  /// it as any deletion still waiting, and the item stays.
  void hold(String id) {
    if (_deleting.containsKey(id)) {
      return;
    }
    _waiting[id]?.cancel();
    _waiting[id] = null;
    _changed();
  }

  /// Keeps the item [id] after all, while its deletion still waits.
  void undo(String id) {
    if (_waiting.containsKey(id)) {
      _waiting.remove(id)?.cancel();
      _changed();
    }
  }

  /// Drops the deletions still waiting, and lets those under way finish.
  Future<void> dispose() async {
    for (final timer in _waiting.values) {
      timer?.cancel();
    }
    _waiting.clear();
    await Future.wait(_deleting.values);
    await _changes.close();
  }

  void _start(String id) {
    _waiting.remove(id);
    _deleting[id] = _guarded(id).whenComplete(() {
      _deleting.remove(id);
      _changed();
    });
  }

  Future<void> _guarded(String id) async {
    try {
      await _deleteNow(id);
    } on Object catch (error) {
      // What is left shows again; deleting it once more retries.
      log('Deleting $id failed', name: _logName, error: error);
    }
  }

  void _changed() {
    if (!_changes.isClosed) {
      _changes.add(pending);
    }
  }
}
