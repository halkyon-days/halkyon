import 'dart:async';
import 'dart:developer';

import 'package:fractional_indexing_dart/fractional_indexing_dart.dart';
import 'package:halkyone_halkyon_core/core/async/watch_reads.dart';
import 'package:halkyone_halkyon_core/core/content/revision_merge.dart';
import 'package:halkyone_halkyon_core/core/sync/fractional_position.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/suggested_gateways.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_gateway.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_payload.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_merge.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_revision.dart';

/// The person's notes: content kept as append-only revisions (ADR 0001,
/// rule 2), merged title and body apart when devices edited offline (ADR
/// 0003), ordered by a fractional index.
class NoteRepository(final NoteGateway _gateway) {
  this {
    _remoteChanges = _gateway.remoteChanges.listen((_) => _changes.add(null));
  }

  final _changes = StreamController<void>.broadcast();
  late final StreamSubscription<void> _remoteChanges;

  /// Fires after every change of any note, made on this device or synced
  /// from another.
  Stream<void> get changes => _changes.stream;

  /// The notes of [studysetId] in order, now and after every change, local
  /// or synced. A read that fails arrives as an error; the next change reads
  /// again.
  Stream<List<Note>> watch(String studysetId) => watchReads(
    _changes.stream,
    () => notesOf(studysetId),
    what: 'notes',
    logName: 'Notes',
  );

  /// The notes of [studysetId] on this device right now, in order, read
  /// once; [watch] follows every change.
  Future<List<Note>> notesOf(String studysetId) async {
    final rows = await _gateway.notesOf(studysetId);
    final revisionsByNote = <String, List<NoteRevision>>{};
    for (final row in await _gateway.revisionsOf({
      for (final note in rows) note.id,
    })) {
      if (_decode(row) case final revision?) {
        (revisionsByNote[row.noteId] ??= []).add(revision);
      }
    }
    return [
      for (final row in rows)
        if (revisionsByNote[row.id] case final revisions?)
          if (mergeNoteRevisions(revisions) case final merged?)
            Note(
              id: row.id,
              position: row.position,
              content: merged.content,
              heads: merged.heads,
              conflicts: merged.conflicts,
              editedAt: _newestOf(revisions, merged.heads)?.writtenAt,
            ),
    ]..sort(
      (a, b) => switch (a.position.compareTo(b.position)) {
        0 => a.id.compareTo(b.id),
        final order => order,
      },
    );
  }

  /// The note [id] on this device now; null when there is none.
  Future<Note?> byId(String id) async {
    final stamp = (await _gateway.allNotes())
        .where((note) => note.id == id)
        .firstOrNull;
    return stamp == null
        ? null
        : (await notesOf(
            stamp.studysetId,
          )).where((note) => note.id == id).firstOrNull;
  }

