import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

/// A YouTube video: its id, and where it starts, in whole seconds.
typedef YoutubeVideo = ({String id, int start});

/// Plays YouTube videos: inside the app where a web view can, else in the
/// browser or YouTube's app. Nothing is asked of YouTube until a person
/// plays a video: content can't make devices call a server just by being
/// shown (ADR 0004, rule 5).
abstract interface class YoutubeVideos() {
  /// Whether [player] plays here; else videos are [open]ed.
  bool get playInApp;

  /// A player of [video], starting it.
  Widget player(YoutubeVideo video);

  /// Opens [video] outside the app; false if nothing could.
  Future<bool> open(YoutubeVideo video);
}

/// [YoutubeVideos] with YouTube's embedded player (`youtube_player_iframe`)
/// on Android, iOS and macOS, in its privacy-enhanced mode
/// (youtube-nocookie.com, which also gives the player the origin YouTube
/// asks of embeds); Linux and Windows have no web view for it, and open
/// videos in the browser.
class IframeYoutubeVideos() implements YoutubeVideos {
  @override
  bool get playInApp =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isMacOS);

  @override
  Widget player(YoutubeVideo video) => _Player(video: video);

  @override
  Future<bool> open(YoutubeVideo video) =>
      launchUrl(youtubeWatchUrl(video), mode: LaunchMode.externalApplication);
}

class const _Player({required final YoutubeVideo video})
    extends StatefulWidget {
  @override
  State<_Player> createState() => _PlayerState();
}

class _PlayerState() extends State<_Player> {
  late final _controller = YoutubePlayerController.fromVideoId(
    videoId: widget.video.id,
    autoPlay: true,
    startSeconds: widget.video.start.toDouble(),
    params: const YoutubePlayerParams(showFullscreenButton: true),
  );

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: YoutubePlayer(controller: _controller),
  );
}

/// The video a YouTube link (or a bare id) names, and where it starts:
/// `watch?v=`, `youtu.be/`, `/embed/`, `/shorts/` and `/live/` links of
/// YouTube's hosts, `t=` (`90`, `1m30s`, `1h2m3s`) or `start=` for the
/// start. Null when it names none.
YoutubeVideo? parseYoutubeLink(String text) {
  final trimmed = text.trim();
  if (_id.hasMatch(trimmed)) {
    return (id: trimmed, start: 0);
  }
  final uri = Uri.tryParse(
    trimmed.contains('://') ? trimmed : 'https://$trimmed',
  );
  if (uri == null) {
    return null;
  }
  final host = uri.host.replaceFirst(RegExp(r'^(www|m|music)\.'), '');
  final segments = uri.pathSegments;
  final String? id;
  if (host == 'youtu.be') {
    id = segments.firstOrNull;
  } else if (host == 'youtube.com' || host == 'youtube-nocookie.com') {
    id = switch (segments) {
      ['watch'] => uri.queryParameters['v'],
      ['embed' || 'shorts' || 'live' || 'v', final id, ...] => id,
      _ => null,
    };
  } else {
    id = null;
  }
  if (id == null || !_id.hasMatch(id)) {
    return null;
  }
  final start = uri.queryParameters['t'] ?? uri.queryParameters['start'];
  return (id: id, start: start == null ? 0 : _seconds(start));
}

/// The link watching [video] on YouTube, from its start.
Uri youtubeWatchUrl(YoutubeVideo video) =>
    Uri.https('www.youtube.com', '/watch', {
      'v': video.id,
      if (video.start > 0) 't': '${video.start}s',
    });

final _id = RegExp(r'^[A-Za-z0-9_-]{11}$');

/// Seconds of a start time: `90`, `90s`, `1m30s`, `1h2m3s`; 0 for anything
/// else.
int _seconds(String time) {
  if (int.tryParse(time) case final seconds?) {
    return seconds;
  }
  final match = RegExp(r'^(?:(\d+)h)?(?:(\d+)m)?(?:(\d+)s)?$').firstMatch(time);
  if (match == null) {
    return 0;
  }
  int part(int group) => int.tryParse(match[group] ?? '') ?? 0;
  return part(1) * 3600 + part(2) * 60 + part(3);
}
