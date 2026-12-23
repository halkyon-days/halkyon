import 'package:halkyone_taygete_flutter/src/feature/music/data/cadence_model.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_downloads.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// What a recording plays (ADR 0030, D48), chosen on the Record sheet.
enum MusicChoice() {
  /// The kept tracks, chosen by cadence (D47).
  music,

  /// A click at the cadence (D4).
  metronome,

  off,
}

/// Whether [activity] is on foot, where cadence is steps and music plays.
bool playsMusic(Activity activity) =>
    activity == Activity.running ||
    activity == Activity.walking ||
    activity == Activity.hiking;

/// The cadence music starts at on foot before a model or the steps say
/// another: a run's, a walk's.
int usualCadenceOf(Activity activity) =>
    activity == Activity.running ? 165 : 110;

/// What a recording plays, as the recorder takes it (D47, D48), with the
/// cadence model a plan's steps are given cadences by.
typedef RecorderMusic = ({Map<String, Object?> music, CadenceModel? cadence});

/// [choice] for [activity] as the recorder plays it: `tracks`, each kept
/// track with a tempo by its `path` and `bpm` (none for the metronome);
/// `cadence`, where the music starts, the runs' usual one where [cadence]
/// knows it. Null where nothing plays: off, not on foot, or music without a
/// track with a tempo.
Map<String, Object?>? recorderMusicOf(
  MusicChoice choice,
  Activity activity, {
  required KeptMusic kept,
  required String? Function(String id) pathOf,
  CadenceModel? cadence,
}) {
  if (choice == MusicChoice.off || !playsMusic(activity)) {
    return null;
  }
  final tracks = [
    if (choice == MusicChoice.music)
      for (final track in kept.tracks.values)
        if ((track.downloaded, track.tempo, pathOf(track.id)) case (
          true,
          final bpm?,
          final path?,
        ))
          {'path': path, 'bpm': bpm},
  ];
  if (choice == MusicChoice.music && tracks.isEmpty) {
    return null;
  }
  return {
    'tracks': tracks,
    'cadence': activity == Activity.running && cadence != null
        ? cadence.usual
        : usualCadenceOf(activity),
  };
}
