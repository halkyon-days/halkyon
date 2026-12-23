import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [TagGateway] on the person's local database, which the sync engine keeps
/// in step with their other devices. Tags are sealed with the person's key
/// where this device holds it ([Privacy], ADR 0019, D2); one that doesn't
/// open here is left out, so nothing here folds or deletes it.
class SyncTagGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncRequests _sync,
  final Privacy _privacy,
) implements TagGateway {
  @override
  Future<List<TagRow>> tags() async {
    await _privacy.keys.refresh();
    return [
      // A readable tag nobody signed is left out once the person's tags are
      // sealed (the reading of 22 Oct): the instance could have made it up,
      // to have a sealed tag of a name it guessed folded into it.
      for (final tag in await protocol.Tag.db.find(_db))
        if (_privacy.openItem(
              (keyId: tag.keyId, nonce: tag.nonce, payload: tag.payload),
              table: 'tag',
              bound: '',
              id: tag.id!.uuid,
              item: 'tag:${tag.id!.uuid}',
              treeKey: null,
              protected: _privacy.personalProtected,
            )
            case Readable(:final payload))
          (id: tag.id!.uuid, payload: payload),
    ];
  }

  @override
  Future<List<CardTagRow>> cardTags() async => [
    for (final cardTag in await protocol.CardTag.db.find(_db))
      (
        id: cardTag.id!.uuid,
        cardId: cardTag.cardId.uuid,
        tagId: cardTag.tagId.uuid,
      ),
  ];

  @override
  Future<List<CardTagRow>> cardTagsOf(String cardId) async => [
    for (final cardTag in await protocol.CardTag.db.find(
      _db,
      where: (t) => t.cardId.equals(_uuid(cardId)),
    ))
      (
        id: cardTag.id!.uuid,
        cardId: cardTag.cardId.uuid,
        tagId: cardTag.tagId.uuid,
      ),
  ];

  @override
  Future<List<NoteTagRow>> noteTags() async => [
    for (final noteTag in await protocol.NoteTag.db.find(_db))
      (
        id: noteTag.id!.uuid,
        noteId: noteTag.noteId.uuid,
        tagId: noteTag.tagId.uuid,
      ),
  ];

  @override
  Future<List<PathTagRow>> pathTags() async => [
    for (final pathTag in await protocol.LearningPathTag.db.find(_db))
      (
        id: pathTag.id!.uuid,
        pathId: pathTag.pathId.uuid,
        tagId: pathTag.tagId.uuid,
      ),
  ];

  @override
  Future<String> insertTag(ByteData payload) async {
    final id = Privacy.newId();
    final sealed = _privacy.seal(
      payload,
      keyId: await _privacy.personalKey(),
      table: 'tag',
      bound: '',
      id: id.uuid,
    );
    final tag = await protocol.Tag.db.insertRow(
      _db,
      protocol.Tag(
        id: id,
        keyId: sealed.keyId,
        nonce: sealed.nonce,
        payload: sealed.payload,
      ),
    );
    _sync.requestSync();
    return tag.id!.uuid;
  }

  @override
  Future<void> updateTagPayload(String id, ByteData payload) async {
    final tag = await protocol.Tag.db.findById(_db, _uuid(id));
    if (tag == null) {
      return;
    }
    final sealed = _privacy.seal(
      payload,
      keyId: await _privacy.personalKey(),
      table: 'tag',
      bound: '',
      id: id,
    );
    // Only the named columns change (ADR 0001, rule 1).
    await protocol.Tag.db.updateRow(
      _db,
      tag.copyWith(
        keyId: sealed.keyId,
        nonce: sealed.nonce,
        payload: sealed.payload,
      ),
      columns: (t) => [t.keyId, t.nonce, t.payload],
    );
    _sync.requestSync();
  }

  @override
  Future<void> deleteTag(String id) async {
    await protocol.CardTag.db.deleteWhere(
      _db,
      where: (t) => t.tagId.equals(_uuid(id)),
    );
    await protocol.NoteTag.db.deleteWhere(
      _db,
      where: (t) => t.tagId.equals(_uuid(id)),
    );
    await protocol.LearningPathTag.db.deleteWhere(
      _db,
      where: (t) => t.tagId.equals(_uuid(id)),
    );
    await protocol.Tag.db.deleteWhere(
      _db,
      where: (t) => t.id.equals(_uuid(id)),
    );
    _sync.requestSync();
  }

  @override
  Future<void> insertCardTags(
    Iterable<({String cardId, String tagId})> assignments,
  ) async {
    final rows = [
      for (final assignment in assignments)
        protocol.CardTag(
          cardId: _uuid(assignment.cardId),
          tagId: _uuid(assignment.tagId),
        ),
    ];
    if (rows.isEmpty) {
      return;
    }
    await protocol.CardTag.db.insert(_db, rows);
    _sync.requestSync();
  }

  @override
  Future<void> deleteCardTags(Set<String> ids) async {
    if (ids.isEmpty) {
      return;
    }
    await protocol.CardTag.db.deleteWhere(
      _db,
      where: (t) => t.id.inSet(_uuids(ids)),
    );
    _sync.requestSync();
  }

  @override
  Future<void> insertNoteTags(
    Iterable<({String noteId, String tagId})> assignments,
  ) async {
    final rows = [
      for (final assignment in assignments)
        protocol.NoteTag(
          noteId: _uuid(assignment.noteId),
          tagId: _uuid(assignment.tagId),
        ),
    ];
    if (rows.isEmpty) {
      return;
    }
    await protocol.NoteTag.db.insert(_db, rows);
    _sync.requestSync();
  }

  @override
  Future<void> deleteNoteTags(Set<String> ids) async {
    if (ids.isEmpty) {
      return;
    }
    await protocol.NoteTag.db.deleteWhere(
      _db,
      where: (t) => t.id.inSet(_uuids(ids)),
    );
    _sync.requestSync();
  }

  @override
  Future<void> insertPathTags(
    Iterable<({String pathId, String tagId})> assignments,
  ) async {
    final rows = [
      for (final assignment in assignments)
        protocol.LearningPathTag(
          pathId: _uuid(assignment.pathId),
          tagId: _uuid(assignment.tagId),
        ),
    ];
    if (rows.isEmpty) {
      return;
    }
    await protocol.LearningPathTag.db.insert(_db, rows);
    _sync.requestSync();
  }

  @override
  Future<void> deletePathTags(Set<String> ids) async {
    if (ids.isEmpty) {
      return;
    }
    await protocol.LearningPathTag.db.deleteWhere(
      _db,
      where: (t) => t.id.inSet(_uuids(ids)),
    );
    _sync.requestSync();
  }

  @override
  Stream<void> get remoteChanges => _sync.merges;

  /// The id [id] as the database stores it.
  protocol.UuidValue _uuid(String id) => protocol.UuidValue.withValidation(id);

  /// [ids] as a set the `id` column's `inSet` takes. Typed explicitly: the
  /// column is nullable as declared, so a literal in its place would be a
  /// set of nullable ids, which Serverpod (v4.0.4) refuses at run time
  /// with a type error.
  Set<protocol.UuidValue> _uuids(Set<String> ids) => {
    for (final id in ids) _uuid(id),
  };
}
