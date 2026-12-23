import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

/// Plays the sounds in content, one at a time.
abstract interface class SoundPlayer() {
  /// The file playing now, or null; fires whenever that changes.
  Stream<String?> get playing;

  /// Plays the sound in the file at [path] of [mimeType]; a sound playing
  /// stops first.
  Future<void> play(String path, {required String mimeType});

  /// Stops the sound playing, if any.
  Future<void> stop();

  /// Stops and lets go of the device's player.
  Future<void> dispose();
}

/// [SoundPlayer] on `audioplayers`: one player for the whole app.
class AudioplayersSoundPlayer() implements SoundPlayer {
  final _player = AudioPlayer();
  final _playing = StreamController<String?>.broadcast();
  String? _path;
  StreamSubscription<PlayerState>? _states;

  @override
  Stream<String?> get playing => _playing.stream;

  @override
  Future<void> play(String path, {required String mimeType}) async {
    _states ??= _player.onPlayerStateChanged.listen((state) {
      if (state != PlayerState.playing) {
        _set(null);
      }
    });
    await _player.stop();
    _set(path);
    try {
      await _player.play(DeviceFileSource(path, mimeType: mimeType));
    } on Object {
      _set(null);
      rethrow;
    }
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    _set(null);
  }

  void _set(String? path) {
    if (path != _path) {
      _path = path;
      _playing.add(path);
    }
  }

  @override
  Future<void> dispose() async {
    await _states?.cancel();
    await _player.dispose();
    await _playing.close();
  }
}
