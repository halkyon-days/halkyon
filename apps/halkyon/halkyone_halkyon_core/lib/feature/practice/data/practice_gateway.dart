import 'dart:typed_data';

/// What a practice item is (ADR 0082, D4): an environment, a VM with a
/// subject's tools, or a scenario, a challenge in one.
enum PracticeKind() {
  environment,
  scenario,
}

/// A practice item's row: its id, its studyset, its position among its kind
/// there, and a scenario's environment (null for an environment).
typedef PracticeRow = ({
  String id,
  String studysetId,
  String position,
  String? environmentId,
});

/// A practice item's revision (ADR 0001, rule 2), with when it was written
/// (from its UUID v7 id; null for an id that doesn't say).
typedef PracticeRevisionRow = ({
  String id,
  String itemId,
  Set<String> parents,
  ByteData payload,
  DateTime? writtenAt,
});

/// The boundary to a person's practice, the environments and scenarios of
/// their studysets (ADR 0082), each of a [PracticeKind]. Tests replace it with
/// a fake.
abstract interface class PracticeGateway() {
  /// The items of [kind] in the studyset [studysetId] on this device,
  /// unordered.
  Future<List<PracticeRow>> itemsOf(PracticeKind kind, String studysetId);

  /// Every item of [kind] on this device, unordered.
  Future<List<PracticeRow>> allItems(PracticeKind kind);

  /// The revisions of the items [ids] of [kind], unordered.
  Future<List<PracticeRevisionRow>> revisionsOf(
    PracticeKind kind,
    Set<String> ids,
  );

  /// Stores a new item of [kind] in [studysetId] with its first revision (a
  /// scenario in the environment [environmentId]); returns both ids.
  Future<({String id, String revisionId})> insert(
    PracticeKind kind, {
    required String studysetId,
    required String position,
    String? environmentId,
    required ByteData payload,
  });

  /// Appends a revision to the item [id] that replaces [parents]; returns
  /// its id.
  Future<String> insertRevision(
    PracticeKind kind, {
    required String id,
    required Set<String> parents,
    required ByteData payload,
  });

  /// Moves the item [id] to [position] among its kind in its studyset.
  Future<void> updatePosition(PracticeKind kind, String id, String position);

  /// Moves the items [positions] names into the studyset [studysetId], each
  /// at its position, their revisions kept.
  Future<void> moveTo(
    PracticeKind kind,
    String studysetId,
    Map<String, String> positions,
  );

  /// Blanks the payload of every revision of the item [id].
  Future<void> blankRevisions(PracticeKind kind, String id);

  /// Deletes the item [id] and its revisions; a scenario's reviews with it.
  Future<void> delete(PracticeKind kind, String id);

  /// Fires when a sync brought changes from the person's other devices, or
  /// another gateway on this core wrote.
  Stream<void> get remoteChanges;
}
