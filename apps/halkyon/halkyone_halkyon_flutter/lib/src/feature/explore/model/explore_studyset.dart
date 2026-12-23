import 'package:equatable/equatable.dart';
import 'package:halkyone_editor/halkyone_editor.dart';

/// A published studyset as Explore shows it (ADR 0005, rule 4): where it
/// is, who made it, and its latest release with what it holds.
final class const ExploreStudyset({
  /// Its identity for good.
  required final String publicId,

  /// Where it is (`halkyon.eu/@ada/japanese`).
  required final String location,

  /// Its author's handle, and display name (empty for none).
  required final String handle,
  final String displayName = '',

  /// Where its author's picture is; null for none.
  final String? avatarUrl,

  /// Its latest release: its version, when, and what changed (empty for
  /// nothing said).
  required final int version,
  required final DateTime releasedAt,
  final String notes = '',

  /// What it says of itself.
  required final String title,
  final String? secondaryTitle,
  required final RichContent description,
  final String? frontLanguage,
  final String? backLanguage,

  /// Where the published studyset it is a copy of is, for a copy.
  final String? basedOn,

  /// Its colour, by the app palette's name for it; null for none, and for
  /// a release from before releases kept one.
  final String? colorName,

  /// Its licence and credits.
  required final String license,
  final String? licenseHolder,
  final int? licenseYear,

  /// What it holds.
  final int studysets = 1,
  final int cards = 0,
  final int noteCount = 0,
  final int paths = 0,
  final int pdfs = 0,

  /// How many people learn it here, rounded (5, 10, 20, 50, …); null for
  /// fewer than 5 (ADR 0005: shown, never ranked).
  final int? learners,

  /// For its author, their studyset it was published from (decided
  /// 2026-10-16: Explore opens it rather than adding a copy); null for
  /// everyone else, and from instances before v0.18.
  final String? yours,
}) with Equatable {
  /// Its author as they are shown: their display name, else their handle.
  String get author => displayName.isEmpty ? '@$handle' : displayName;

  @override
  List<Object?> get props => [
    publicId,
    location,
    handle,
    displayName,
    avatarUrl,
    version,
    releasedAt,
    notes,
    title,
    secondaryTitle,
    description,
    frontLanguage,
    backLanguage,
    basedOn,
    colorName,
    license,
    licenseHolder,
    licenseYear,
    studysets,
    cards,
    noteCount,
    paths,
    pdfs,
    learners,
    yours,
  ];
}

/// A kind of content a studyset may hold, for Explore to look for.
enum ContentKind() {
  cards,
  notes,
  paths,
  pdfs,
}

/// What a learner may do with a studyset, for Explore to look for by its
/// licence (decided 2026-11-01, as Openverse filters by: identifiers mean
/// little to a learner). Every licence published under allows passing it
/// on; only Creative Commons' identifiers forbid adapting (ND) or using
/// commercially (NC), as the instance reads them too.
enum LicenseUse(final String _forbiddenBy) {
  adapt('-ND-'),
  commercial('-NC-');

  /// Whether [license] (an SPDX identifier, any case) allows it.
  bool allowedBy(String license) =>
      !license.toUpperCase().contains(_forbiddenBy);
}

/// What Explore is asked for: words to find in titles and authors, the
/// languages (a primary one, `ja`, takes its regional ones too), the kinds
/// of content a studyset must hold, what its licence must allow, and the
/// licence itself (the developer's decision of 17 Nov 2026).
final class const ExploreFilter({
  final String text = '',
  final String? frontLanguage,
  final String? backLanguage,
  final Set<ContentKind> kinds = const {},
  final Set<LicenseUse> uses = const {},

  /// The one licence its latest release must have, an SPDX identifier as
  /// the instance lists those in use; null for any.
  final String? license,
}) with Equatable {
  /// Whether it asks for anything but the newest.
  bool get isEmpty =>
      text.trim().isEmpty &&
      frontLanguage == null &&
      backLanguage == null &&
      kinds.isEmpty &&
      uses.isEmpty &&
      license == null;

  @override
  List<Object?> get props => [
    text,
    frontLanguage,
    backLanguage,
    kinds,
    uses,
    license,
  ];
}

/// A file of the latest release of a studyset on Explore (Halkyon's ADR
/// 0048, D9): its SHA-256, and the studyset's public id, title and version.
final class const PublishedFileOnExplore({
  required final String sha256,
  required final String publicId,
  required final String title,
  required final int version,
}) with Equatable {
  @override
  List<Object?> get props => [sha256, publicId, title, version];
}

/// A release of a studyset on Explore, to pick the one to add (the
/// developer's, 27 Nov 2026): its version, when it came out, what changed
/// and the tags its author gave it.
final class const ExploreRelease({
  required final int version,
  required final DateTime releasedAt,
  final String notes = '',
  final List<String> tags = const [],
}) with Equatable {
  @override
  List<Object?> get props => [version, releasedAt, notes, tags];
}
