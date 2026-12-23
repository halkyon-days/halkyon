import 'dart:async';
import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/core/video/media_players.dart';
import 'package:halkyone_halkyon_flutter/src/core/video/subtitles.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_adder.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/entry_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/sentence_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/word_filter.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_focus.dart';

/// How far opening a video got.
enum WatchStatus() {
  /// Its playback and subtitles are being asked for.
  loading,

  /// They came: the subtitles show, the video plays if it can.
  ready,

  /// The server couldn't give them ([WatchState.problem]).
  failed,
}

/// A word of the subtitles chosen: the `part` of the `line`.
typedef WatchSelection = ({int line, int part});

/// A stretch of the `line` chosen by hand (decided 2026-10-13: by
/// characters): its `text`, from `start` to before `end`, as offsets into
/// the line as it shows, joined into one.
typedef WatchStretch = ({int line, int start, int end, String text});

/// A word met in a video: the entry it is, the form it was first met in,
/// how often it comes, and the line it first comes in.
typedef VideoWord = ({
  DictionaryWord entry,
  String form,
  int count,
  int firstLine,
});

/// Watching a video to learn from: its subtitles in the studyset's language
/// ([lines]) cut into words, their translation, the line shown, the word
/// chosen, the words of the whole video, and which of them the studyset
/// holds ([known]).
final class const WatchState({
  final WatchStatus status = WatchStatus.loading,
  final JellyfinProblem? problem,

  /// The device has no player: the subtitles show without the video.
  final bool playerMissing = false,

  /// The player couldn't open the video.
  final bool playerFailed = false,

  /// Where it failed in a browser, how the video is stored, as far as the
  /// server said (Halkyon's ADR 0046, D6): browsers play only some formats.
  final ({String? container, String? codec})? failedInBrowser,
  final JellyfinItem? item,

  /// The video's subtitle tracks that are text.
  final List<JellyfinSubtitleTrack> tracks = const [],

  /// The track in the studyset's language, read and looked up.
  final JellyfinSubtitleTrack? studyTrack,

  /// The track in its other language, shown beneath.
  final JellyfinSubtitleTrack? translationTrack,

  /// The video's audio tracks.
  final List<JellyfinAudioTrack> audioTracks = const [],

  /// The one played: at first the one in the studyset's language, null
  /// while the file's own plays.
  final JellyfinAudioTrack? audioTrack,
  final List<SubtitleCue> lines = const [],
  final List<SubtitleCue> translations = const [],

  /// The index of the line shown: the last one that started.
  final int? line,

  /// The lines cut into words so far, by index.
  final Map<int, List<SentencePart>> parts = const {},
  final WatchSelection? selected,

  /// The stretch chosen by hand, in place of a word ([selected]).
  final WatchStretch? stretch,

  /// The [stretch] looked up as one word: no entries when the dictionary
  /// has none; null while it is looked up.
  final SentencePart? stretchPart,

  /// Whether looking the [stretch] up failed.
  final bool stretchFailed = false,

  /// The dictionary entries cards of the studyset were made from.
  final Set<DictionaryRef> known = const {},

  /// The words of the whole video, the most frequent first; null while
  /// they are found.
  final List<VideoWord>? words,
  final bool pauseAtLineEnd = false,

  /// Which of the video's words its list shows.
  final WordFilter filter = const WordFilter(),

  /// Whether it is a song, whose lines are its lyrics (decided 2026-10-13).
  final bool song = false,

  /// Whether the lines are timed: a song's lyrics may be text alone, read
  /// whole, followed by no line.
  final bool synced = true,

  /// Where the studyset's cards made from entries stand, by entry.
  final Map<DictionaryRef, CardSchedule> progress = const {},
}) with Equatable {
  /// The words of the line shown.
  List<SentencePart>? get lineParts => line == null ? null : parts[line];

  /// The translation of [index]'s line.
  String? translationOf(int index) =>
      index < lines.length ? textDuring(translations, lines[index]) : null;

  /// The part chosen: the word, or the stretch once looked up.
  SentencePart? get selectedPart => stretch != null
      ? stretchPart
      : switch (selected) {
          (:final line, :final part) => parts[line]?.elementAtOrNull(part),
          null => null,
        };

  /// The line of the word or the stretch chosen.
  int? get chosenLine => stretch?.line ?? selected?.line;

  /// The video's words the list shows, as [filter] admits them.
  List<VideoWord> get listed => [
    for (final word in words ?? const <VideoWord>[])
      if (filter.admits(word.entry, held: known.contains(word.entry.ref))) word,
  ];

  /// Of the words [listed], those the studyset lacks.
  List<VideoWord> get listedFresh => [
    for (final word in listed)
      if (!known.contains(word.entry.ref)) word,
  ];

  WatchState copyWith({
    WatchStatus? status,
    Object? problem = _same,
    bool? playerMissing,
    bool? playerFailed,
    Object? failedInBrowser = _same,
    JellyfinItem? item,
    List<JellyfinSubtitleTrack>? tracks,
    Object? studyTrack = _same,
    Object? translationTrack = _same,
    List<JellyfinAudioTrack>? audioTracks,
    Object? audioTrack = _same,
    List<SubtitleCue>? lines,
    List<SubtitleCue>? translations,
    Object? line = _same,
    Map<int, List<SentencePart>>? parts,
    Object? selected = _same,
    Object? stretch = _same,
    Object? stretchPart = _same,
    bool? stretchFailed,
    Set<DictionaryRef>? known,
    Object? words = _same,
    bool? pauseAtLineEnd,
    WordFilter? filter,
    Map<DictionaryRef, CardSchedule>? progress,
    bool? song,
    bool? synced,
  }) => WatchState(
    status: status ?? this.status,
    problem: problem == _same ? this.problem : problem as JellyfinProblem?,
    playerMissing: playerMissing ?? this.playerMissing,
    playerFailed: playerFailed ?? this.playerFailed,
    failedInBrowser: failedInBrowser == _same
        ? this.failedInBrowser
        : failedInBrowser as ({String? container, String? codec})?,
    item: item ?? this.item,
    tracks: tracks ?? this.tracks,
    studyTrack: studyTrack == _same
        ? this.studyTrack
        : studyTrack as JellyfinSubtitleTrack?,
    translationTrack: translationTrack == _same
        ? this.translationTrack
        : translationTrack as JellyfinSubtitleTrack?,
    audioTracks: audioTracks ?? this.audioTracks,
    audioTrack: audioTrack == _same
        ? this.audioTrack
        : audioTrack as JellyfinAudioTrack?,
    lines: lines ?? this.lines,
    translations: translations ?? this.translations,
    line: line == _same ? this.line : line as int?,
    parts: parts ?? this.parts,
    selected: selected == _same ? this.selected : selected as WatchSelection?,
    stretch: stretch == _same ? this.stretch : stretch as WatchStretch?,
    stretchPart: stretchPart == _same
        ? this.stretchPart
        : stretchPart as SentencePart?,
    stretchFailed: stretchFailed ?? this.stretchFailed,
    known: known ?? this.known,
    words: words == _same ? this.words : words as List<VideoWord>?,
    pauseAtLineEnd: pauseAtLineEnd ?? this.pauseAtLineEnd,
    filter: filter ?? this.filter,
    progress: progress ?? this.progress,
    song: song ?? this.song,
    synced: synced ?? this.synced,
  );

  @override
  List<Object?> get props => [
    status,
    problem,
    playerMissing,
    playerFailed,
    failedInBrowser,
    item,
    tracks,
    studyTrack,
    translationTrack,
    audioTracks,
    audioTrack,
    lines,
    translations,
    line,
    parts,
    selected,
    stretch,
    stretchPart,
    stretchFailed,
    known,
    words,
    pauseAtLineEnd,
    filter,
    progress,
    song,
    synced,
  ];
}

