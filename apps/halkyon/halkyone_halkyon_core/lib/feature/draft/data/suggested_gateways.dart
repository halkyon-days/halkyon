import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_halkyon_core/core/privacy/model/unsigned_edit.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_gateway.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_gateway.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_gateway.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_reading_gateway.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_gateway.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_gateway.dart';

// A suggestion looked at in the studyset's own screen (Halkyon's ADR 0065,
// D17): the studyset's gateways, read through, with the draft laid over
// them, so that the screen shows what accepting it would make of the
// studyset, unchanged. Nothing is written: every write is refused, and
// everything reads as a Viewer's, so the screen offers none.

/// Refused: a suggestion is looked at, never written to, before Accept.
Never _refused() =>
    throw UnsupportedError('A suggestion is looked at, not written to.');

/// The ID a suggested revision of [id] carries: apart from every real one.
String suggestedRevisionOf(String id) => 'suggested:$id';

/// What a draft lays over a studyset's gateways: its new items, each with
/// its payload, container and place, and its changes by item.
final class SuggestedLayer._(
  /// The studyset suggested to.
  final String studysetId,
  final Map<DraftItemKind, List<SuggestedItem>> _added,
  final Map<(DraftItemKind, String), DraftChange> _changes,
) {
  /// What [pack] lays over the gateways.
  factory of(DraftPack pack) {
    final added = <DraftItemKind, List<SuggestedItem>>{};
    var index = 0;
    for (final item in draftItemsOf(pack)) {
      final json = pack.items[item.path]!;
      index++;
      (added[item.kind] ??= []).add((
        id: item.id,
        container: item.container,
        // After what is there where the draft says nothing.
        position: switch (json['position']) {
          final String position when position.isNotEmpty => position,
          _ => 'zz${index.toString().padLeft(6, '0')}',
        },
        payload: _bytes(json['payload']),
        stepKind: json['stepKind'] as String?,
      ));
    }
    return SuggestedLayer._(pack.studysetId, added, {
      for (final change in pack.changes) (change.kind, change.id): change,
    });
  }

  /// The new items of [kind].
  List<SuggestedItem> added(DraftItemKind kind) => _added[kind] ?? const [];

  /// The change to the item [id] of [kind] that exists, if any.
  DraftChange? changeOf(DraftItemKind kind, String id) => _changes[(kind, id)];

  /// The changes to items of [kind].
  Iterable<DraftChange> changes(DraftItemKind kind) =>
      _changes.values.where((change) => change.kind == kind);

  /// [change]'s payload as stored, where it changes it.
  ByteData? payloadOf(DraftChange? change) =>
      change?.payload == null ? null : _bytes(change!.payload);

  static ByteData _bytes(Object? json) =>
      ByteData.sublistView(utf8.encode(jsonEncode(json ?? const {})));
}

/// A new item of a draft as the gateways hold it.
typedef SuggestedItem = ({
  String id,
  String container,
  String position,
  ByteData payload,
  String? stepKind,
});

/// The IDs of the revisions given that no other one builds on: their
/// heads.
Set<String> _headsOf(Iterable<({String id, Set<String> parents})> revisions) {
  final all = revisions.toList();
  final built = {for (final revision in all) ...revision.parents};
  return {
    for (final revision in all)
      if (!built.contains(revision.id)) revision.id,
  };
}

