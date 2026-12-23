import 'dart:typed_data';

/// A tag's row as the device's database stores it.
typedef TagRow = ({String id, ByteData payload});

/// A card having a tag, as the device's database stores it: one row per
/// assignment, never updated (ADR 0004, rule 2).
typedef CardTagRow = ({String id, String cardId, String tagId});

/// A note having a tag, as the device's database stores it: one row per
/// assignment, never updated, as for cards.
typedef NoteTagRow = ({String id, String noteId, String tagId});

/// A learning path having a tag, as the device's database stores it: one row
/// per assignment, never updated, as for cards.
typedef PathTagRow = ({String id, String pathId, String tagId});

/// The boundary to the tags in this person's local, synced database. Tests
/// replace it with a fake.
abstract interface class TagGateway() {
  /// All tags on this device, unordered.
  Future<List<TagRow>> tags();

  /// Every card's tags on this device, unordered.
  Future<List<CardTagRow>> cardTags();

  /// The card [cardId]'s tags on this device, unordered.
  Future<List<CardTagRow>> cardTagsOf(String cardId);

  /// Every note's tags on this device, unordered.
  Future<List<NoteTagRow>> noteTags();

  /// Every learning path's tags on this device, unordered.
  Future<List<PathTagRow>> pathTags();

  /// Stores a new tag and returns its id, a UUID v7 made on the device.
  Future<String> insertTag(ByteData payload);

  /// Replaces a tag's payload.
  Future<void> updateTagPayload(String id, ByteData payload);

  /// Deletes the tag [id] and every card's, note's and path's assignment of
  /// it.
  Future<void> deleteTag(String id);

  /// Gives each card in [assignments] its tag.
  Future<void> insertCardTags(
    Iterable<({String cardId, String tagId})> assignments,
  );

  /// Deletes the assignments [ids].
  Future<void> deleteCardTags(Set<String> ids);

  /// Gives each note in [assignments] its tag.
  Future<void> insertNoteTags(
    Iterable<({String noteId, String tagId})> assignments,
  );

  /// Deletes the note assignments [ids].
  Future<void> deleteNoteTags(Set<String> ids);

  /// Gives each learning path in [assignments] its tag.
  Future<void> insertPathTags(
    Iterable<({String pathId, String tagId})> assignments,
  );

  /// Deletes the path assignments [ids].
  Future<void> deletePathTags(Set<String> ids);

  /// Fires when a sync brought changes from the person's other devices.
  Stream<void> get remoteChanges;
}
