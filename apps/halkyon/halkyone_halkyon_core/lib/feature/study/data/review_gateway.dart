/// A review's row as the device's database stores it.
typedef ReviewRow = ({
  String id,
  String cardId,
  int rating,
  DateTime reviewedAt,
  int durationMs,
  String mode,
});

/// The boundary to the reviews in this person's local, synced database. Tests
/// replace it with a fake.
abstract interface class ReviewGateway() {
  /// The reviews of the cards [cardIds], unordered.
  Future<List<ReviewRow>> reviewsOf(Set<String> cardIds);

  /// Every review of the person on this device, unordered.
  Future<List<ReviewRow>> allReviews();

  /// Appends reviews, each with an id of its own (the ids given are
  /// ignored); returns them as stored. Reviews are never changed.
  Future<List<ReviewRow>> insert(Iterable<ReviewRow> reviews);

  /// Deletes the entries of [mode] of the cards [cardIds] made at [at], to
  /// undo them: a rating, a fresh start.
  Future<void> deleteReviews(Set<String> cardIds, DateTime at, String mode);

  /// Fires when a sync brought changes from the person's other devices.
  Stream<void> get remoteChanges;
}
