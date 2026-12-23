import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';

/// A Jellyfin server as it answers before anyone signs in: where it is,
/// its id and name, and the version it runs.
final class const JellyfinServer({
  required final Uri address,
  required final String id,
  required final String name,
  required final String version,
}) with Equatable {
  @override
  List<Object?> get props => [address, id, name, version];
}

/// Someone a Jellyfin server shows on its login screen, to sign in as.
/// Whether they have a password the server doesn't say: since v10.11
/// Jellyfin keeps it to itself, so nobody learns which accounts are open
/// (decided 2026-10-14).
final class const JellyfinPublicUser({
  required final String id,
  required final String name,
}) with Equatable {
  @override
  List<Object?> get props => [id, name];
}

/// Signed in to a Jellyfin server: as whom, and the token every request
/// carries, which the device keeps to itself.
final class const JellyfinAccount({
  required final JellyfinServer server,
  required final String userId,
  required final String userName,
  required final String token,
}) with Equatable {
  @override
  List<Object?> get props => [server, userId, userName, token];
}

/// What an item of a Jellyfin library is, as far as watching goes.
enum JellyfinItemKind() {
  /// A library: shows, films, …
  library,

  /// A folder of a library.
  folder,

  /// A show, of seasons.
  series,

  /// A season of a show, of episodes.
  season,

  /// An episode of a show.
  episode,

  /// A film.
  movie,

  /// Any other video.
  video,

  /// An artist of a music library, of albums.
  artist,

  /// An album, of songs.
  album,

  /// A song: listened to, its lyrics read (decided 2026-10-13).
  audio,

  /// A book: read, or added to a studyset (Halkyon's ADR 0048); listed by
  /// the books browser alone.
  book,

  /// Anything else: audiobooks, … Not shown.
  other;

  /// Whether it is watched, rather than opened to see what it holds.
  bool get isVideo => this == episode || this == movie || this == video;

  /// Whether it is played (watched or listened to) rather than opened.
  bool get isPlayed => isVideo || this == audio;
}

/// An item of a Jellyfin library: a library, a show, a season, an episode,
/// a film, a folder; with what lists show of it.
final class const JellyfinItem({
  required final String id,
  required final String name,
  required final JellyfinItemKind kind,

  /// For an episode or season, its show's name.
  final String? seriesName,

  /// For an episode, its season's number; for a season, its own.
  final int? seasonNumber,

  /// For an episode, its number within its season.
  final int? episodeNumber,

  /// The year it came out.
  final int? year,

  /// How long it runs.
  final Duration? runTime,

  /// How far it was watched, from 0 to 1; null when it wasn't started, or
  /// isn't a video.
  final double? progress,

  /// Whether it was watched to the end.
  final bool played = false,

  /// Whether it has a picture of its own.
  final bool hasImage = false,

  /// For a song or an album, who made it.
  final String? artist,

  /// For a song, whether it has lyrics: without, there is nothing to learn
  /// from it, and it doesn't open.
  final bool hasLyrics = false,

  /// Its ids with the metadata providers the server knows, by provider in
  /// lowercase (`tmdb`, `tvdb`, `musicbrainztrack`); given when the item
  /// is asked for alone.
  final Map<String, String> providerIds = const {},

  /// For an episode, its show's id on the server.
  final String? seriesId,

  /// For a song, its artist's id on the server.
  final String? artistId,

  /// For a library, what it holds as Jellyfin names it (`tvshows`, `music`,
  /// `books`).
  final String? collectionType,

  /// For a book, its file's format: its extension in lowercase (`pdf`,
  /// `epub`); null where the server doesn't say.
  final String? format,

  /// For a book, its file's size in bytes, where the server says.
  final int? size,

  /// For a book, its file's name, the last part of its path on the server,
  /// where the server says.
  final String? fileName,

  /// For a book, who wrote it, where the server knows.
  final List<String> authors = const [],

  /// For a book, who published it (Jellyfin's studios), where the server
  /// knows.
  final List<String> publishers = const [],

  /// For a book, its genres, where the server knows.
  final List<String> genres = const [],

  /// What it is about, where the server knows.
  final String? overview,
}) with Equatable {
  /// Whether it is a library of books.
  bool get isBookLibrary =>
      kind == JellyfinItemKind.library && collectionType == 'books';

  @override
  List<Object?> get props => [
    id,
    name,
    kind,
    seriesName,
    seasonNumber,
    episodeNumber,
    year,
    runTime,
    progress,
    played,
    hasImage,
    artist,
    hasLyrics,
    providerIds,
    seriesId,
    artistId,
    collectionType,
    format,
    size,
    fileName,
    authors,
    publishers,
    genres,
    overview,
  ];
}

