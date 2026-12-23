/// Which shared space each synced row is in (ADR 0052, D15, D16): a row
/// names its project or task only inside its sealed payload, so the sync
/// engine can't tell where a new one belongs; the repository works it out
/// from what it writes, places the row's ID here before writing, and its
/// gateway writes the row there (`SpaceWrites`, ADR 0084, Q6).
abstract interface class RowSpaces() {
  /// The shared space the row [id] of [table] is in; null for the person's
  /// own space, or a row not kept here.
  Future<String?> of(String table, String id);

  /// Places the row [id], about to be written, in the shared [space].
  void place(String id, String space);

  /// The shared space of every project kept here in one, by its ID; read
  /// together, as every list of projects names their spaces.
  Future<Map<String, String>> sharedProjects();

  /// The shared spaces the person only views there (ADR 0052, D12): this
  /// device writes nothing into them.
  Future<Set<String>> viewOnly();
}

/// Refused: the row is in a shared space the person only views (ADR 0052,
/// D12), so this device writes nothing there. Nothing is written.
final class const ViewOnly(final String space) implements Exception {
  @override
  String toString() => 'ViewOnly: $space is read alone here';
}
