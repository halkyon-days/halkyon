import 'package:halkyone_halkyon_core/core/asset/data/file_source.dart';

/// What an archive holds, read and not written yet: a studyset with
/// everything inside it, its files, and the progress made in it (decided
/// 2026-10-11, for backups, moves between instances and bringing a library
/// from elsewhere).
///
/// An archive is a `.zip`. Its `archive.json` says which format it is in
/// (`{"format": 1}`); the studyset is laid out as a release is (ADR 0005,
/// rule 3: `studyset.json`, `cards/<id>.json`, `notes/`, `paths/<id>/`,
/// `pdfs/`, a directory per studyset inside it, `files.json` with the files
/// in `files/<sha256>`). A card may name a dictionary entry in place of its
/// payload (`"entry": {"source": "jmdict", "language": "en", "id": "…"}`):
/// the import makes it from the instance's dictionary, as adding from the
/// dictionary does. `reviews.json` lists reviews of its cards by their ids
/// in it: `{"card", "rating" (1–4), "reviewedAt" (ISO 8601), "durationMs",
/// "mode"}`, the last two optional.
///
/// The rest is optional, kept where the import of v0.17.0, the first, leaves
/// it alone (decided 2026-10-15: that import refuses a file it doesn't know,
/// so the rest goes into files it reads, as keys it skips, and the format
/// stays 1): `archive.json`'s `tags`, `[{"name", "color", "origin"}]` (an
/// [ArchiveTag], `origin` only for `jellyfin`); a `studyset.json`'s
/// `archived` and `starred` (true); a step's `answers`, `[{"answeredAt",
/// "outcome", "answer"}]` (its learning path's log, `answer` optional); a
/// PDF's `readings`, `[{"readAt", "kind", "page"}]` (its reading log).
final class const ImportArchive({
  /// The release layout's files by their paths, each read as JSON.
  required final Map<String, Map<String, Object?>> items,

  /// The files the content names, by their SHA-256, read one at a time.
  required final FileSource files,

  /// The reviews of its cards.
  required final List<ArchiveReview> reviews,

  /// The tags its items have, in their colours.
  final List<ArchiveTag> tags = const [],

  /// The answers to its learning paths' steps.
  final List<ArchiveAnswer> answers = const [],

  /// The reading logs of its PDFs.
  final List<ArchiveReading> readings = const [],

  /// The studysets archived, by their ids in it.
  final Set<String> archived = const {},

  /// The studysets starred, by their ids in it.
  final Set<String> starred = const {},
}) {
  /// The format this app reads; a newer one is refused whole.
  static const format = 1;

  /// How many studysets it holds.
  int get studysets =>
      items.keys.where((path) => path.endsWith('studyset.json')).length;

  /// How many flashcards it holds.
  int get cards => items.keys.where(_isCard).length;

  /// How many learning paths it holds.
  int get paths =>
      items.keys.where((path) => path.endsWith('/path.json')).length;

  /// Whether the release layout's [path] is a card's.
  static bool _isCard(String path) {
    final segments = path.split('/');
    return segments.length >= 2 && segments[segments.length - 2] == 'cards';
  }
}

/// A review of a card of an archive: the card by its id there, the rating
/// (1 to 4, as FSRS counts), when, how long it took, and the mode it was
/// studied in (as the review log stores it).
typedef ArchiveReview = ({
  String card,
  int rating,
  DateTime reviewedAt,
  int durationMs,
  String mode,
});

/// A tag of an archive: its name, its colour (a `PaletteColor`'s name), and
/// whether it was made for Jellyfin.
typedef ArchiveTag = ({String name, String colorName, bool fromJellyfin});

/// An answer to a step of an archive, by the step's id there, as the log of
/// answers holds it.
typedef ArchiveAnswer = ({
  String step,
  DateTime answeredAt,
  String outcome,
  String? answer,
});

/// An entry of the reading log of a PDF of an archive, by the PDF's id
/// there, as the log holds it.
typedef ArchiveReading = ({String pdf, DateTime readAt, String kind, int page});