/// A subtitle track of a video, by its [index] among the video's streams:
/// its language (ISO 639-2, `jpn`, as Jellyfin names them; null when the
/// file says none), its title, and whether it is text (it can be read and
/// looked up) or pictures (Blu-ray's and DVD's, which can't). A forced track
/// covers only what the sound doesn't say (signs, another language, a film's
/// signed scenes); one for the hard of hearing (SDH, closed captions) has
/// all that is said, with who says it and the sounds besides.
final class const JellyfinSubtitleTrack({
  required final int index,
  required final String title,
  final String? language,
  final bool isText = true,
  final bool isDefault = false,
  final bool isForced = false,
  final bool isHearingImpaired = false,
}) with Equatable {
  @override
  List<Object?> get props => [
    index,
    title,
    language,
    isText,
    isDefault,
    isForced,
    isHearingImpaired,
  ];
}

/// An audio track of a video, by its [index] among the video's streams: its
/// language (ISO 639-2, as for subtitles) and its title.
final class const JellyfinAudioTrack({
  required final int index,
  required final String title,
  final String? language,
  final bool isDefault = false,
}) with Equatable {
  @override
  List<Object?> get props => [index, title, language, isDefault];
}

/// What watching a video or listening to a song takes: it ([itemId]) in the
/// version chosen ([mediaSourceId]), its subtitle and audio tracks, how
/// long it runs and where it was left off, the session Jellyfin is told
/// about, and whether it is sound alone ([audioOnly]: a song).
final class const JellyfinPlayback({
  required final String itemId,
  required final String mediaSourceId,
  required final String playSessionId,
  required final List<JellyfinSubtitleTrack> subtitles,
  final List<JellyfinAudioTrack> audio = const [],
  final Duration? runTime,
  final Duration resumeAt = Duration.zero,
  final bool audioOnly = false,

  /// How the file is stored, as Jellyfin names it (`mkv`; several for one
  /// file, as `mkv,webm`), and its video's codec (`hevc`): it streams as
  /// stored, which a browser may not play (Halkyon's ADR 0046, D6).
  final String? container,
  final String? videoCodec,
}) with Equatable {
  @override
  List<Object?> get props => [
    itemId,
    mediaSourceId,
    playSessionId,
    subtitles,
    audio,
    runTime,
    resumeAt,
    audioOnly,
    container,
    videoCodec,
  ];
}

/// Of [tracks], the one to read in [language] (BCP 47): a whole one, never
/// a forced track, which leaves out all the sound says; captions for the
/// hard of hearing only without plain ones, as names and sounds stand among
/// the words there; the one marked default first. Null without a language,
/// or without such a track.
JellyfinSubtitleTrack? subtitleTrackIn(
  List<JellyfinSubtitleTrack> tracks,
  String? language,
) {
  if (language == null) {
    return null;
  }
  final codes = jellyfinLanguagesOf(language);
  final whole = [
    for (final track in tracks)
      if (codes.contains(track.language?.toLowerCase()) && !track.isForced)
        track,
  ];
  return _firstOf([
        for (final track in whole)
          if (!track.isHearingImpaired) track,
      ]) ??
      _firstOf(whole);
}

JellyfinSubtitleTrack? _firstOf(List<JellyfinSubtitleTrack> tracks) =>
    tracks.where((track) => track.isDefault).firstOrNull ?? tracks.firstOrNull;

/// Of [tracks], the sound in [language] (BCP 47): files often mark every
/// track default, so a track in the language wins over the file's own
/// first; a commentary or a description of the picture only without
/// another. Null without a language, or without a track in it.
JellyfinAudioTrack? audioTrackIn(
  List<JellyfinAudioTrack> tracks,
  String? language,
) {
  if (language == null) {
    return null;
  }
  final codes = jellyfinLanguagesOf(language);
  final inLanguage = [
    for (final track in tracks)
      if (codes.contains(track.language?.toLowerCase())) track,
  ];
  bool aside(JellyfinAudioTrack track) =>
      _asideTitle.hasMatch(track.title.toLowerCase());
  return inLanguage.where((track) => !aside(track)).firstOrNull ??
      inLanguage.firstOrNull;
}

/// Titles of sound beside a film's own: a commentary, a description of the
/// picture for the blind.
final _asideTitle = RegExp('commentary|kommentar|description|audiodeskription');

/// Every name a player may give the language Jellyfin calls [code] (ISO
/// 639-2): the code itself, its other ISO 639-2 form and its BCP 47 name,
/// as Android names languages: `jpn` → `jpn`, `ja`.
Set<String> languageNamesOf(String? code) {
  if (code == null) {
    return const {};
  }
  final lower = code.toLowerCase();
  for (final MapEntry(key: bcp47, value: codes) in _iso6392.entries) {
    if (codes.contains(lower)) {
      return {...codes, bcp47};
    }
  }
  return {lower};
}

