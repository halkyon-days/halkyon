import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/video/subtitles.dart';

void main() {
  test('reads WebVTT as Jellyfin sends it, an ASS track converted', () {
    final cues = parseSubtitles(r'''
WEBVTT

00:00:01.000 --> 00:00:05.000
今日はいい天気ですね。

00:00:06.000 --> 00:00:10.000 align:start
{\an8}<i>昨日、駅で</i>
友達に会いました。

00:01:06.500 --> 00:01:08.000

''');
    expect(cues, [
      const SubtitleCue(
        start: Duration(seconds: 1),
        end: Duration(seconds: 5),
        text: '今日はいい天気ですね。',
      ),
      const SubtitleCue(
        start: Duration(seconds: 6),
        end: Duration(seconds: 10),
        text: '昨日、駅で\n友達に会いました。',
      ),
    ]);
  });

  test('reads SubRip, hours and commas', () {
    final cues = parseSubtitles(
      '1\r\n01:02:03,250 --> 01:02:04,000\r\nIt might rain &amp; snow.\r\n',
    );
    expect(
      cues.single.start,
      const Duration(hours: 1, minutes: 2, seconds: 3, milliseconds: 250),
    );
    expect(cues.single.text, 'It might rain & snow.');
  });

  test('finds the cue at a time, none between cues', () {
    final cues = parseSubtitles('''
WEBVTT

00:00:01.000 --> 00:00:05.000
one

00:00:06.000 --> 00:00:10.000
two
''');
    expect(cueAt(cues, const Duration(seconds: 3))?.text, 'one');
    expect(cueAt(cues, const Duration(milliseconds: 5500)), isNull);
    expect(cueAt(cues, const Duration(seconds: 6))?.text, 'two');
    expect(cueAt(cues, Duration.zero), isNull);
    expect(cueAt(cues, const Duration(seconds: 11)), isNull);
    expect(lastCueIndex(cues, Duration.zero), isNull);
    expect(lastCueIndex(cues, const Duration(milliseconds: 5500)), 0);
    expect(lastCueIndex(cues, const Duration(seconds: 11)), 1);
  });

  test("a line's translation is what runs at its middle", () {
    final japanese = parseSubtitles('''
WEBVTT

00:00:01.000 --> 00:00:05.000
今日はいい天気ですね。
''');
    final english = parseSubtitles('''
WEBVTT

00:00:00.500 --> 00:00:01.500
(Birds)

00:00:01.200 --> 00:00:05.200
Nice weather today, isn't it?
''');
    expect(
      textDuring(english, japanese.single),
      "Nice weather today, isn't it?",
    );
    expect(textDuring(const [], japanese.single), isNull);
  });
}
