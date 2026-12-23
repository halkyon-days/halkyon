/// What a synced gateway asks of the sync that carries its writes (Learn's
/// and the agent's alike, Halkyon's ADR 0044, D49): a sync soon after each
/// write, and word whenever one merged changes from elsewhere. halkyone_app's
/// `SyncService` is one; the agent's sync is another.
abstract interface class SyncRequests() {
  /// Asks for a sync soon; several asked for together run as one.
  void requestSync();

  /// An event each time a sync merged changes from elsewhere.
  Stream<void> get merges;
}
