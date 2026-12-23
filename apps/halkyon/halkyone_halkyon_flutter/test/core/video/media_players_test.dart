import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/video/media_players.dart';

void main() {
  const german = MediaAudioTrack(id: '1', language: 'ger');
  const english = MediaAudioTrack(id: '2', language: 'eng');
  const japanese = MediaAudioTrack(id: '3', language: 'ja');
  const unnamed = MediaAudioTrack(id: '4');

  test("a track is found in the player's list where the file has it, if the "
      'player names it in the same language', () {
    expect(
      audioTrackAt(
        [german, english, japanese],
        position: 2,
        languages: {'jpn', 'ja'},
      ),
      japanese,
    );
    expect(
      audioTrackAt([german, unnamed], position: 1, languages: {'jpn', 'ja'}),
      unnamed,
    );
  });

  test('a player listing the tracks otherwise finds it by its language; '
      'one without it, not at all', () {
    expect(
      audioTrackAt(
        [japanese, german, english],
        position: 2,
        languages: {'jpn', 'ja'},
      ),
      japanese,
    );
    expect(
      audioTrackAt([german, english], position: 5, languages: {'jpn', 'ja'}),
      isNull,
    );
    expect(
      audioTrackAt(const [], position: 0, languages: {'jpn', 'ja'}),
      isNull,
    );
  });
}
