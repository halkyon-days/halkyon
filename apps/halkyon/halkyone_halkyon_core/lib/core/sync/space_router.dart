import 'package:halkyone_content/halkyone_content.dart' show SpaceKeyId;
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;

/// What [SpaceRouter] asks of the person's database.
abstract interface class SpaceLookup() {
  /// The studysets in each shared space the person is a member of, by
  /// space; their personal space left out.
  Future<Map<String, Set<String>>> sharedStudysets();

  /// The shared spaces the person only reads and studies, a Viewer.
  Future<Set<String>> readOnlySpaces();

  /// The studyset of the card [id]; null for none here.
  Future<String?> studysetOfCard(String id);

  /// The studyset of the note [id]; null for none here.
  Future<String?> studysetOfNote(String id);

  /// The studyset of the learning path [id]; null for none here.
  Future<String?> studysetOfPath(String id);

  /// The learning path of the step [id]; null for none here.
  Future<String?> pathOfStep(String id);
}

/// Which space a new synced row goes in (Halkyon's ADR 0044, D24), as the
/// gateways ask through `SpaceWrites` (ADR 0084, Q6): what belongs to a
/// studyset goes in that studyset's space, a file in the space its key is
/// for, a studyset placed with [placeIn] in that space; everything else,
/// and everything of a studyset in no shared space, in the person's own
/// (null). Reviews, tags, settings and the like are the person's always
/// (D2, D25, D26).
class SpaceRouter(final SpaceLookup _lookup) {
  /// The shared space of each studyset in one, read once until [forget].
  Map<String, String>? _spaces;

  /// Studysets placed before they are written, by their ids.
  final _placed = <String, String>{};

  /// The space of each card, note, learning path and step routed since
  /// [forget], by its id (null for the person's own): a row's space never
  /// changes, so the revisions and steps written after it go where it went
  /// without asking the database for each (sharing a studyset of 8,800
  /// cards asked it 26,000 times).
  final _itemSpaces = <String, String?>{};

  /// Places the studyset [studysetId], about to be written without a
  /// parent, in the shared [space]: the top of a studyset shared (D14).
  void placeIn(String studysetId, String space) => _placed[studysetId] = space;

  /// The shared space [studysetId] was placed in and is about to be written
  /// in; null for none.
  String? placedSpaceOf(String studysetId) => _placed[studysetId];

  /// Forgets which studysets are in which space, as a sync may have
  /// brought or taken some.
  void forget() {
    _spaces = null;
    _itemSpaces.clear();
  }

  /// The shared space [row] goes in; null for the person's own.
  Future<String?> spaceOf(Object row) => switch (row) {
    protocol.Studyset(:final id?, parentId: null) => _placedStudyset(id.uuid),
    protocol.Studyset(:final id, :final parentId?) => _placedChild(
      id?.uuid,
      parentId.uuid,
    ),
    protocol.Card(:final id, :final studysetId) ||
    protocol.Note(:final id, :final studysetId) ||
    protocol.LearningPath(:final id, :final studysetId) => _item(
      id,
      () => _ofStudyset(studysetId.uuid),
    ),
    protocol.PdfSource(:final studysetId) => _ofStudyset(studysetId.uuid),
    protocol.CardRevision(:final cardId) => _known(
      cardId,
      () => _lookup.studysetOfCard(cardId.uuid).then(_ofStudyset),
    ),
    protocol.NoteRevision(:final noteId) => _known(
      noteId,
      () => _lookup.studysetOfNote(noteId.uuid).then(_ofStudyset),
    ),
    protocol.LearningPathStep(:final id, :final pathId) => _item(
      id,
      () => _known(
        pathId,
        () => _lookup.studysetOfPath(pathId.uuid).then(_ofStudyset),
      ),
    ),
    protocol.LearningPathStepRevision(:final stepId) => _known(
      stepId,
      () => _ofStep(stepId.uuid),
    ),
    // A file goes where its key is for: a shared space's key, or none; in
    // the person's own where they only read that space, as a draft brings
    // it (Halkyon's ADR 0065, D15).
    protocol.Asset(:final keyId) => _ofKey(SpaceKeyId.parse(keyId)?.space),
    _ => Future.value(),
  };

  Future<String?> _ofKey(String? space) async =>
      space == null || (await _lookup.readOnlySpaces()).contains(space)
      ? null
      : space;

  /// The space [find] gives the row [id], remembered for what is written
  /// after it.
  Future<String?> _item(
    protocol.UuidValue? id,
    Future<String?> Function() find,
  ) async {
    final space = await find();
    if (id != null) {
      _itemSpaces[id.uuid] = space;
    }
    return space;
  }

  /// The space of the row [id], remembered where it was routed here, else
  /// what [find] gives.
  Future<String?> _known(
    protocol.UuidValue id,
    Future<String?> Function() find,
  ) async {
    final key = id.uuid;
    return _itemSpaces.containsKey(key) ? _itemSpaces[key] : await find();
  }

  Future<String?> _placedStudyset(String id) async {
    final space = _placed.remove(id);
    if (space != null) {
      (await _studysetSpaces())[id] = space;
    }
    return space;
  }

  /// A studyset inside another goes in its parent's space, and is known to
  /// be there from now on.
  Future<String?> _placedChild(String? id, String parentId) async {
    final space = await _ofStudyset(parentId);
    if (space != null && id != null) {
      (await _studysetSpaces())[id] = space;
    }
    return space;
  }

  Future<String?> _ofStep(String stepId) async {
    final pathId = await _lookup.pathOfStep(stepId);
    return pathId == null
        ? null
        : await _ofStudyset(await _lookup.studysetOfPath(pathId));
  }

  Future<String?> _ofStudyset(String? studysetId) async =>
      studysetId == null ? null : (await _studysetSpaces())[studysetId];

  /// The shared spaces the person only reads and studies, a Viewer.
  Future<Set<String>> readOnlySpaces() => _lookup.readOnlySpaces();

  /// The shared space of each studyset in one, by its id.
  Future<Map<String, String>> studysetSpaces() async => {
    ...await _studysetSpaces(),
  };

  Future<Map<String, String>> _studysetSpaces() async => _spaces ??= {
    for (final MapEntry(key: space, value: studysets)
        in (await _lookup.sharedStudysets()).entries)
      for (final studyset in studysets) studyset: space,
  };
}
