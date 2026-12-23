import 'dart:typed_data';

/// A card's row as the device's database stores it.
typedef CardRow = ({
  String id,
  String position,
  DateTime? buriedAt,

  /// The card's current revisions, where the gateway tells them without
  /// reading the card: none (null) for one whose edits diverged or that
  /// carries a branch, and on a gateway that can't (ADR 0081, D2).
  Set<String>? heads,
});

/// A card wherever it is: its id, its studyset, when it was made (from its
/// UUID v7 id; null for an id that doesn't say), and where it came from, as
/// its first revision says (e.g. "anki"; null for one written here).
typedef CardStampRow = ({
  String id,
  String studysetId,
  DateTime? createdAt,
  String? origin,
});

/// A new card as stored: its position and its first revision's payload.
typedef NewCardRow = ({String position, ByteData payload});

/// A revision to append: its id (`CardGateway.newRevisionId`), the card
/// it belongs to and the revisions it replaces.
typedef NewRevisionRow = ({
  String id,
  String cardId,
  Set<String> parents,
  ByteData payload,
});

/// A card revision's row as the device's database stores it.
typedef CardRevisionRow = ({
  String id,
  String cardId,
  Set<String> parents,
  ByteData payload,
});

/// The boundary to the cards in this person's local, synced database. Tests
/// replace it with a fake.
abstract interface class CardGateway() {
  /// The cards of the studyset [studysetId] on this device, unordered.
  Future<List<CardRow>> cardsOf(String studysetId);

  /// Every card of the person on this device, unordered.
  Future<List<CardStampRow>> allCards();

  /// The revisions of the cards [cardIds], unordered.
  Future<List<CardRevisionRow>> revisionsOf(Set<String> cardIds);

  /// Every revision of every card on this device, unordered.
  Future<List<CardRevisionRow>> allRevisions();

  /// Stores a new card with its first revision, as [id] or with a new one;
  /// returns the card's id. A card [id] that is there without its revision,
  /// as where storing that failed, gets it.
  Future<String> insertCard({
    String? id,
    required String studysetId,
    required String position,
    required ByteData payload,
  });

  /// Stores the new [cards] in [studysetId], each with its first revision, at
  /// once, each as its id in [ids] where given (an archive's, decided 5 Dec
  /// 2026), else a new one; returns their ids in the same order. Their
  /// positions differ.
  Future<List<String>> insertCards(
    String studysetId,
    List<NewCardRow> cards, {
    List<String>? ids,
  });

  /// A new id for a card, a UUID v7.
  String newCardId();

  /// A new id for a revision, a UUID v7.
  String newRevisionId();

  /// Appends a revision to the card [cardId] that replaces [parents], as
  /// [id] or a new one; returns its id.
  Future<String> insertRevision({
    String? id,
    required String cardId,
    required Set<String> parents,
    required ByteData payload,
  });

  /// Appends [revisions], each to its card, in one write: as
  /// [insertRevision] does each, for many cards at once (a dictionary's
  /// corrections taken into thousands of words).
  Future<void> insertRevisions(List<NewRevisionRow> revisions);

  /// Buries the card [cardId] at [buriedAt], or unburies it with null; the
  /// only column that changes.
  Future<void> updateBuriedAt(String cardId, DateTime? buriedAt);

  /// Puts the cards [positions] names into the studyset [studysetId], each
  /// at its position, written together; refuses all of them, writing none,
  /// where one may not go there.
  Future<void> updateStudysets(
    String studysetId,
    Map<String, String> positions,
  );

  /// Puts the card [cardId] into the studyset [studysetId], at [position].
  Future<void> updateStudyset(
    String cardId,
    String studysetId,
    String position,
  );

  /// Blanks the payload of every revision of the card [cardId].
  Future<void> blankRevisions(String cardId);

  /// Deletes the card [cardId], its revisions, its reviews and its tags.
  Future<void> deleteCard(String cardId);

  /// Blanks the payload of every revision of the cards [cardIds], in a few
  /// writes rather than one a card.
  Future<void> blankRevisionsOf(Set<String> cardIds);

  /// Deletes the cards [cardIds] with their revisions, reviews and tags, in
  /// a few writes rather than several a card.
  Future<void> deleteCards(Set<String> cardIds);

  /// Fires when a sync brought changes from the person's other devices.
  Stream<void> get remoteChanges;
}
