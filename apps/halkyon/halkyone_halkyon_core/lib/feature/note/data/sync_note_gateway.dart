import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/core/sync/uuid_time.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [NoteGateway] on the person's local database, which the sync engine keeps
/// in step with their other devices. Revisions record [_authorId] as their
/// author, and are sealed with their tree's key in a private studyset
/// ([Privacy], ADR 0019); one that doesn't open here reads as blank.
class SyncNoteGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncRequests _sync,
  final String _authorId,
  final Privacy _privacy,
  final SpaceWrites _writes,
) implements NoteGateway {
  @override
  Future<List<NoteRow>> notesOf(String studysetId) async => [
    for (final note in await protocol.Note.db.find(
      _db,
      where: (t) =>
          t.studysetId.equals(protocol.UuidValue.withValidation(studysetId)),
    ))
      (id: note.id!.uuid, position: note.position),
  ];

  @override
  Future<List<NoteStampRow>> allNotes() async => [
    for (final note in await protocol.Note.db.find(_db))
      (id: note.id!.uuid, studysetId: note.studysetId.uuid),
  ];

  @override
  Future<List<NoteRevisionRow>> revisionsOf(Set<String> noteIds) async {
    if (noteIds.isEmpty) {
      return const [];
    }
    await _privacy.keys.refresh();
    final ids = {
      for (final id in noteIds) protocol.UuidValue.withValidation(id),
    };
    final treeKey = await _privacy.treeKeys();
    final studysetOf = {
      for (final note in await protocol.Note.db.find(
        _db,
        where: (t) => t.id.inSet(ids),
      ))
        note.id!.uuid: note.studysetId.uuid,
    };
    return [
      for (final revision in await protocol.NoteRevision.db.find(
        _db,
        where: (t) => t.noteId.inSet(ids),
      ))
        (
          id: revision.id!.uuid,
          noteId: revision.noteId.uuid,
          parents: {for (final parent in revision.parents) parent.uuid},
          payload: switch (_privacy.openItem(
            (
              keyId: revision.keyId,
              nonce: revision.nonce,
              payload: revision.payload,
            ),
            table: 'note_revision',
            id: revision.id!.uuid,
            bound: 'note:${revision.noteId.uuid}',
            item: 'note:${revision.noteId.uuid}',
            treeKey: switch (studysetOf[revision.noteId.uuid]) {
              final studyset? => treeKey(studyset),
              null => null,
            },
          )) {
            Readable(:final payload) => payload,
            Locked() => redactedPayload,
          },
          writtenAt: uuidV7Time(revision.id!.uuid),
        ),
    ];
  }

  @override
  Future<({String noteId, String revisionId})> insertNote({
    String? id,
    required String studysetId,
    required String position,
    required ByteData payload,
  }) async {
    // Refused before anything is written where this device may write
    // nothing (the final reading of 22 Oct).
    await _privacy.keyToWriteIn(studysetId);
    final row = protocol.Note(
      // Made here, so the router knows its revision's note.
      id: id == null ? Privacy.newId() : protocol.UuidValue.withValidation(id),
      studysetId: protocol.UuidValue.withValidation(studysetId),
      position: position,
    );
    final note = await _writes.forNew(
      row,
      (transaction) =>
          protocol.Note.db.insertRow(_db, row, transaction: transaction),
    );
    final revisionId = await insertRevision(
      noteId: note.id!.uuid,
      parents: const {},
      payload: payload,
    );
    return (noteId: note.id!.uuid, revisionId: revisionId);
  }

  @override
  Future<String> insertRevision({
    required String noteId,
    required Set<String> parents,
    required ByteData payload,
  }) async {
    final id = Privacy.newId();
    final sealed = _privacy.seal(
      payload,
      keyId: await _privacy.keyOfNote(noteId),
      table: 'note_revision',
      id: id.uuid,
      bound: 'note:$noteId',
      item: 'note:$noteId',
    );
    final row = protocol.NoteRevision(
      id: id,
      noteId: protocol.UuidValue.withValidation(noteId),
      parents: [
        for (final parent in parents) protocol.UuidValue.withValidation(parent),
      ],
      authorId: protocol.UuidValue.withValidation(_authorId),
      keyId: sealed.keyId,
      nonce: sealed.nonce,
      payload: sealed.payload,
    );
    final revision = await _writes.forNew(
      row,
      (transaction) => protocol.NoteRevision.db.insertRow(
        _db,
        row,
        transaction: transaction,
      ),
    );
    _sync.requestSync();
    return revision.id!.uuid;
  }

  @override
  Future<void> updatePosition(String noteId, String position) async {
    final note = await protocol.Note.db.findById(
      _db,
      protocol.UuidValue.withValidation(noteId),
    );
    if (note == null) {
      return;
    }
    // Only the named column changes (ADR 0001, rule 1).
    await _writes.forRows(
      protocol.Note.t,
      [note.id!],
      (transaction, _) => protocol.Note.db.updateRow(
        _db,
        note.copyWith(position: position),
        columns: (t) => [t.position],
        transaction: transaction,
      ),
    );
    _sync.requestSync();
  }

  @override
  Future<void> blankRevisions(String noteId) async {
    final revisions = await protocol.NoteRevision.db.find(
      _db,
      where: (t) => t.noteId.equals(protocol.UuidValue.withValidation(noteId)),
    );
    // A column-scoped update, which syncs like any other edit (ADR 0002,
    // rule 2), in the note's space.
    await _writes.forRows(
      protocol.Note.t,
      [protocol.UuidValue.withValidation(noteId)],
      (transaction, _) => protocol.NoteRevision.db.update(
        _db,
        [
          for (final revision in revisions)
            revision.copyWith(payload: redactedPayload),
        ],
        columns: (t) => [t.payload],
        transaction: transaction,
      ),
    );
    _sync.requestSync();
  }

  @override
  Future<void> deleteNote(String noteId) async {
    final id = protocol.UuidValue.withValidation(noteId);
    // Its tags are the person's own (Halkyon's ADR 0044, D26); the note
    // and its revisions in its space.
    await protocol.NoteTag.db.deleteWhere(
      _db,
      where: (t) => t.noteId.equals(id),
    );
    await _writes.forRows(protocol.Note.t, [id], (transaction, _) async {
      await protocol.NoteRevision.db.deleteWhere(
        _db,
        where: (t) => t.noteId.equals(id),
        transaction: transaction,
      );
      await protocol.Note.db.deleteWhere(
        _db,
        where: (t) => t.id.equals(id),
        transaction: transaction,
      );
    });
    _sync.requestSync();
  }

  @override
  Stream<void> get remoteChanges => _sync.merges;
}
