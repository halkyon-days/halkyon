import 'dart:async';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:video_player/video_player.dart';

/// Where a playing video is: its [position] of its [duration], whether it
/// is [playing] or waiting for data ([buffering]), its shape, and why it
/// can't play ([error]).
final class const MediaState({
  final Duration position = Duration.zero,
  final Duration duration = Duration.zero,
  final bool playing = false,
  final bool buffering = false,
  final double aspectRatio = 16 / 9,
  final String? error,
}) with Equatable {
  @override
  List<Object?> get props => [
    position,
    duration,
    playing,
    buffering,
    aspectRatio,
    error,
  ];
}

/// A video being played: its [state] as it changes, the controls, and the
/// picture to show ([view]).
abstract interface class MediaPlayback() {
  /// Where it is, as it changes: at least ten times a second while it
  /// plays.
  ValueListenable<MediaState> get state;

  Future<void> play();

  Future<void> pause();

  Future<void> seekTo(Duration position);

  /// The picture, filling the box it is given at the video's shape.
  Widget view();

  /// The video's audio tracks, in the file's order, once it is loaded;
  /// empty where the player can't tell them apart or choose, which then
  /// plays the file's own choice.
  Future<List<MediaAudioTrack>> audioTracks();

  /// Plays [track]'s sound, one of [audioTracks].
  Future<void> selectAudio(MediaAudioTrack track);

  /// Stops it, and lets go of what it held.
  Future<void> dispose();
}

/// An audio track of the video playing, as its player knows it: its [id]
/// there, and its [language] as the file or the player names it (`jpn` in
/// libmpv, `ja` on Android).
final class const MediaAudioTrack({
  required final String id,
  final String? language,
}) with Equatable {
  @override
  List<Object?> get props => [id, language];
}

/// Of a player's [tracks], the one the file holds at [position] among its
/// audio tracks, in one of [languages]: there if the player lists it there
/// in such a language (or names none), else the first it names so. Null
/// when the player names none so.
MediaAudioTrack? audioTrackAt(
  List<MediaAudioTrack> tracks, {
  required int position,
  required Set<String> languages,
}) {
  bool inLanguage(MediaAudioTrack track) =>
      languages.contains(track.language?.toLowerCase());
  if (position >= 0 && position < tracks.length) {
    final there = tracks[position];
    if (there.language == null || inLanguage(there)) {
      return there;
    }
  }
  return tracks.where(inLanguage).firstOrNull;
}

/// Plays videos streamed from a server, in the app.
abstract interface class MediaPlayers() {
  /// Whether this device plays them; else there is nothing to watch with.
  bool get available;

  /// Whether they play in a browser, which plays only some formats
  /// (Halkyon's ADR 0046, D6): a video that fails there is named so.
  bool get inBrowser;

  /// [url] opened, sending [headers] with each request, paused at [start].
  /// Throws when it can't be opened.
  Future<MediaPlayback> open(
    Uri url, {
    Map<String, String> headers = const {},
    Duration start = Duration.zero,
  });
}

/// [MediaPlayers] of each platform: on Linux and Windows media_kit's
/// libmpv (on Linux the system's, which a build needs as libmpv-dev and the
/// snap brings along; media_kit_video links it, so the app doesn't start
/// without it; set up as the first video opens, which says so should that
/// still fail); elsewhere flutter.dev's
/// `video_player` (ExoPlayer on Android, AVPlayer on iOS and macOS).
/// media_kit is used directly, not behind `video_player`, as libmpv would
/// draw a video's own subtitles over it, which `video_player` can't turn
/// off: the app shows them itself.
class PlatformMediaPlayers() implements MediaPlayers {
  static bool? _mediaKitReady;

  // A browser plays through `video_player` too, and has no Platform.
  bool get _usesMediaKit => !kIsWeb && (Platform.isLinux || Platform.isWindows);

  @override
  bool get available => !_usesMediaKit || _setUpMediaKit();

  @override
  bool get inBrowser => kIsWeb;

  static bool _setUpMediaKit() {
    if (_mediaKitReady case final ready?) {
      return ready;
    }
    try {
      MediaKit.ensureInitialized();
      return _mediaKitReady = true;
    } on Object catch (error) {
      debugPrint("Videos can't play here: $error");
      return _mediaKitReady = false;
    }
  }

  @override
  Future<MediaPlayback> open(
    Uri url, {
    Map<String, String> headers = const {},
    Duration start = Duration.zero,
  }) async {
    if (!available) {
      throw UnsupportedError('No video player here');
    }
    return _usesMediaKit
        ? await _MediaKitPlayback.open(url, headers: headers, start: start)
        : await _VideoPlayerPlayback.open(url, headers: headers, start: start);
  }
}

