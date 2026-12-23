import 'package:halkyone_app/src/sync/pending_changes_store.dart';

/// Keeps the count of changes not on the server yet, and whether a sync
/// went through, in memory.
class MemoryPendingChangesStore([int initial = 0, bool synced = true])
    implements PendingChangesStore {
  var _count = initial;
  var _synced = synced;

  /// The count kept now.
  int get kept => _count;

  /// Whether it keeps that a sync went through.
  bool get synced => _synced;

  @override
  Future<KeptSync> read() async => (pending: _count, synced: _synced);

  @override
  Future<void> write(KeptSync kept) async {
    _count = kept.pending;
    _synced = kept.synced;
  }
}
