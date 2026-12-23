import 'package:equatable/equatable.dart';
import 'package:halkyone_editor/halkyone_editor.dart';

/// A studyset its person published (ADR 0005, rule 3): where others find it
/// ([location], `halkyon.eu/@ada/japanese`), under the name
/// [slug], and its releases, the newest first.
final class const Publication({
  /// Its identity for good.
  required final String publicId,

  /// Its name in its location, fixed since its first release.
  required final String slug,

  /// Where others find it.
  required final String location,

  /// Its releases, the newest first.
  final List<Release> releases = const [],

  /// Whether its author took it off Explore: nobody can add it, and copies
  /// get no updates, until it is published again.
  final bool withdrawn = false,

  /// How many people learn it here, rounded as Explore shows it; null for
  /// fewer than 5.
  final int? learners,
}) with Equatable {
  /// The newest release; null before the first.
  Release? get latest => releases.firstOrNull;

  /// The version the next release gets.
  int get nextVersion => (latest?.version ?? 0) + 1;

  @override
  List<Object?> get props => [
    publicId,
    slug,
    location,
    releases,
    withdrawn,
    learners,
  ];
}

/// One release of a published studyset: what it holds, never changed.
final class const Release({
  /// 1, 2, 3, … in the order released.
  required final int version,

  /// When it was released, in UTC.
  required final DateTime releasedAt,

  /// The licence it is under.
  required final String license,

  /// What changed, in its author's words; empty for nothing said.
  final String notes = '',

  /// How many studysets, cards, notes, learning paths and PDFs it holds.
  final int studysets = 0,
  final int cards = 0,
  final int noteCount = 0,
  final int paths = 0,
  final int pdfs = 0,

  /// What Explore shows of it as its description; null for none, and for
  /// a release made before one was given when publishing.
  final RichContent? description,

  /// The tags its author gave it, such as "Serverpod 3 – Industrial" (the
  /// developer's, 27 Nov 2026): each names one release of the studyset at
  /// a time.
  final List<String> tags = const [],
}) with Equatable {
  /// This release with [tags] instead.
  Release withTags(List<String> tags) => Release(
    version: version,
    releasedAt: releasedAt,
    license: license,
    notes: notes,
    studysets: studysets,
    cards: cards,
    noteCount: noteCount,
    paths: paths,
    pdfs: pdfs,
    description: description,
    tags: tags,
  );

  @override
  List<Object?> get props => [
    tags,
    version,
    releasedAt,
    license,
    notes,
    studysets,
    cards,
    noteCount,
    paths,
    pdfs,
    description,
  ];
}

/// The longest release notes the instance takes, in characters.
const maxReleaseNotesLength = 5000;

/// The longest tag of a release the instance takes, in characters.
const maxReleaseTagLength = 60;

/// The most tags one release carries.
const maxReleaseTags = 5;

/// The tags written in [text], separated by commas: trimmed, empty ones
/// left out, each once whatever its case (the first spelling kept); null
/// when they are more than [maxReleaseTags] or one is longer than
/// [maxReleaseTagLength].
List<String>? releaseTagsIn(String text) {
  final named = <String, String>{};
  for (final part in text.split(',')) {
    final tag = part.trim();
    if (tag.length > maxReleaseTagLength) {
      return null;
    }
    if (tag.isNotEmpty) {
      named.putIfAbsent(tag.toLowerCase(), () => tag);
    }
  }
  return named.length > maxReleaseTags ? null : [...named.values];
}

/// Why the instance refused to publish; nothing was published.
enum PublishProblem() {
  /// The person has no public profile: a release names its author.
  noProfile,

  /// A studyset's licence doesn't allow passing it on.
  licenseNotOpen,

  /// Cards, notes or steps have changes from two devices to settle.
  conflicts,

  /// Files of the content are still on their way to the instance.
  filesMissing,

  /// Nothing changed since the last release.
  nothingChanged,

  /// The release notes are too long.
  notesTooLong,

  /// The name isn't lower-case letters, digits and hyphens.
  slugInvalid,

  /// Another studyset of the person has the name.
  slugTaken,

  /// The studyset has its name since its first release.
  slugFixed,

  /// The studyset is being published already.
  busy,

  /// A copy of a published studyset whose licence forbids passing on
  /// adaptations: only its author publishes it.
  forkForbidden,

  /// A copy of a published studyset under a licence that asks adaptations
  /// to stay under it ([PublishRefused.license]).
  licenseMustStay,

  /// The studyset is private (ADR 0019): the server's refusal, until it was
  /// made non-private.
  private,

  /// The release's tags couldn't all be named: the server's refusal, as
  /// the person's tags are encrypted there (ADR 0019, D2).
  tagNamesMismatch,

  /// It is a topic: only whole, top-level studysets are published, a topic
  /// with its studyset (the developer's, 17 Nov 2026).
  topic,

  /// The names of the tags it would send changed since the sheet showed
  /// them (a sync merged a tag in): refused here, before any went out (the
  /// final reading of 22 Oct).
  tagNamesChanged,

  /// A release's tag is empty or longer than [maxReleaseTagLength], or
  /// there are more than [maxReleaseTags].
  tagInvalid,
}

/// The instance refused to publish, for [problem]; [items] names the
/// studysets, or the cards, notes and steps, it is about, and [license] the
/// licence a copy must keep.
final class PublishRefused(
  final PublishProblem problem, {
  final List<String> items = const [],
  final String? license,
}) implements Exception {
  @override
  String toString() => 'PublishRefused($problem, $items)';
}

/// A name for a studyset titled [title] in its location: lower-case letters
/// and digits, everything else between them a hyphen, accents dropped, at
/// most 50 characters; empty for a title without Latin letters or digits
/// (`日本語`), which the person names then.
String slugFrom(String title) {
  final folded = StringBuffer();
  for (final rune in title.toLowerCase().runes) {
    final char = String.fromCharCode(rune);
    folded.write(_unaccented[char] ?? char);
  }
  final slug = folded
      .toString()
      .replaceAll(RegExp('[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return slug.length <= maxSlugLength
      ? slug
      : slug.substring(0, maxSlugLength).replaceAll(RegExp(r'-+$'), '');
}

/// The longest a published studyset's name may be, as the instance allows.
const maxSlugLength = 50;

/// Latin letters with their accents, as the letters without; German's
/// umlauts and ß as German writes them without.
const _unaccented = {
  'ä': 'ae', 'ö': 'oe', 'ü': 'ue', 'ß': 'ss', //
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'å': 'a', 'ā': 'a', //
  'ç': 'c', 'č': 'c', 'ć': 'c', //
  'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ē': 'e', 'ě': 'e', //
  'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', 'ī': 'i', //
  'ñ': 'n', 'ń': 'n', 'ň': 'n', //
  'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ø': 'o', 'ō': 'o', //
  'ù': 'u', 'ú': 'u', 'û': 'u', 'ū': 'u', 'ů': 'u', //
  'ý': 'y', 'ÿ': 'y', 'ž': 'z', 'ź': 'z', 'ż': 'z', //
  'š': 's', 'ś': 's', 'ř': 'r', 'ł': 'l', 'đ': 'd', 'ď': 'd', 'ť': 't', //
  'æ': 'ae', 'œ': 'oe',
};
