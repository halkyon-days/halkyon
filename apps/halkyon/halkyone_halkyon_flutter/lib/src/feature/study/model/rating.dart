/// How well a card was recalled: FSRS's four ratings.
enum Rating(
  /// The number FSRS and the review log store.
  final int value,
) {
  /// Forgotten.
  again(1),

  /// Recalled with serious difficulty.
  hard(2),

  /// Recalled after some hesitation.
  good(3),

  /// Recalled at once.
  easy(4),
}
