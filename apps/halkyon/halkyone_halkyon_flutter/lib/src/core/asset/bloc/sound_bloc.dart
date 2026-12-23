import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/data/sound_player.dart';

/// One sound in content: plays it when asked, and stops it again; it also
/// stops when it ends or another sound starts.
class SoundBloc(
  final AssetRepository _assets,
  final SoundPlayer _player,

  /// The sound's asset row.
  final String _assetId,
) extends Bloc<SoundEvent, SoundState> {
  this : super(SoundState.idle) {
    on<SoundEventToggled>(_onToggled);
    on<SoundEventPlayingChanged>((event, emit) {
      if (event.path != null && event.path == _path) {
        emit(SoundState.playing);
      } else if (state == SoundState.playing) {
        emit(SoundState.idle);
      }
    });
    _playing = _player.playing.listen(
      (path) => add(SoundEventPlayingChanged(path)),
    );
  }

  late final StreamSubscription<String?> _playing;

  /// Where this sound's file is, once it was played.
  String? _path;

  Future<void> _onToggled(
    SoundEventToggled event,
    Emitter<SoundState> emit,
  ) async {
    switch (state) {
      case SoundState.playing:
        await _player.stop();
      case SoundState.loading:
        break;
      case SoundState.idle || SoundState.missing || SoundState.unplayable:
        emit(SoundState.loading);
        final file = await _assets.fileOf(_assetId);
        if (file == null) {
          emit(SoundState.missing);
          return;
        }
        _path = file.path;
        try {
          await _player.play(file.path, mimeType: file.mimeType);
        } on Object catch (error) {
          log('Playing a sound failed', name: 'Sound', error: error);
          emit(SoundState.unplayable);
        }
      // Playing shows once the player says so.
    }
  }

  @override
  Future<void> close() async {
    await _playing.cancel();
    if (state == SoundState.playing) {
      await _player.stop();
    }
    await super.close();
  }
}

/// What happens to a sound.
sealed class const SoundEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Play the sound, or stop it if it plays.
final class const SoundEventToggled() extends SoundEvent;

/// The player plays the file at [path] now, or nothing.
final class const SoundEventPlayingChanged(
  /// The file playing, or null.
  final String? path,
) extends SoundEvent {
  @override
  List<Object?> get props => [path];
}

/// How a sound is.
enum SoundState() {
  /// Not playing.
  idle,

  /// Getting its file.
  loading,

  /// Playing.
  playing,

  /// Its file can't be had now: not uploaded yet, or no connection.
  missing,

  /// Its file is here but didn't play: damaged, or in a format the
  /// platform can't decode.
  unplayable,
}
