import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/video/youtube_videos.dart';

void main() {
  group('parseYoutubeLink', () {
    test('reads the video from the links YouTube gives out', () {
      for (final link in [
        'dQw4w9WgXcQ',
        'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
        'https://youtube.com/watch?feature=share&v=dQw4w9WgXcQ',
        'https://m.youtube.com/watch?v=dQw4w9WgXcQ',
        'https://music.youtube.com/watch?v=dQw4w9WgXcQ',
        'https://youtu.be/dQw4w9WgXcQ',
        'https://www.youtube.com/embed/dQw4w9WgXcQ',
        'https://www.youtube-nocookie.com/embed/dQw4w9WgXcQ',
        'https://www.youtube.com/shorts/dQw4w9WgXcQ',
        'https://www.youtube.com/live/dQw4w9WgXcQ',
        '  youtu.be/dQw4w9WgXcQ  ',
      ]) {
        expect(parseYoutubeLink(link), (
          id: 'dQw4w9WgXcQ',
          start: 0,
        ), reason: link);
      }
    });

    test('takes where the link starts the video', () {
      expect(parseYoutubeLink('https://youtu.be/dQw4w9WgXcQ?t=90'), (
        id: 'dQw4w9WgXcQ',
        start: 90,
      ));
      expect(
        parseYoutubeLink('https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=1m30s'),
        (id: 'dQw4w9WgXcQ', start: 90),
      );
      expect(
        parseYoutubeLink(
          'https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=1h2m3s',
        ),
        (id: 'dQw4w9WgXcQ', start: 3723),
      );
      expect(
        parseYoutubeLink('https://www.youtube.com/embed/dQw4w9WgXcQ?start=42'),
        (id: 'dQw4w9WgXcQ', start: 42),
      );
    });

    test('finds no video in other links or text', () {
      for (final text in [
        '',
        'cat',
        'https://example.com/watch?v=dQw4w9WgXcQ',
        'https://www.youtube.com/watch?v=short',
        'https://www.youtube.com/channel/UC123',
        'dQw4w9WgXc!',
      ]) {
        expect(parseYoutubeLink(text), isNull, reason: text);
      }
    });
  });

  test('the watch link starts where the video was set to', () {
    expect(
      youtubeWatchUrl((id: 'dQw4w9WgXcQ', start: 0)),
      Uri.parse('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
    );
    expect(
      youtubeWatchUrl((id: 'dQw4w9WgXcQ', start: 90)),
      Uri.parse('https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=90s'),
    );
  });
}