/// The person's studysets with the layer's topics added and changed, every one
/// a Viewer's.
final class SuggestedStudysetGateway(
  final StudysetGateway _base,
  final SuggestedLayer _layer,
) implements StudysetGateway {
  @override
  Future<List<StudysetRow>> all() async {
    final rows = await _base.all();
    final top = rows.where((row) => row.id == _layer.studysetId).firstOrNull;
    return [
      for (final row in rows)
        switch (_layer.changeOf(DraftItemKind.studyset, row.id)) {
          null => row,
          final change => (
            id: row.id,
            payload: _layer.payloadOf(change) ?? row.payload,
            parentId: change.container ?? row.parentId,
            position: change.position ?? row.position,
            archivedAt: row.archivedAt,
            deletedAt: row.deletedAt,
            starredAt: row.starredAt,
            updatedAt: row.updatedAt,
            isPrivate: row.isPrivate,
            fullyPrivate: row.fullyPrivate,
            locked: row.locked,
            keysHere: row.keysHere,
          ),
        },
      for (final item in _layer.added(DraftItemKind.studyset))
        (
          id: item.id,
          payload: item.payload,
          parentId: item.container,
          position: item.position,
          archivedAt: null,
          deletedAt: null,
          starredAt: null,
          updatedAt: top?.updatedAt,
          isPrivate: top?.isPrivate ?? true,
          fullyPrivate: top?.fullyPrivate ?? true,
          locked: false,
          keysHere: true,
        ),
    ];
  }

  @override
  Future<Map<String, StudysetSharing>> sharing() async {
    final sharing = await _base.sharing();
    final space = sharing[_layer.studysetId]?.space;
    return {
      for (final MapEntry(:key, :value) in sharing.entries)
        key: (space: value.space, viewOnly: true),
      if (space != null)
        for (final item in _layer.added(DraftItemKind.studyset))
          item.id: (space: space, viewOnly: true),
    };
  }

  @override
  bool get canMakePrivate => false;

  @override
  bool get keysMissing => _base.keysMissing;

  @override
  Future<List<UnsignedEdit>> unsignedEditsOf(String id) async => const [];

  @override
  Stream<void> get remoteChanges => _base.remoteChanges;

  @override
  Future<String> insert(
    ByteData payload,
    DateTime updatedAt, {
    String? parentId,
    String position = 'a0',
    String? id,
  }) => _refused();

  @override
  Future<int> setPrivate(String id, {required bool private}) => _refused();

  @override
  Future<int> adoptUnsignedEdits(String id, List<UnsignedEdit> listed) =>
      _refused();

  @override
  Future<void> updatePayload(String id, ByteData payload, DateTime updatedAt) =>
      _refused();

  @override
  Future<void> updateStarredAt(
    String id,
    DateTime? starredAt,
    DateTime updatedAt,
  ) => _refused();

  @override
  Future<void> updateParent(
    String id,
    String? parentId,
    String position,
    DateTime updatedAt,
  ) => _refused();

  @override
  Future<void> updatePosition(String id, String position, DateTime updatedAt) =>
      _refused();

  @override
  Future<void> updateArchivedAt(
    String id,
    DateTime? archivedAt,
    DateTime updatedAt,
  ) => _refused();

  @override
  Future<void> updateDeletedAt(
    String id,
    DateTime? deletedAt,
    DateTime updatedAt,
  ) => _refused();

  @override
  Future<void> delete(String id) => _refused();
}

