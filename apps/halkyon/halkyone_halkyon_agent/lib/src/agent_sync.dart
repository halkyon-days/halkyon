import 'dart:async';

import 'package:halkyone_core/halkyone_core.dart';

/// A sync of the agent's that failed, and why.
final class const AgentSyncFailed(
  /// What the sync threw.
  final Object cause,
) implements Exception {
  @override
  String toString() => '$cause';
}

/// One sync of the agent's database, telling [onMerge] when it merged
/// changes from elsewhere.
typedef AgentSyncOnce = Future<void> Function({
  required void Function() onMerge,
});

/// The agent's sync (Halkyon's ADR 0044, D7): the `SyncRequests` its
/// gateways ask, as halkyone_app's `SyncService` is the app's, without
/// Flutter or a timer of its own: a write's request syncs after a pause
/// ([debounce]), a tool syncs at once ([syncNow]), one sync at a time.
class AgentSync(
  final AgentSyncOnce _syncOnce, {
  final Duration debounce = const Duration(seconds: 2),
}) implements SyncRequests {
  final _merges = StreamController<void>.broadcast();
  final _synced = StreamController<void>.broadcast();
  Timer? _pause;

  /// Why the last sync failed; null once one went through.
  Object? _failure;

  late final _runner = CoalescingRunner(
    _once,
    onError: (error, _) => _failure = error,
  );

  Future<void> _once() async {
    _failure = null;
    await _syncOnce(onMerge: () => _merges.add(null));
    _synced.add(null);
  }

  @override
  Stream<void> get merges => _merges.stream;

  /// Tells [merges] that content reads otherwise now, though no sync
  /// brought it: a shared space's key opened only now, so the rows synced
  /// before it came, read as blank, are read again (1 Dec 2026).
  void contentOpened() {
    if (!_merges.isClosed) {
      _merges.add(null);
    }
  }

  /// An event each time a sync went through.
  Stream<void> get synced => _synced.stream;

  @override
  void requestSync() {
    _pause?.cancel();
    _pause = Timer(debounce, () => unawaited(_runner.run()));
  }

  /// Syncs now, any request waiting included; throws [AgentSyncFailed]
  /// where the last sync failed.
  Future<void> syncNow() async {
    _pause?.cancel();
    await _runner.run();
    if (_failure case final failure?) {
      throw AgentSyncFailed(failure);
    }
  }

  /// Ends it, once the sync under way, if any, is done.
  Future<void> dispose() async {
    _pause?.cancel();
    await _runner.idle;
    await _merges.close();
    await _synced.close();
  }
}
