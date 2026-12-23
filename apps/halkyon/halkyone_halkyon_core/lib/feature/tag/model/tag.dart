import 'package:equatable/equatable.dart';

/// The colour a new tag gets, a `PaletteColor`'s name.
const defaultTagColorName = 'cobalt';

/// A tag cards can have, to study and filter by.
///
/// A tag is its name (ADR 0004, rule 2): a person has one tag per name,
/// whatever its case ([canonicalTagName]), and the name keeps the case it was
/// written in. Content moving between people later will match tags by name
/// too.
final class const Tag({
  /// A UUID v7, made on the device that created it.
  required final String id,

  /// The name, a [tidyTagName].
  required final String name,

  /// The colour, a `PaletteColor`'s name.
  required final String colorName,

  /// Whether the app made it for where words were met on Jellyfin (a
  /// show, an episode, an artist, a song; decided 2026-10-13): cards being
  /// studied leave such tags out while the person's settings say so
  /// (`hideJellyfinTags`), as they would crowd a common word's card. They
  /// still filter, narrow a study session and show where tags are chosen.
  final bool fromJellyfin = false,

  /// What a tag made for Jellyfin stands for, whatever it is called; null
  /// for a tag made before tags kept it, and for every other tag.
  final JellyfinTagId? jellyfinId,
}) with Equatable {
  /// This tag as something else refers to it.
  TagRef get ref => (id: id, name: name);

  @override
  List<Object?> get props => [id, name, colorName, fromJellyfin, jellyfinId];
}

/// What a tag made for Jellyfin stands for, whatever it is called (decided
/// 2026-10-16): the ids the show, film or artist has with the metadata
/// providers Jellyfin knows (TMDB, TVDB, AniDB, MusicBrainz, …) and on the
/// Jellyfin server itself (`jellyfin:<server>`), and which part of it, if
/// any: an episode by its number (`S1E1`), a song by its own id. So a show
/// renamed (in another metadata language, on another server, or in Manage
/// tags) keeps its tag.
final class const JellyfinTagId({
  /// The ids, by provider, lowercase (`tmdb`).
  required final Map<String, String> ids,

  /// Which part of it; null for the whole.
  final String? part,
}) with Equatable {
  /// Whether this and [other] stand for the same: the same part of what
  /// shares an id with a provider.
  bool sameAs(JellyfinTagId other) =>
      part == other.part &&
      ids.entries.any((entry) => other.ids[entry.key] == entry.value);

  @override
  List<Object?> get props => [ids, part];
}

/// A tag as something else refers to it, settings say: by its `id`, and by
/// its `name` for when the id is gone, the tag having folded into another of
/// that name (see `Tagging.idsOf`).
typedef TagRef = ({String id, String name});

/// [name] as tags are named: without spaces around it, with one space where
/// it had several, and in the case it was written in.
String tidyTagName(String name) => name.trim().replaceAll(RegExp(r'\s+'), ' ');

/// [name] as tags are told apart: tidied ([tidyTagName]) and in lowercase.
/// Two names are the same tag when this makes them equal, so `Noun` and
/// `noun` are one tag.
String canonicalTagName(String name) => tidyTagName(name).toLowerCase();

/// Orders tags by name as people read them: whatever their case, ties by
/// case so the order is the same on every device.
int compareTagNames(String a, String b) => switch (canonicalTagName(
  a,
).compareTo(canonicalTagName(b))) {
  0 => a.compareTo(b),
  final order => order,
};

/// A tag's content: its name and colour.
typedef TagContent = ({String name, String colorName});