/// The person's cards with the layer's added, changed and moved.
final class SuggestedCardGateway(
  final CardGateway _base,
  final SuggestedLayer _layer,
) implements CardGateway {
  static const _kind = DraftItemKind.card;

  @override
  Future<List<CardStampRow>> allCards() async => [
    for (final stamp in await _base.allCards())
      (
        id: stamp.id,
        studysetId:
            _layer.changeOf(_kind, stamp.id)?.container ?? stamp.studysetId,
        createdAt: stamp.createdAt,
        origin: stamp.origin,
      ),
    for (final item in _layer.added(_kind))
      (
        id: item.id,
        studysetId: item.container,
        createdAt: null,
        origin: null,
      ),
  ];

  @override
  Future<List<CardRow>> cardsOf(String studysetId) async {
    final stamps = await _base.allCards();
    final movedIn = {
      for (final change in _layer.changes(_kind))
        if (change.container == studysetId) change.id,
    };
    final from = {
      for (final stamp in stamps)
        if (movedIn.contains(stamp.id)) stamp.studysetId,
    }..remove(studysetId);
    final rows = [
      ...await _base.cardsOf(studysetId),
      for (final other in from)
        for (final row in await _base.cardsOf(other))
          if (movedIn.contains(row.id)) row,
    ];
    return [
      for (final row in rows)
        if (_layer.changeOf(_kind, row.id) case final change
            when change?.container == null || change!.container == studysetId)
          (
            id: row.id,
            position: change?.position ?? row.position,
            buriedAt: row.buriedAt,
            // a suggestion's revision is the layer's, not the gateway's
            heads: change == null ? row.heads : null,
          ),
      for (final item in _layer.added(_kind))
        if (item.container == studysetId)
          (id: item.id, position: item.position, buriedAt: null, heads: null),
    ];
  }

  @override
  Future<List<CardRevisionRow>> revisionsOf(Set<String> cardIds) async =>
      _laid(await _base.revisionsOf(cardIds), only: cardIds);

  @override
  Future<List<CardRevisionRow>> allRevisions() async =>
      _laid(await _base.allRevisions());

  List<CardRevisionRow> _laid(
    List<CardRevisionRow> revisions, {
    Set<String>? only,
  }) {
    bool wanted(String id) => only == null || only.contains(id);
    return [
      ...revisions,
      for (final change in _layer.changes(_kind))
        if (wanted(change.id))
          if (_layer.payloadOf(change) case final payload?)
            (
              id: suggestedRevisionOf(change.id),
              cardId: change.id,
              parents: _headsOf([
                for (final revision in revisions)
                  if (revision.cardId == change.id)
                    (id: revision.id, parents: revision.parents),
              ]),
              payload: payload,
            ),
      for (final item in _layer.added(_kind))
        if (wanted(item.id))
          (
            id: suggestedRevisionOf(item.id),
            cardId: item.id,
            parents: const <String>{},
            payload: item.payload,
          ),
    ];
  }

  @override
  Stream<void> get remoteChanges => _base.remoteChanges;

  @override
  Future<String> insertCard({
    String? id,
    required String studysetId,
    required String position,
    required ByteData payload,
  }) => _refused();

  @override
  Future<List<String>> insertCards(
    String studysetId,
    List<NewCardRow> cards, {
    List<String>? ids,
  }) => _refused();

  @override
  String newCardId() => _refused();

  @override
  String newRevisionId() => _refused();

  @override
  Future<String> insertRevision({
    String? id,
    required String cardId,
    required Set<String> parents,
    required ByteData payload,
  }) => _refused();

  @override
  Future<void> insertRevisions(List<NewRevisionRow> revisions) => _refused();

  @override
  Future<void> updateBuriedAt(String cardId, DateTime? buriedAt) => _refused();

  @override
  Future<void> updateStudysets(
    String studysetId,
    Map<String, String> positions,
  ) => _refused();

  @override
  Future<void> updateStudyset(
    String cardId,
    String studysetId,
    String position,
  ) => _refused();

  @override
  Future<void> blankRevisions(String cardId) => _refused();

  @override
  Future<void> deleteCard(String cardId) => _refused();

  @override
  Future<void> blankRevisionsOf(Set<String> cardIds) => _refused();

  @override
  Future<void> deleteCards(Set<String> cardIds) => _refused();
}