const _same = Object();

/// Watches the video [itemId] of the Jellyfin server to learn its words
/// into the studyset [studysetId]: opens it where it was left off, follows
/// it line by line, cuts the lines into the words of [dictionary] (none
/// without one: the subtitles show as text), and adds a word as a card,
/// tagged with where it was met. Tells the server how far it got as it
/// goes.
class WatchCubit(
  final JellyfinRepository _jellyfin,
  final MediaPlayers _players,
  final DictionaryRepository _dictionaries,
  final DictionaryAdder _adder,
  final EntryProgress _progress, {
  required final String studysetId,
  required final String itemId,
  required final StudysetLanguages languages,
  required final Dictionary? dictionary,
}) extends Cubit<WatchState> {
  this : super(const WatchState());

  MediaPlayback? _playback;
  JellyfinPlayback? _info;

  /// The line the video last paused after, by itself.
  int? _pausedAfter;

  /// Where the server was last told the video is, and whether it played.
  Duration _reportedAt = Duration.zero;
  bool _wasPlaying = false;

  /// The player, once the video opened.
  MediaPlayback? get playback => _playback;

  /// Opens the video: its playback and subtitles, then the player, then
  /// the words.
  Future<void> start() async {
    final JellyfinPlayback info;
    try {
      final item = await _jellyfin.item(itemId);
      _whole = await _wholeOf(item);
      info = await _jellyfin.playback(itemId);
      _info = info;
      final text = [
        for (final track in info.subtitles)
          if (track.isText) track,
      ];
      final study = subtitleTrackIn(text, languages.front);
      final translation = subtitleTrackIn([
        for (final track in text)
          if (track != study) track,
      ], languages.back ?? 'en');
      // A song's lines are its lyrics, without a translation.
      final lyrics = info.audioOnly
          ? await _jellyfin.lyrics(itemId, runTime: info.runTime)
          : null;
      final lines = lyrics?.lines ?? await _cues(info, study);
      final translations = lyrics == null
          ? await _cues(info, translation)
          : const <SubtitleCue>[];
      final synced = lyrics?.synced ?? true;
      // The cards read once, for both.
      final held = await _adder.heldIn(studysetId);
      final known = held.keys.toSet();
      final progress = await _progress.of(held);
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          status: WatchStatus.ready,
          item: item,
          tracks: text,
          studyTrack: study,
          translationTrack: translation,
          audioTracks: info.audio,
          audioTrack: audioTrackIn(info.audio, languages.front),
          lines: lines,
          translations: translations,
          line: synced ? lastCueIndex(lines, info.resumeAt) : null,
          song: info.audioOnly,
          synced: synced,
          known: known,
          progress: progress,
        ),
      );
    } on JellyfinException catch (error) {
      if (!isClosed) {
        emit(
          state.copyWith(status: WatchStatus.failed, problem: error.problem),
        );
      }
      return;
    }
    await _open(info);
    await _findWords();
  }

  Future<List<SubtitleCue>> _cues(
    JellyfinPlayback info,
    JellyfinSubtitleTrack? track,
  ) async => track == null ? const [] : await _jellyfin.subtitles(info, track);

  Future<void> _open(JellyfinPlayback info) async {
    if (!_players.available) {
      emit(state.copyWith(playerMissing: true));
      return;
    }
    final stream = _jellyfin.streamOf(info);
    if (stream == null) {
      return;
    }
    try {
      final playback = await _players.open(
        stream.url,
        headers: stream.headers,
        start: info.resumeAt,
      );
      if (isClosed) {
        await playback.dispose();
        return;
      }
      _playback = playback;
      _reportedAt = info.resumeAt;
      playback.state.addListener(_follow);
      unawaited(_jellyfin.report(info, info.resumeAt, started: true));
      // Shows the picture.
      emit(state.copyWith(playerFailed: false));
      if (state.audioTrack case final audio?) {
        await _play(audio);
      }
    } on Object {
      if (!isClosed) {
        emit(
          state.copyWith(
            playerFailed: true,
            failedInBrowser: _players.inBrowser
                ? (container: info.container, codec: info.videoCodec)
                : null,
          ),
        );
      }
    }
  }

  /// Follows the player: the line shown, pausing after a line when asked,
  /// and telling the server how far it got once a minute and on pausing.
  void _follow() {
    final playback = _playback;
    final info = _info;
    if (playback == null || info == null || isClosed) {
      return;
    }
    final now = playback.state.value;
    final index = state.synced ? lastCueIndex(state.lines, now.position) : null;
    if (index != state.line) {
      emit(state.copyWith(line: index));
      if (index != null) {
        unawaited(_cut([index, index + 1]));
      }
    }
    if (state.pauseAtLineEnd &&
        now.playing &&
        index != null &&
        _pausedAfter != index) {
      final end = state.lines[index].end;
      if (now.position >= end - const Duration(milliseconds: 150) &&
          now.position < end + const Duration(seconds: 1)) {
        _pausedAfter = index;
        unawaited(playback.pause());
      }
    }
    if (_wasPlaying && !now.playing ||
        (now.position - _reportedAt).abs() > const Duration(minutes: 1)) {
      _reportedAt = now.position;
      unawaited(_jellyfin.report(info, now.position, paused: !now.playing));
    }
    _wasPlaying = now.playing;
  }

  /// Cuts the lines [indices] into words, those not cut yet.
  Future<void> _cut(List<int> indices) async {
    final dictionary = this.dictionary;
    final wanted = [
      for (final index in indices)
        if (index >= 0 &&
            index < state.lines.length &&
            !state.parts.containsKey(index))
          index,
    ];
    if (dictionary == null || wanted.isEmpty) {
      return;
    }
    try {
      final cut = await _dictionaries.wordsOf(dictionary, [
        for (final index in wanted) state.lines[index].text,
      ]);
      if (!isClosed) {
        emit(
          state.copyWith(
            parts: {
              ...state.parts,
              for (final (i, index) in wanted.indexed) index: cut[i],
            },
          ),
        );
      }
    } on Object {
      // Unreachable: the line shows as text, and is cut once it can be.
    }
  }

  /// Cuts the line shown, then all of them, and counts the video's words.
  Future<void> _findWords() async {
    if (dictionary == null) {
      emit(state.copyWith(words: const <VideoWord>[]));
      return;
    }
    if (state.line case final line?) {
      await _cut([line, line + 1]);
    }
    await _cut([
      for (var index = 0; index < state.lines.length; index++) index,
    ]);
    if (!isClosed) {
      emit(state.copyWith(words: videoWords(state.parts)));
    }
  }

  /// Cuts every line anew, once the dictionaries came onto the device
  /// (ADR 0012): the lines cut before were cut through the instance, the
  /// longest words first, and the device cuts them as Jisho.org does.
  Future<void> recut() async {
    emit(
      state.copyWith(
        parts: const {},
        words: null,
        selected: null,
        stretch: null,
        stretchPart: null,
      ),
    );
    await _findWords();
  }

  /// Chooses the [part] of the [line]: its entries show, and the video
  /// pauses, as reading a word takes a moment.
  void select(int line, int part) {
    emit(state.copyWith(selected: (line: line, part: part), stretch: null));
    unawaited(_playback?.pause());
  }

  /// Chooses the characters of the [line] from [start] to before [end],
  /// [text], by hand, and looks them up as one word; the video pauses, as
  /// for a word.
  Future<void> selectStretch(int line, int start, int end, String text) async {
    final stretch = (line: line, start: start, end: end, text: text);
    emit(
      state.copyWith(
        selected: null,
        stretch: stretch,
        stretchPart: null,
        stretchFailed: false,
      ),
    );
    unawaited(_playback?.pause());
    final dictionary = this.dictionary;
    try {
      final part = dictionary == null
          ? SentencePart(text: text, start: start)
          : await _dictionaries.wordOfStretch(dictionary, text, start: start);
      if (!isClosed && state.stretch == stretch) {
        emit(state.copyWith(stretchPart: part));
      }
    } on Exception catch (error) {
      log('Looking up a stretch failed', name: 'Watch', error: error);
      if (!isClosed && state.stretch == stretch) {
        emit(state.copyWith(stretchFailed: true));
      }
    }
  }

  /// Goes to the first line [word] comes in, paused, the word chosen.
  Future<void> showWord(VideoWord word) async {
    final parts = state.parts[word.firstLine] ?? const <SentencePart>[];
    final part = parts.indexWhere(
      (part) => part.entries.firstOrNull?.ref == word.entry.ref,
    );
    _pausedAfter = null;
    await _playback?.pause();
    await _playback?.seekTo(state.lines[word.firstLine].start);
    if (!isClosed && part >= 0) {
      emit(
        state.copyWith(
          line: word.firstLine,
          selected: (line: word.firstLine, part: part),
          stretch: null,
        ),
      );
    }
  }

  /// Chooses no word: the video's words show again.
  void unselect() => emit(state.copyWith(selected: null, stretch: null));

  /// Adds [entry] to the studyset as a card, tagged with the show and the
  /// episode. Its hints are the dictionary's examples alone, never the line
  /// it was met in (decided 2026-10-13): Tatoeba's sentences are checked,
  /// a line may be wrong or mistyped, and every episode's line would pile
  /// up on a common word. It shows as held, and new, at once (decided
  /// 2026-10-16: writing the card and its tags takes a moment); whether it
  /// was written, once it is: a word that couldn't be is taken back.
  Future<bool> add(DictionaryWord entry) async {
    if (state.selectedPart == null) {
      return false;
    }
    emit(
      state.copyWith(
        known: {...state.known, entry.ref},
        progress: {...state.progress, entry.ref: _neverStudied},
      ),
    );
    try {
      await _adder.add(studysetId, [entry], jellyfinTags: _tags);
      return true;
    } on Object catch (error, st) {
      log(
        "A word couldn't be added",
        name: 'Watch',
        error: error,
        stackTrace: st,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            known: {...state.known}..remove(entry.ref),
            progress: {...state.progress}..remove(entry.ref),
          ),
        );
      }
      return false;
    }
  }

  /// A card's schedule before its first review.
  static const _neverStudied = CardSchedule(reviewCount: 0);

  /// Where and when the video last went to a line's start ([playLine]).
  ({Duration start, DateTime at})? _wentToLine;

  /// Whether the video, at [position], is where it went to a line moments
  /// ago: the player leaves its controls away then, as for going from line
  /// to line they only flashed (the developer's, 18 Dec 2026).
  bool wentToLineAt(Duration position) {
    final went = _wentToLine;
    return went != null &&
        (position - went.start).abs() < const Duration(seconds: 1) &&
        clock.now().difference(went.at) < const Duration(seconds: 3);
  }

  /// Plays from the start of [index]'s line.
  Future<void> playLine(int index) async {
    final playback = _playback;
    if (playback == null || index < 0 || index >= state.lines.length) {
      return;
    }
    _pausedAfter = null;
    final start = state.lines[index].start;
    _wentToLine = (start: start, at: clock.now());
    await playback.seekTo(start);
    await playback.play();
  }

  /// Plays the line before the one shown, or the one shown from its start
  /// when it is well under way.
  Future<void> previousLine() async {
    final line = state.line;
    final position = _playback?.state.value.position;
    if (line == null || position == null) {
      return;
    }
    final started =
        position - state.lines[line].start > const Duration(seconds: 2);
    await playLine(started ? line : line - 1);
  }

  /// Plays the line after the one shown.
  Future<void> nextLine() => playLine((state.line ?? -1) + 1);

  /// The show or the artist of the item, as asked for alone: what the
  /// metadata providers call it names its tags whatever the server calls
  /// it (decided 2026-10-16); null for none, or should asking fail.
  JellyfinItem? _whole;

  Future<JellyfinItem?> _wholeOf(JellyfinItem item) async {
    final id = switch (item) {
      JellyfinItem(:final seriesId?) => seriesId,
      JellyfinItem(kind: JellyfinItemKind.audio, :final artistId?) => artistId,
      _ => null,
    };
    if (id == null) {
      return null;
    }
    try {
      return await _jellyfin.item(id);
    } on Object catch (error) {
      log(
        "The show or the artist couldn't be read",
        name: 'Watch',
        error: error,
      );
      return null;
    }
  }

  /// The tags a card from this video gets.
  List<JellyfinTag> get _tags => switch (_tagsOf(state.item)) {
    (:final whole, :final part)? => [whole, ?part],
    null => const [],
  };

  ({JellyfinTag whole, JellyfinTag? part})? _tagsOf(JellyfinItem? item) =>
      item == null
      ? null
      : jellyfinTagsOf(
          item,
          serverId: _jellyfin.account?.server.id,
          whole: _whole,
        );

  /// Adds the words [WatchState.listed] that the studyset lacks, in the
  /// list's order, tagged as a word added alone is (decided 2026-10-13:
  /// what a studyset holding none of the video's words is offered in place
  /// of studying); how many became cards.
  Future<int> addListed() async {
    final fresh = [for (final word in state.listedFresh) word.entry];
    if (fresh.isEmpty) {
      return 0;
    }
    final added = await _adder.add(
      studysetId,
      fresh,
      jellyfinTags: _tags,
    );
    if (!isClosed) {
      // New cards, never studied: nothing to read again.
      emit(
        state.copyWith(
          known: {...state.known, for (final entry in fresh) entry.ref},
          progress: {
            ...state.progress,
            for (final entry in fresh) entry.ref: _neverStudied,
          },
        ),
      );
    }
    return added.added;
  }

  /// Whether the studyset holds any word of the video, to study.
  bool get holdsWords =>
      state.words?.any((word) => state.known.contains(word.entry.ref)) ?? false;

  /// Studying the words of this video (decided 2026-10-13): pauses it,
  /// gives the studyset's cards of its words its own tag (those held before
  /// it was watched too), and gives the focus studying that tag's cards,
  /// [cram] or on their schedules; null without the video's words yet.
  Future<StudyFocus?> studyWords({required bool cram}) async {
    final item = state.item;
    final words = state.words;
    if (item == null || words == null) {
      return null;
    }
    if (_playback case final playback? when playback.state.value.playing) {
      await playback.pause();
    }
    final (:whole, :part) = _tagsOf(item)!;
    final tag = await _adder.tagHeld(studysetId, {
      for (final word in words) word.entry.ref,
    }, part ?? whole);
    return StudyFocus(tag: tag, cram: cram);
  }

  /// Plays, or pauses.
  Future<void> playOrPause() async {
    final playback = _playback;
    if (playback == null) {
      return;
    }
    if (playback.state.value.playing) {
      await playback.pause();
    } else {
      await playback.play();
    }
  }

  /// Goes to [position].
  Future<void> seekTo(Duration position) async {
    _pausedAfter = null;
    await _playback?.seekTo(position);
  }

  /// Jumps [by] from where the video is (back when negative), within it.
  Future<void> seekBy(Duration by) async {
    final media = _playback?.state.value;
    if (media == null) {
      return;
    }
    final to = media.position + by;
    await seekTo(
      to < Duration.zero
          ? Duration.zero
          : media.duration > Duration.zero && to > media.duration
          ? media.duration
          : to,
    );
  }

  /// Jumps to [share] of the video: 0 its start, 0.5 its middle.
  Future<void> seekToShare(double share) async {
    final duration = _playback?.state.value.duration;
    if (duration != null) {
      await seekTo(duration * share.clamp(0, 1));
    }
  }

  /// Pauses after each line from now on, or no longer.
  void pauseAtLineEnd({required bool on}) =>
      emit(state.copyWith(pauseAtLineEnd: on));

  /// Lists the video's words [filter] admits.
  void filterWords(WordFilter filter) => emit(state.copyWith(filter: filter));

  /// Reads [track] as the studyset's language, or none.
  Future<void> chooseStudyTrack(JellyfinSubtitleTrack? track) async {
    final info = _info;
    if (info == null) {
      return;
    }
    try {
      final lines = await _cues(info, track);
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          studyTrack: track,
          lines: lines,
          parts: const {},
          selected: null,
          stretch: null,
          words: null,
          line: lastCueIndex(
            lines,
            _playback?.state.value.position ?? Duration.zero,
          ),
        ),
      );
      await _findWords();
    } on JellyfinException catch (error) {
      if (!isClosed) {
        emit(state.copyWith(problem: error.problem));
      }
    }
  }

  /// Shows [track] beneath as the translation, or none.
  Future<void> chooseTranslationTrack(JellyfinSubtitleTrack? track) async {
    final info = _info;
    if (info == null) {
      return;
    }
    try {
      final translations = await _cues(info, track);
      if (!isClosed) {
        emit(
          state.copyWith(translationTrack: track, translations: translations),
        );
      }
    } on JellyfinException catch (error) {
      if (!isClosed) {
        emit(state.copyWith(problem: error.problem));
      }
    }
  }

  /// Plays [track]'s sound instead.
  Future<void> chooseAudioTrack(JellyfinAudioTrack track) async {
    emit(state.copyWith(audioTrack: track));
    await _play(track);
  }

  /// Has the player play [track], found among its own tracks by its place
  /// among the file's and its language: libmpv and Android each name them
  /// their own way (`jpn`, `ja`).
  Future<void> _play(JellyfinAudioTrack track) async {
    final playback = _playback;
    if (playback == null) {
      return;
    }
    try {
      final chosen = audioTrackAt(
        await playback.audioTracks(),
        position: state.audioTracks.indexOf(track),
        languages: languageNamesOf(track.language),
      );
      if (chosen != null) {
        await playback.selectAudio(chosen);
      }
    } on Object {
      // The file's own sound plays on.
    }
  }

  @override
  Future<void> close() async {
    final playback = _playback;
    final info = _info;
    _playback = null;
    if (playback != null) {
      playback.state.removeListener(_follow);
      if (info != null) {
        unawaited(
          _jellyfin.report(info, playback.state.value.position, stopped: true),
        );
      }
      await playback.dispose();
    }
    await super.close();
  }
}