/// A show, season, film or video of a Jellyfin server tied to a studyset:
/// what the studyset is learnt from, listed first when watching from it.
/// Ties follow the person to their other devices in their settings (decided
/// 2026-10-13), so they hold the server's and the item's ids alone, random
/// ids of the person's own server: its name and what it is come from the
/// server when shown, and the instance never learns the titles.
final class const JellyfinTie({
  required final String serverId,
  required final String itemId,
}) with Equatable {
  @override
  List<Object?> get props => [serverId, itemId];
}

/// What the device keeps of Jellyfin: its own id there and the account it
/// is signed in with. The device's alone: the token signs in to the
/// person's server.
final class const JellyfinState({
  required final String deviceId,
  final JellyfinAccount? account,
}) with Equatable {
  /// This state signed in with [account], or signed out without.
  JellyfinState withAccount(JellyfinAccount? account) =>
      JellyfinState(deviceId: deviceId, account: account);

  @override
  List<Object?> get props => [deviceId, account];
}

/// A tag a card made from a Jellyfin item gets: its name, and what it
/// stands for whatever it is called; null where nothing says.
typedef JellyfinTag = ({String name, JellyfinTagId? id});

/// The tags a card made from [item] gets (decided 2026-10-13), each made
/// for Jellyfin (`Tag.fromJellyfin`, which the settings can hide on cards
/// being studied): the show's (or the film's or video's own) name, the
/// `whole`; and the episode's own, "あかね噺 S1 E1", the `part`, so the
/// episode's words can be studied together. A song's are its artist's and
/// "宝鐘マリン · 幽霊船戦".
///
/// Each says what it stands for (decided 2026-10-16), so a show renamed
/// keeps its tags: the whole by the ids of [whole], the show or the artist
/// asked for alone (else by its id on the server [serverId]), or a film's
/// own; the part by those and the episode's number, or by its own ids.
({JellyfinTag whole, JellyfinTag? part}) jellyfinTagsOf(
  JellyfinItem item, {
  required String? serverId,
  JellyfinItem? whole,
}) {
  Map<String, String> idsOf(JellyfinItem item) => {
    ...item.providerIds,
    if (serverId != null) 'jellyfin:$serverId': item.id,
  };
  Map<String, String> wholeIds(String? id) => switch ((whole, id)) {
    (final whole?, _) => idsOf(whole),
    (null, final id?) when serverId != null => {'jellyfin:$serverId': id},
    _ => const {},
  };
  JellyfinTagId? idOf(Map<String, String> ids, [String? part]) =>
      ids.isEmpty ? null : JellyfinTagId(ids: ids, part: part);
  // A song, or an episode without a number, by its own first id.
  String ownPart() =>
      switch ((item.providerIds.entries.toList()
            ..sort((a, b) => a.key.compareTo(b.key)))
          .firstOrNull) {
        final first? => '${first.key}:${first.value}',
        null => 'jellyfin:$serverId/${item.id}',
      };
  switch (item) {
    case JellyfinItem(kind: JellyfinItemKind.audio, artist: final artist?):
      final ids = wholeIds(item.artistId);
      return (
        whole: (name: artist, id: idOf(ids)),
        part: (name: '$artist · ${item.name}', id: idOf(ids, ownPart())),
      );
    case JellyfinItem(
      seriesName: final series?,
      seasonNumber: final season?,
      episodeNumber: final episode?,
    ):
      final ids = wholeIds(item.seriesId);
      return (
        whole: (name: series, id: idOf(ids)),
        part: (
          name: '$series S$season E$episode',
          id: idOf(ids, 'S${season}E$episode'),
        ),
      );
    case JellyfinItem(seriesName: final series?):
      final ids = wholeIds(item.seriesId);
      return (
        whole: (name: series, id: idOf(ids)),
        part: (name: '$series · ${item.name}', id: idOf(ids, ownPart())),
      );
    case _:
      return (whole: (name: item.name, id: idOf(idsOf(item))), part: null);
  }
}

/// Jellyfin's languages (ISO 639-2, both the bibliographic and the
/// terminological codes) for a language as studysets name it (BCP 47), so
/// a studyset's front language finds its subtitles: `ja` → `jpn`.
Set<String> jellyfinLanguagesOf(String language) =>
    _iso6392[language.split('-').first.toLowerCase()] ?? {language};

const _iso6392 = {
  'ja': {'jpn'},
  'zh': {'chi', 'zho'},
  'ko': {'kor'},
  'en': {'eng'},
  'de': {'ger', 'deu'},
  'fr': {'fre', 'fra'},
  'es': {'spa'},
  'it': {'ita'},
  'pt': {'por'},
  'ru': {'rus'},
  'nl': {'dut', 'nld'},
  'sv': {'swe'},
  'pl': {'pol'},
  'tr': {'tur'},
  'ar': {'ara'},
  'he': {'heb'},
  'hi': {'hin'},
  'th': {'tha'},
  'vi': {'vie'},
  'id': {'ind'},
  'uk': {'ukr'},
  'cs': {'cze', 'ces'},
  'el': {'gre', 'ell'},
};
