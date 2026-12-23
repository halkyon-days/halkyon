import 'dart:typed_data';

/// A note's row as the device's database stores it.
typedef NoteRow = ({String id, String position});

/// A note wherever it is: its id and its studyset.
typedef NoteStampRow = ({String id, String studysetId});

/// A note revision's row as the device's database stores it, with when it
/// was written (from its UUID v7 id; null for an id that doesn't say).
typedef NoteRevisionRow = ({
  String id,
  String noteId,
  Set<String> parents,
  ByteData payload,
  DateTime? writtenAt,
});

/// The boundary to the notes in this person's local, synced database. Tests
/// replace it with a fake.
abstract interface class NoteGateway() {
  /// The notes of the studyset [studysetId] on this device, unordered.
  Future<List<NoteRow>> notesOf(String studysetId);

  /// Every note of the person on this device, unordered.
  Future<List<NoteStampRow>> allNotes();

  /// The revisions of the notes [noteIds], unordered.
  Future<List<NoteRevisionRow>> revisionsOf(Set<String> noteIds);

  /// Stores a new note with its first revision, as [id] where given (an
  /// archive's, decided 5 Dec 2026), else with a new one; returns both ids.
  Future<({String noteId, String revisionId})> insertNote({
    String? id,
    required String studysetId,
    required String position,
    required ByteData payload,
  });

  /// Appends a revision to the note [noteId] that replaces [parents];
  /// returns its id.
  Future<String> insertRevision({
    required String noteId,
    required Set<String> parents,
    required ByteData payload,
  });

  /// Moves the note [noteId] to [position]; the only column that changes.
  Future<void> updatePosition(String noteId, String position);

  /// Blanks the payload of every revision of the note [noteId].
  Future<void> blankRevisions(String noteId);

  /// Deletes the note [noteId], its revisions and its tags.
  Future<void> deleteNote(String noteId);

  /// Fires when a sync brought changes from the person's other devices.
  Stream<void> get remoteChanges;
}
