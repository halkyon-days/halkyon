import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/video/youtube_videos.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

// Plays a real YouTube video through the app's player, on a device where
// videos play inside the app, online:
//
//   flutter test integration_test/youtube_player_test.dart -d <device>
//
// YouTube refuses embeds that don't say where they are embedded (its error
// 153), which shows only in a real web view; such a player may also never
// start, without an error. So this passes only once the video plays.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a YouTube video plays inside the app', (tester) async {
    final videos = IframeYoutubeVideos();
    expect(videos.playInApp, isTrue, reason: 'Run it where videos play.');
    // YouTube's own sample video for its embedded player.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: videos.player((id: 'M7lc1UVf-VE', start: 10))),
        ),
      ),
    );
    final controller = tester
        .widget<YoutubePlayer>(find.byType(YoutubePlayer))
        .controller;

    final waited = Stopwatch()..start();
    while (waited.elapsed < const Duration(minutes: 1)) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await tester.pump();
      final value = controller.value;
      expect(value.error, YoutubeError.none, reason: 'YouTube refused it.');
      if (value.playerState == PlayerState.playing) {
        return;
      }
    }
    fail(
      'The video did not start within a minute; the player was '
      '${controller.value.playerState.name}.',
    );
  });
}