/// The words of a video's lines ([parts], by line), each entry once: how
/// often it comes and where first, the most frequent first. Particles,
/// copulas and auxiliaries come in every line and are left out: they are
/// looked up where they stand.
List<VideoWord> videoWords(Map<int, List<SentencePart>> parts) {
  final byRef = <DictionaryRef, VideoWord>{};
  for (final line in parts.keys.toList()..sort()) {
    for (final part in parts[line]!) {
      final entry = part.entries.firstOrNull;
      if (entry == null || _grammatical(entry)) {
        continue;
      }
      byRef.update(
        entry.ref,
        (word) => (
          entry: word.entry,
          form: word.form,
          count: word.count + 1,
          firstLine: word.firstLine,
        ),
        ifAbsent: () =>
            (entry: entry, form: part.text, count: 1, firstLine: line),
      );
    }
  }
  return byRef.values.toList()..sort(
    (a, b) => a.count != b.count
        ? b.count.compareTo(a.count)
        : a.firstLine.compareTo(b.firstLine),
  );
}

bool _grammatical(DictionaryWord entry) => switch (entry.partOfSpeech) {
  // Wiktionary's: the words that hold a sentence together.
  final pos? => const {
    'article',
    'determiner',
    'pronoun',
    'preposition',
    'postposition',
    'conjunction',
    'particle',
    'contraction',
  }.contains(pos),
  null => _grammaticalInJmdict(entry),
};

bool _grammaticalInJmdict(DictionaryWord entry) => entry.senses.every(
  (sense) =>
      sense.pos.isNotEmpty &&
      sense.pos.every(
        (pos) =>
            pos == 'prt' ||
            pos == 'cop' ||
            pos == 'conj' ||
            pos == 'exp' && entry.headword.length <= 2 ||
            pos.startsWith('aux'),
      ),
);

/// [text] on one line: lines of Japanese or Chinese joined as they are,
/// others with a space.
String oneLine(String text) => text.split('\n').fold('', (joined, line) {
  if (joined.isEmpty) {
    return line;
  }
  return line.isNotEmpty &&
          _isCjk(joined.codeUnitAt(joined.length - 1)) &&
          _isCjk(line.codeUnitAt(0))
      ? '$joined$line'
      : '$joined $line';
});

/// Whether [code] is CJK punctuation, kana, a Han character, or a
/// full-width form.
bool _isCjk(int code) =>
    code >= 0x3000 && code <= 0x9FFF ||
    code >= 0xF900 && code <= 0xFAFF ||
    code >= 0xFF00 && code <= 0xFFEF;