class _MediaKitPlayback(final Player _player, final VideoController _video)
    implements MediaPlayback {
  final _state = ValueNotifier(const MediaState());
  final _subscriptions = <StreamSubscription<Object?>>[];
  String? _error;

  /// The picture's output is attached before the file opens: libmpv opens
  /// a file without one as sound alone, and the picture then stays black.
  static Future<MediaPlayback> open(
    Uri url, {
    required Map<String, String> headers,
    required Duration start,
  }) async {
    final player = Player();
    final playback = _MediaKitPlayback(player, VideoController(player))
      ..listen();
    try {
      await playback._player.open(
        Media(
          '$url',
          httpHeaders: headers,
          start: start > Duration.zero ? start : null,
        ),
        play: false,
      );
      await playback._player.setSubtitleTrack(SubtitleTrack.no());
    } on Object {
      await playback.dispose();
      rethrow;
    }
    return playback;
  }

  @override
  ValueListenable<MediaState> get state => _state;

  /// Follows the player from here on; keeps its own subtitles off, as
  /// libmpv chooses a track by itself once the video loaded.
  void listen() {
    final stream = _player.stream;
    _subscriptions.addAll([
      stream.position.listen((_) => _update()),
      stream.duration.listen((_) => _update()),
      stream.playing.listen((_) => _update()),
      stream.buffering.listen((_) => _update()),
      stream.width.listen((_) => _update()),
      stream.height.listen((_) => _update()),
      stream.error.listen((error) {
        _error = error;
        _update();
      }),
      stream.track.listen((track) {
        if (track.subtitle.id != 'no') {
          unawaited(_player.setSubtitleTrack(SubtitleTrack.no()));
        }
      }),
    ]);
  }

  void _update() {
    final state = _player.state;
    final width = state.width ?? 0;
    final height = state.height ?? 0;
    _state.value = MediaState(
      position: state.position,
      duration: state.duration,
      playing: state.playing,
      buffering: state.buffering,
      aspectRatio: width > 0 && height > 0 ? width / height : 16 / 9,
      error: _error,
    );
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seekTo(Duration position) => _player.seek(position);

  @override
  Future<List<MediaAudioTrack>> audioTracks() async {
    bool real(AudioTrack track) => track.id != 'auto' && track.id != 'no';
    var tracks = _player.state.tracks.audio.where(real);
    if (tracks.isEmpty) {
      // libmpv lists them once the file is read.
      final read = await _player.stream.tracks
          .firstWhere((tracks) => tracks.audio.any(real))
          .timeout(const Duration(seconds: 5), onTimeout: Tracks.new);
      tracks = read.audio.where(real);
    }
    return [
      for (final track in tracks)
        MediaAudioTrack(id: track.id, language: track.language),
    ];
  }

  @override
  Future<void> selectAudio(MediaAudioTrack track) async {
    final chosen = _player.state.tracks.audio
        .where((audio) => audio.id == track.id)
        .firstOrNull;
    if (chosen != null) {
      await _player.setAudioTrack(chosen);
    }
  }

  /// The picture alone, at its shape, without bars of its own around it:
  /// what is beside it is the screen's.
  @override
  Widget view() => ValueListenableBuilder(
    valueListenable: _state,
    builder: (context, state, _) => AspectRatio(
      aspectRatio: state.aspectRatio,
      child: Video(
        controller: _video,
        controls: null,
        fill: Colors.transparent,
        subtitleViewConfiguration: const SubtitleViewConfiguration(
          visible: false,
        ),
      ),
    ),
  );

  @override
  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _player.dispose();
    _state.dispose();
  }
}

class _VideoPlayerPlayback(final VideoPlayerController _controller)
    implements MediaPlayback {
  late final _state = ValueNotifier(_read());

  static Future<MediaPlayback> open(
    Uri url, {
    required Map<String, String> headers,
    required Duration start,
  }) async {
    final controller = VideoPlayerController.networkUrl(
      url,
      httpHeaders: headers,
    );
    try {
      await controller.initialize();
      if (start > Duration.zero) {
        await controller.seekTo(start);
      }
    } on Object {
      await controller.dispose();
      rethrow;
    }
    return _VideoPlayerPlayback(controller)..listen();
  }

  @override
  ValueListenable<MediaState> get state => _state;

  /// Follows the controller from here on.
  void listen() => _controller.addListener(_update);

  void _update() => _state.value = _read();

  MediaState _read() {
    final value = _controller.value;
    return MediaState(
      position: value.position,
      duration: value.duration,
      playing: value.isPlaying,
      buffering: value.isBuffering,
      aspectRatio: value.isInitialized && value.aspectRatio > 0
          ? value.aspectRatio
          : 16 / 9,
      error: value.hasError ? value.errorDescription ?? '' : null,
    );
  }

  @override
  Future<void> play() => _controller.play();

  @override
  Future<void> pause() => _controller.pause();

  @override
  Future<void> seekTo(Duration position) => _controller.seekTo(position);

  @override
  Widget view() => AspectRatio(
    aspectRatio: _state.value.aspectRatio,
    child: VideoPlayer(_controller),
  );

  @override
  Future<List<MediaAudioTrack>> audioTracks() async {
    if (!_controller.isAudioTrackSupportAvailable()) {
      return const [];
    }
    return [
      for (final track in await _controller.getAudioTracks())
        MediaAudioTrack(id: track.id, language: track.language),
    ];
  }

  @override
  Future<void> selectAudio(MediaAudioTrack track) =>
      _controller.selectAudioTrack(track.id);

  @override
  Future<void> dispose() async {
    _controller.removeListener(_update);
    await _controller.dispose();
    _state.dispose();
  }
}
