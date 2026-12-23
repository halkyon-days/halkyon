import 'package:equatable/equatable.dart';

/// What an Anki package holds, as far as an import needs it: the notes with
/// their cards and reviews, and the names of the media files it ships.
class const AnkiCollection({
  /// The notes, oldest first.
  required final List<AnkiNote> notes,

  /// The media files it ships, by the names notes refer to them by.
  required final Set<String> mediaNames,
}) with Equatable {
  /// Whether any card was ever reviewed.
  bool get hasReviews =>
      notes.any((note) => note.cards.any((card) => card.reviews.isNotEmpty));

  /// The decks holding notes, each a path from the top.
  Set<List<String>> get deckPaths => {
    for (final note in notes)
      if (note.deckPath.isNotEmpty) note.deckPath,
  };

  @override
  List<Object?> get props => [notes, mediaNames];
}

/// One note: its fields as Anki stores them (HTML, with `[sound:…]` markers
/// for sounds), its tags, the deck of its first card, and its cards.
class const AnkiNote({
  /// Its id in the collection.
  required final int id,

  /// Its fields, in its note type's order.
  required final List<String> fields,

  /// Its tags, as Anki writes them (hierarchies joined by `::`).
  required final List<String> tags,

  /// Whether it is a cloze note.
  required final AnkiNoteKind kind,

  /// How many card templates its note type has (cloze notes: one).
  required final int templateCount,

  /// The fields (by place) its note type's templates show through Anki's
  /// furigana filters (`{{furigana:Reading}}`, `kanji:`, `kana:`): their
  /// `漢字[かんじ]` is a reading over the text before it.
  final Set<int> furiganaFields = const {},

  /// The deck of its first card, as a path from the top; empty when unknown.
  required final List<String> deckPath,

  /// Its cards, by template (or cloze number).
  required final List<AnkiCard> cards,
}) with Equatable {
  @override
  List<Object?> get props => [
    id,
    fields,
    tags,
    kind,
    templateCount,
    furiganaFields,
    deckPath,
    cards,
  ];
}

/// Whether a note is an ordinary one, whose cards come from templates, or a
/// cloze note, whose cards come from its deletions.
enum AnkiNoteKind() {
  standard,
  cloze,
}

/// One card of a note, and how it was reviewed.
class const AnkiCard({
  /// Its id in the collection.
  required final int id,

  /// Which template (from 0) or, for a cloze note, which deletion (from 0)
  /// it shows.
  required final int ord,

  /// Its reviews, oldest first.
  required final List<AnkiReview> reviews,
}) with Equatable {
  @override
  List<Object?> get props => [id, ord, reviews];
}

/// One entry of Anki's review log.
class const AnkiReview({
  /// When, in UTC.
  required final DateTime at,

  /// The button pressed: 1 again, 2 hard, 3 good, 4 easy; 0 for an entry
  /// that wasn't an answer (a card rescheduled or reset by hand).
  required final int ease,

  /// How long the answer took.
  required final Duration took,

  /// What kind of review it was.
  required final AnkiReviewKind kind,
}) with Equatable {
  @override
  List<Object?> get props => [at, ease, took, kind];
}

/// What kind of entry a review log entry is, as Anki numbers them.
enum AnkiReviewKind() {
  learning,
  review,
  relearning,

  /// Reviewed in a filtered deck.
  filtered,

  /// Rescheduled or reset by hand: no answer.
  manual,

  /// Rescheduled by the scheduler (e.g. FSRS) without an answer.
  rescheduled;

  /// The kind Anki stores as [value]; null for one this app doesn't know.
  static AnkiReviewKind? of(int value) =>
      value >= 0 && value < values.length ? values[value] : null;
}