/// The person's notes with the layer's added and changed; notes that exist
/// don't move (D16).
final class SuggestedNoteGateway(
  final NoteGateway _base,
  final SuggestedLayer _layer,
) implements NoteGateway {
  static const _kind = DraftItemKind.note;

  @override
  Future<List<NoteStampRow>> allNotes() async => [
    ...await _base.allNotes(),
    for (final item in _layer.added(_kind))
      (id: item.id, studysetId: item.container),
  ];

  @override
  Future<List<NoteRow>> notesOf(String studysetId) async => [
    for (final row in await _base.notesOf(studysetId))
      (
        id: row.id,
        position: _layer.changeOf(_kind, row.id)?.position ?? row.position,
      ),
    for (final item in _layer.added(_kind))
      if (item.container == studysetId) (id: item.id, position: item.position),
  ];

  @override
  Future<List<NoteRevisionRow>> revisionsOf(Set<String> noteIds) async {
    final revisions = await _base.revisionsOf(noteIds);
    return [
      ...revisions,
      for (final change in _layer.changes(_kind))
        if (noteIds.contains(change.id))
          if (_layer.payloadOf(change) case final payload?)
            (
              id: suggestedRevisionOf(change.id),
              noteId: change.id,
              parents: _headsOf([
                for (final revision in revisions)
                  if (revision.noteId == change.id)
                    (id: revision.id, parents: revision.parents),
              ]),
              payload: payload,
              writtenAt: null,
            ),
      for (final item in _layer.added(_kind))
        if (noteIds.contains(item.id))
          (
            id: suggestedRevisionOf(item.id),
            noteId: item.id,
            parents: const <String>{},
            payload: item.payload,
            writtenAt: null,
          ),
    ];
  }

  @override
  Stream<void> get remoteChanges => _base.remoteChanges;

  @override
  Future<({String noteId, String revisionId})> insertNote({
    String? id,
    required String studysetId,
    required String position,
    required ByteData payload,
  }) => _refused();

  @override
  Future<String> insertRevision({
    required String noteId,
    required Set<String> parents,
    required ByteData payload,
  }) => _refused();

  @override
  Future<void> updatePosition(String noteId, String position) => _refused();

  @override
  Future<void> blankRevisions(String noteId) => _refused();

  @override
  Future<void> deleteNote(String noteId) => _refused();
}

/// The person's learning paths and their steps with the layer's added and
/// changed; paths that exist don't move (D16).
final class SuggestedLearningPathGateway(
  final LearningPathGateway _base,
  final SuggestedLayer _layer,
) implements LearningPathGateway {
  @override
  Future<List<PathRow>> paths({String? studysetId}) async => [
    for (final row in await _base.paths(studysetId: studysetId))
      switch (_layer.changeOf(DraftItemKind.path, row.id)) {
        null => row,
        final change => (
          id: row.id,
          studysetId: row.studysetId,
          position: change.position ?? row.position,
          payload: _layer.payloadOf(change) ?? row.payload,
        ),
      },
    for (final item in _layer.added(DraftItemKind.path))
      if (studysetId == null || item.container == studysetId)
        (
          id: item.id,
          studysetId: item.container,
          position: item.position,
          payload: item.payload,
        ),
  ];

  @override
  Future<List<StepRow>> steps(Set<String> pathIds) async => [
    for (final row in await _base.steps(pathIds))
      (
        id: row.id,
        pathId: row.pathId,
        position:
            _layer.changeOf(DraftItemKind.step, row.id)?.position ??
            row.position,
        kind: row.kind,
      ),
    for (final item in _layer.added(DraftItemKind.step))
      if (pathIds.contains(item.container))
        (
          id: item.id,
          pathId: item.container,
          position: item.position,
          kind: item.stepKind ?? '',
        ),
  ];

  @override
  Future<List<StepRevisionRow>> revisions(Set<String> stepIds) async {
    final revisions = await _base.revisions(stepIds);
    return [
      ...revisions,
      for (final change in _layer.changes(DraftItemKind.step))
        if (stepIds.contains(change.id))
          if (_layer.payloadOf(change) case final payload?)
            (
              id: suggestedRevisionOf(change.id),
              stepId: change.id,
              parents: _headsOf([
                for (final revision in revisions)
                  if (revision.stepId == change.id)
                    (id: revision.id, parents: revision.parents),
              ]),
              payload: payload,
            ),
      for (final item in _layer.added(DraftItemKind.step))
        if (stepIds.contains(item.id))
          (
            id: suggestedRevisionOf(item.id),
            stepId: item.id,
            parents: const <String>{},
            payload: item.payload,
          ),
    ];
  }

  @override
  Stream<void> get remoteChanges => _base.remoteChanges;

  @override
  Future<String> insertPath({
    String? id,
    required String studysetId,
    required String position,
    required ByteData payload,
  }) => _refused();

  @override
  Future<void> updatePathPayload(String id, ByteData payload) => _refused();

  @override
  Future<void> updatePathPosition(String id, String position) => _refused();

  @override
  Future<void> deletePath(String id) => _refused();

  @override
  Future<({String stepId, String revisionId})> insertStep({
    required String pathId,
    required String position,
    required String kind,
    required ByteData payload,
  }) => _refused();

  @override
  Future<List<String>> insertSteps(
    String pathId,
    List<NewStepRow> steps, {
    List<String>? ids,
  }) => _refused();

  @override
  Future<String> insertRevision({
    required String stepId,
    required Set<String> parents,
    required ByteData payload,
  }) => _refused();

  @override
  Future<void> updateStepPosition(String id, String position) => _refused();

  @override
  Future<void> blank({String? stepId, String? pathId}) => _refused();

  @override
  Future<void> deleteStep(String id) => _refused();
}