  /// How many notes each studyset holds, by the studyset's id; studysets
  /// without notes are left out.
  Future<Map<String, int>> countsByStudyset() async {
    final counts = <String, int>{};
    for (final note in await _gateway.allNotes()) {
      counts.update(note.studysetId, (count) => count + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  /// Creates a note with [content] at the end of [studysetId]; returns its
  /// id and its first revision's, for the next edit to build on. As [id]
  /// where given (an archive's, decided 5 Dec 2026).
  Future<({String noteId, String revisionId})> create(
    String studysetId,
    NoteContent content, {
    String? id,
  }) async {
    final ids = await _gateway.insertNote(
      id: id,
      studysetId: studysetId,
      position: FractionalIndexing.generateKeyBetween(
        lastPosition([
          for (final note in await _gateway.notesOf(studysetId)) note.position,
        ]),
        null,
      ),
      payload: encodeNotePayload(content.normalized),
    );
    _changes.add(null);
    return ids;
  }

  /// The ids of the notes of [studysetId] on this device.
  Future<Set<String>> idsIn(String studysetId) async => {
    for (final note in await _gateway.notesOf(studysetId)) note.id,
  };

  /// Moves the note [noteId] to [toIndex] among the notes of [studysetId]
  /// the list shows: those [hidden] (their deletion can still be undone)
  /// left out, as the list leaves them out.
  Future<void> move(
    String studysetId,
    String noteId, {
    required int toIndex,
    Set<String> hidden = const {},
  }) async {
    final others = [
      for (final note in await notesOf(studysetId))
        if (note.id != noteId && !hidden.contains(note.id))
          (id: note.id, position: note.position),
    ];
    for (final MapEntry(key: id, value: position) in placeAmong(
      others,
      toIndex,
      noteId,
    ).entries) {
      await _gateway.updatePosition(id, position);
    }
    _changes.add(null);
  }

  /// Stores [content] as the next revision of the note [noteId], replacing
  /// [basedOn]: the revisions the edit started from (all current heads to
  /// settle a conflict). What another device wrote meanwhile stays a head of
  /// its own and merges with this one (ADR 0003), so it is never replaced
  /// unseen. Returns the new revision's id, for the next edit to build on.
  Future<String> saveEdit(
    String noteId,
    NoteContent content, {
    required Set<String> basedOn,
  }) async {
    final id = await _gateway.insertRevision(
      noteId: noteId,
      parents: basedOn,
      payload: encodeNotePayload(content.normalized),
    );
    _changes.add(null);
    return id;
  }

  /// Writes what [update] makes of the note [noteId] as it was when it last
  /// took a release of the published studyset it was copied from (ADR 0005,
  /// rule 4): the first of its revisions with the origin it has now, as a
  /// revision beside whatever came after, so what the person changed since
  /// stays and a side both changed is a conflict to settle.
  /// [UpdateTaken.none], writing nothing, for a note of the person's own.
  Future<UpdateTaken> takeRelease(
    String noteId,
    NoteContent Function(NoteContent base) update,
  ) async {
    // Revision ids sort by when they were written.
    final revisions = [
      for (final row in await _gateway.revisionsOf({noteId})) ?_decode(row),
    ]..sort((a, b) => a.id.compareTo(b.id));
    final origin = mergeNoteRevisions(revisions)?.content.published;
    final base = revisions
        .where((revision) => revision.content.published == origin)
        .firstOrNull;
    if (origin == null || base == null) {
      return UpdateTaken.none;
    }
    final content = update(base.content).normalized;
    final id = await saveEdit(noteId, content, basedOn: {base.id});
    final merged = mergeNoteRevisions([
      ...revisions,
      NoteRevision(id: id, parents: {base.id}, content: content),
    ]);
    return (merged?.conflicts.isEmpty ?? true)
        ? UpdateTaken.taken
        : UpdateTaken.toSettle;
  }

  /// Deletes the note [noteId]. Its revisions are blanked first: the sync
  /// engine keeps deleted rows until the whole space is deleted (ADR 0002,
  /// rule 2).
  Future<void> delete(String noteId) async {
    await _gateway.blankRevisions(noteId);
    await _gateway.deleteNote(noteId);
    _changes.add(null);
  }

  /// Deletes every note of [studysetId] as [delete] does, before the
  /// studyset itself goes.
  Future<void> deleteAllOf(String studysetId) async {
    for (final note in await _gateway.notesOf(studysetId)) {
      await _gateway.blankRevisions(note.id);
      await _gateway.deleteNote(note.id);
    }
    _changes.add(null);
  }

  /// Stops following remote changes.
  /// A repository of its own reading what accepting the draft [layer] is
  /// made of would leave, and writing nothing (Halkyon's ADR 0065, D17).
  /// Its own to dispose.
  NoteRepository suggesting(SuggestedLayer layer) =>
      NoteRepository(SuggestedNoteGateway(_gateway, layer));

  Future<void> dispose() async {
    await _remoteChanges.cancel();
    await _changes.close();
  }

  /// The newest of [revisions] among [heads] (UUID v7 ids sort by creation),
  /// or null.
  NoteRevision? _newestOf(List<NoteRevision> revisions, Set<String> heads) {
    NoteRevision? newest;
    for (final revision in revisions) {
      if (heads.contains(revision.id) &&
          (newest == null || revision.id.compareTo(newest.id) > 0)) {
        newest = revision;
      }
    }
    return newest;
  }

  /// The revision in [row], or null for one this app can't read: written by
  /// a newer app version, or blanked.
  NoteRevision? _decode(NoteRevisionRow row) {
    try {
      return NoteRevision(
        id: row.id,
        parents: row.parents,
        content: decodeNotePayload(row.payload),
        writtenAt: row.writtenAt,
      );
    } on FormatException catch (error) {
      log('Skipped note revision ${row.id}: ${error.message}', name: 'Notes');
      return null;
    }
  }
}
