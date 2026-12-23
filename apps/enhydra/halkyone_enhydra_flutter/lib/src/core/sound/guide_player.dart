import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

/// Where a recording of the library plays from (ADR 0038, D16): the
/// instance, or the device where the person kept it.
sealed class const GuideSource();

/// A recording on the instance, fetched as it plays.
final class const GuideUrl(final Uri url) extends GuideSource;

/// A recording kept on the device.
final class const GuideFile(final String path) extends GuideSource;

/// Plays the library's recordings (ADR 0038, D16): a guided item, or a
/// sound looped under a silent sitting. One for the whole app, beside the
/// bells' own.
abstract interface class GuidePlayer() {
  /// Where the playing has got to, as it moves.
  Stream<Duration> get positions;

  /// Fires when a recording played to its end (never for one looped).
  Stream<void> get finished;

  /// Plays [source] from its start, again and again where [loop]; throws
  /// where it can't.
  Future<void> play(GuideSource source, {bool loop = false});

  Future<void> pause();

  Future<void> resume();

  Future<void> seek(Duration position);

  /// Stops what plays.
  Future<void> stop();

  /// Lets go of the device's player.
  Future<void> dispose();
}

/// [GuidePlayer] playing nothing: where the device plays no sound.
class const NoGuidePlayer() implements GuidePlayer {
  @override
  Stream<Duration> get positions => const Stream.empty();

  @override
  Stream<void> get finished => const Stream.empty();

  @override
  Future<void> play(GuideSource source, {bool loop = false}) async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<void> seek(Duration position) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

/// [GuidePlayer] on `audioplayers`, as the bells: the platform's player
/// (ExoPlayer, AVPlayer, GStreamer, Media Foundation), which fetches a
/// recording on the instance by ranges as it plays. Only while the app
/// runs in front: playing on with the screen off is for later (D16).
class AudioplayersGuidePlayer() implements GuidePlayer {
  final _player = AudioPlayer();

  @override
  Stream<Duration> get positions => _player.onPositionChanged;

  @override
  Stream<void> get finished => _player.onPlayerComplete;

  @override
  Future<void> play(GuideSource source, {bool loop = false}) async {
    await _player.stop();
    await _player.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
    await _player.play(switch (source) {
      GuideUrl(:final url) => UrlSource('$url'),
      GuideFile(:final path) => DeviceFileSource(path),
    });
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> resume() => _player.resume();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> dispose() => _player.dispose();
}
