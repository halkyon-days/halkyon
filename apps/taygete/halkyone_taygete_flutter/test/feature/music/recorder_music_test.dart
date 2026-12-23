import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/cadence_model.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_downloads.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/recorder_music.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/model/music_track.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// What a recording plays, as the recorder takes it (ADR 0030, D48).
void main() {
  const kept = KeptMusic(
    tracks: {
      't1': MusicTrack(id: 't1', name: 'One', bytes: 10, tempo: 172),
      't2': MusicTrack(id: 't2', name: 'Two', bytes: 10, analysed: true),
      't3': MusicTrack(id: 't3', name: 'Three', tempo: 128),
    },
  );
  String pathOf(String id) => '/music/$id';
  const model = CadenceModel(intercept: 150, slope: 8, usual: 176);

  test('music: the downloaded tracks with a tempo, from the cadence the '
      "person's runs had", () {
    expect(
      recorderMusicOf(
        MusicChoice.music,
        Activity.running,
        kept: kept,
        pathOf: pathOf,
        cadence: model,
      ),
      {
        'tracks': [
          {'path': '/music/t1', 'bpm': 172.0},
        ],
        'cadence': 176,
      },
    );
  });

  test("the metronome has no tracks; a walk starts at a walk's cadence", () {
    expect(
      recorderMusicOf(
        MusicChoice.metronome,
        Activity.walking,
        kept: kept,
        pathOf: pathOf,
        cadence: model,
      ),
      {'tracks': <Object?>[], 'cadence': 110},
    );
    expect(
      recorderMusicOf(
        MusicChoice.metronome,
        Activity.running,
        kept: const KeptMusic(),
        pathOf: pathOf,
      ),
      {'tracks': <Object?>[], 'cadence': 165},
    );
  });

  test('off, a ride, or music without a track with a tempo plays nothing', () {
    expect(
      recorderMusicOf(
        MusicChoice.off,
        Activity.running,
        kept: kept,
        pathOf: pathOf,
      ),
      isNull,
    );
    expect(
      recorderMusicOf(
        MusicChoice.music,
        Activity.cycling,
        kept: kept,
        pathOf: pathOf,
      ),
      isNull,
    );
    expect(
      recorderMusicOf(
        MusicChoice.music,
        Activity.running,
        kept: const KeptMusic(),
        pathOf: pathOf,
      ),
      isNull,
    );
  });
}