/// The person's PDF sources with the layer's added and changed; sources that
/// exist don't move (D16).
final class SuggestedPdfSourceGateway(
  final PdfSourceGateway _base,
  final SuggestedLayer _layer,
) implements PdfSourceGateway {
  static const _kind = DraftItemKind.pdf;

  PdfSourceRow _laid(PdfSourceRow row) => switch (_layer.changeOf(
    _kind,
    row.id,
  )) {
    null => row,
    final change => (
      id: row.id,
      studysetId: row.studysetId,
      position: change.position ?? row.position,
      payload: _layer.payloadOf(change) ?? row.payload,
    ),
  };

  @override
  Future<List<PdfSourceRow>> sources({String? studysetId}) async => [
    for (final row in await _base.sources(studysetId: studysetId)) _laid(row),
    for (final item in _layer.added(_kind))
      if (studysetId == null || item.container == studysetId)
        (
          id: item.id,
          studysetId: item.container,
          position: item.position,
          payload: item.payload,
        ),
  ];

  @override
  Future<PdfSourceRow?> byId(String id) async {
    if (await _base.byId(id) case final row?) {
      return _laid(row);
    }
    for (final item in _layer.added(_kind)) {
      if (item.id == id) {
        return (
          id: item.id,
          studysetId: item.container,
          position: item.position,
          payload: item.payload,
        );
      }
    }
    return null;
  }

  @override
  Stream<void> get remoteChanges => _base.remoteChanges;

  @override
  Future<String> insert({
    String? id,
    required String studysetId,
    required String position,
    required ByteData payload,
  }) => _refused();

  @override
  Future<void> updatePosition(String id, String position) => _refused();

  @override
  Future<void> updatePayload(String id, ByteData payload) => _refused();

  @override
  Future<void> delete(String id) => _refused();
}

/// The person's reading log of PDFs as it is, read and never written to:
/// their own, apart from the PDFs a suggestion adds or changes (ADR 0071,
/// A34).
final class SuggestedPdfReadingGateway(final PdfReadingGateway _base)
    implements PdfReadingGateway {
  @override
  Future<List<PdfReadingRow>> readings({Set<String>? pdfIds}) =>
      _base.readings(pdfIds: pdfIds);

  @override
  Stream<void> get remoteChanges => _base.remoteChanges;

  @override
  Future<void> insertReading({
    required String pdfSourceId,
    required DateTime readAt,
    required String kind,
    required int page,
  }) => _refused();

  @override
  Future<void> deleteResets(Set<String> pdfIds, DateTime at) => _refused();

  @override
  Future<void> deleteReadingsOf(Set<String> pdfIds) => _refused();
}
