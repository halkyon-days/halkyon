import 'dart:developer';

import 'package:audioplayers/audioplayers.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/model/enhydra_settings.dart';

/// Rings a sitting's bells (ADR 0038, D5).
abstract interface class BellPlayer() {
  /// Rings [bell] once; a bell still ringing stops first.
  Future<void> ring(Bell bell);

  /// Lets go of the device's player.
  Future<void> dispose();
}

/// [BellPlayer] ringing nothing: where the device plays no sound.
class const NoBells() implements BellPlayer {
  @override
  Future<void> ring(Bell bell) async {}

  @override
  Future<void> dispose() async {}
}

/// [BellPlayer] on `audioplayers`, from the app's assets, as Learn plays
/// its sounds: one player for the whole app.
class AudioplayersBellPlayer() implements BellPlayer {
  final _player = AudioPlayer();

  @override
  Future<void> ring(Bell bell) async {
    try {
      await _player.stop();
      await _player.play(AssetSource(bell.asset));
    } on Object catch (error) {
      // A bell that can't ring never stops the sitting.
      log('The bell not rung: $error', name: 'Bells');
    }
  }

  @override
  Future<void> dispose() => _player.dispose();
}
