import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/content_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_theme.dart';
import 'package:halkyone_halkyon_flutter/src/core/video/media_players.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/bloc/watch_cubit.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What the settings' panel over the picture shows: its first page, or
/// the list of one kind of track.
enum WatchSettingsPage() {
  main,
  subtitles,
  translation,
  audio,
}

/// The player (decided 2026-10-13, as players are, YouTube's first): the
/// picture with rounded corners and, over it, play or pause in the middle
/// with 10 seconds back and on beside it, and along its foot where the
/// video is (0:05 ───── 23:47) and the settings' cog. The controls fade out
/// while the video plays and the pointer rests, and come back as it moves,
/// on a tap (with a finger: with a mouse a click plays or pauses), on a jump
/// and while paused; going to another line leaves them away. The cog opens a panel over the picture ([settings],
/// which the screen's Esc closes): Pause after each line, the subtitles
/// read, the translation, the sound, and the keyboard shortcuts. [frame] is
/// around the picture alone, for its colours to glow.
///
/// A song shows [picture] (its cover) in place of a video, at [aspectRatio].
class const WatchPlayer({
  required final GlobalKey frame,
  required final ValueNotifier<WatchSettingsPage?> settings,
  final Widget? picture,
  final double? aspectRatio,
  super.key,
}) extends StatefulWidget {
  /// How long the controls stay without the pointer moving (decided
  /// 2026-10-13: 3 s was long when pausing and playing often).
  static const showFor = Duration(seconds: 2);

  @override
  State<WatchPlayer> createState() => _WatchPlayerState();
}

class _WatchPlayerState() extends State<WatchPlayer> {
  var _shown = true;
  Timer? _hide;
  MediaPlayback? _following;
  var _was = const MediaState();

  /// Shows the controls, and hides them again unless the pointer moves.
  void _poke() {
    _hide?.cancel();
    if (!_shown) {
      setState(() => _shown = true);
    }
    _hide = Timer(WatchPlayer.showFor, () {
      if (mounted && (_following?.state.value.playing ?? false)) {
        setState(() => _shown = false);
      }
    });
  }

  /// Shows the controls while paused and on a jump, but for going to
  /// another line, which leaves them away (the developer's, 18 Dec 2026).
  void _follow() {
    final now = _following?.state.value;
    if (now == null) {
      return;
    }
    final jumped =
        (now.position - _was.position).abs() > const Duration(seconds: 2);
    if (now.playing != _was.playing || jumped) {
      if (now.playing &&
          context.read<WatchCubit>().wentToLineAt(now.position)) {
        _hide?.cancel();
        if (_shown) {
          setState(() => _shown = false);
        }
      } else if (now.playing) {
        _poke();
      } else {
        _hide?.cancel();
        if (!_shown) {
          setState(() => _shown = true);
        }
      }
    }
    _was = now;
  }

  void _followNow(MediaPlayback? playback) {
    if (identical(playback, _following)) {
      return;
    }
    _following?.state.removeListener(_follow);
    _following = playback;
    if (playback != null) {
      _was = playback.state.value;
      playback.state.addListener(_follow);
    }
  }

  @override
  void dispose() {
    _hide?.cancel();
    _following?.state.removeListener(_follow);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<WatchCubit>().state;
    final playback = context.select<WatchCubit, MediaPlayback?>(
      (cubit) => cubit.playback,
    );
    _followNow(playback);
    final message = _messageOf(l10n, state);
    if (message != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      );
    }
    if (playback == null) {
      return state.status == WatchStatus.failed
          ? const SizedBox()
          : const Center(child: AppLoadingIndicator());
    }
    // The controls are light on the picture in either theme, as players'.
    return Theme(
      data: halkyonTheme(Brightness.dark),
      child: ValueListenableBuilder<MediaState>(
        valueListenable: playback.state,
        builder: (context, media, _) => Center(
          child: AspectRatio(
            aspectRatio: widget.aspectRatio ?? media.aspectRatio,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ValueListenableBuilder(
                valueListenable: widget.settings,
                builder: (context, page, _) {
                  final shown = _shown || page != null || !media.playing;
                  return MouseRegion(
                    cursor: shown ? MouseCursor.defer : SystemMouseCursors.none,
                    onHover: (_) => _poke(),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        GestureDetector(
                          onTapUp: (details) {
                            if (details.kind == PointerDeviceKind.touch) {
                              _hide?.cancel();
                              setState(() => _shown = !shown);
                            } else {
                              unawaited(
                                context.read<WatchCubit>().playOrPause(),
                              );
                            }
                          },
                          child: RepaintBoundary(
                            key: widget.frame,
                            child: widget.picture ?? playback.view(),
                          ),
                        ),
                        IgnorePointer(
                          ignoring: !shown,
                          child: AnimatedOpacity(
                            opacity: shown ? 1 : 0,
                            duration: const Duration(milliseconds: 200),
                            child: _Controls(
                              media: media,
                              onSettings: () => widget.settings.value =
                                  page == null ? WatchSettingsPage.main : null,
                            ),
                          ),
                        ),
                        if (page != null) ...[
                          // A tap beside the panel closes it.
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => widget.settings.value = null,
                          ),
                          Positioned(
                            right: 8,
                            bottom: 56,
                            top: 8,
                            child: Align(
                              alignment: Alignment.bottomRight,
                              // A tap anywhere else closes it too, beside
                              // the picture (the developer's, 17 Dec 2026);
                              // the cog's own taps are its group's.
                              child: TapRegion(
                                groupId: _settingsGroup,
                                onTapOutside: (_) =>
                                    widget.settings.value = null,
                                child: _Settings(
                                  page: page,
                                  go: (to) => widget.settings.value = to,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The settings' panel and the cog opening it, one region for taps beside
/// them.
const _settingsGroup = #watchSettings;

/// The controls over the picture: 10 seconds back, play or pause, 10
/// seconds on; along the foot, on a shade so they read on any picture,
/// where the video is and the cog.
class const _Controls({
  required final MediaState media,
  required final VoidCallback onSettings,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    WatchCubit cubit() => context.read<WatchCubit>();
    final total = media.duration.inMilliseconds;
    final times = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: Colors.white,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    Widget round(
      String tooltip,
      Widget icon,
      VoidCallback onPressed, {
      double size = 48,
    }) => IconButton.filled(
      tooltip: tooltip,
      iconSize: size / 2,
      style: IconButton.styleFrom(
        backgroundColor: Colors.black.withValues(alpha: 0.45),
        foregroundColor: Colors.white,
        fixedSize: Size.square(size),
      ),
      icon: icon,
      onPressed: onPressed,
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        const Align(
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            height: 80,
            width: double.infinity,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xA6000000), Color(0x00000000)],
                ),
              ),
            ),
          ),
        ),
        Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                round(l10n.watchBack10, const _TenSeconds(back: true), () {
                  // A tick, as the navigation bar's, where the device has
                  // one.
                  unawaited(HapticFeedback.selectionClick());
                  unawaited(cubit().seekBy(const Duration(seconds: -10)));
                }),
                const SizedBox(width: 24),
                round(
                  media.playing ? l10n.watchPause : l10n.watchPlay,
                  Icon(media.playing ? LucideIcons.pause : LucideIcons.play),
                  () => cubit().playOrPause(),
                  size: 64,
                ),
                const SizedBox(width: 24),
                round(l10n.watchForward10, const _TenSeconds(back: false), () {
                  unawaited(HapticFeedback.selectionClick());
                  unawaited(cubit().seekBy(const Duration(seconds: 10)));
                }),
              ],
            ),
          ),
        ),
        Positioned(
          left: 12,
          right: 4,
          bottom: 4,
          child: Row(
            children: [
              Text(watchTime(media.position), style: times),
              Expanded(
                child: Slider(
                  value: total <= 0
                      ? 0
                      : media.position.inMilliseconds.clamp(0, total) / total,
                  onChanged: total <= 0
                      ? null
                      : (value) => cubit().seekTo(
                          Duration(milliseconds: (value * total).round()),
                        ),
                ),
              ),
              Text(watchTime(media.duration), style: times),
              TapRegion(
                groupId: _settingsGroup,
                child: IconButton(
                  tooltip: l10n.watchSettings,
                  color: Colors.white,
                  icon: const Icon(LucideIcons.settings),
                  onPressed: onSettings,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 10 seconds back or on: a turning arrow with the 10 in it, as players
/// show it (Lucide has no such icon).
class const _TenSeconds({required final bool back}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      Icon(back ? LucideIcons.rotateCcw : LucideIcons.rotateCw),
      const Text(
        '10',
        style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700),
      ),
    ],
  );
}

/// The settings' panel: its first page, or a list of tracks to choose
/// from, each with the way back.
class const _Settings({
  required final WatchSettingsPage page,
  required final ValueChanged<WatchSettingsPage?> go,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<WatchCubit>().state;
    WatchCubit cubit() => context.read<WatchCubit>();
    final subtitles = trackNames(l10n, state.tracks);
    final audio = audioNames(l10n, state.audioTracks);
    Widget back(String title) => ListTile(
      leading: const Icon(LucideIcons.chevronLeft),
      title: Text(title),
      onTap: () => go(WatchSettingsPage.main),
    );
    Widget choice(
      String name, {
      required bool chosen,
      required VoidCallback onTap,
    }) => ListTile(
      leading: Icon(
        LucideIcons.check,
        color: chosen ? null : Colors.transparent,
      ),
      title: Text(name),
      onTap: () {
        onTap();
        go(WatchSettingsPage.main);
      },
    );
    Widget opens(String title, String? value, WatchSettingsPage to) => ListTile(
      title: Text(title),
      subtitle: Text(value ?? l10n.watchNone),
      trailing: const Icon(LucideIcons.chevronRight),
      onTap: () => go(to),
    );
    final children = switch (page) {
      WatchSettingsPage.main => [
        SwitchListTile(
          title: Text(l10n.watchPauseAtLineEnd),
          value: state.pauseAtLineEnd,
          onChanged: (on) => cubit().pauseAtLineEnd(on: on),
        ),
        if (state.tracks.isNotEmpty) ...[
          opens(
            l10n.watchSubtitles,
            subtitles[state.studyTrack],
            WatchSettingsPage.subtitles,
          ),
          opens(
            l10n.watchTranslation,
            subtitles[state.translationTrack],
            WatchSettingsPage.translation,
          ),
        ],
        if (state.audioTracks.length > 1)
          opens(
            l10n.watchAudio,
            audio[state.audioTrack],
            WatchSettingsPage.audio,
          ),
        ListTile(
          title: Text(l10n.watchShortcuts),
          trailing: const Icon(LucideIcons.keyboard),
          onTap: () {
            go(null);
            unawaited(showWatchShortcuts(context));
          },
        ),
      ],
      WatchSettingsPage.subtitles => [
        back(l10n.watchSubtitles),
        const Divider(height: 1),
        for (final MapEntry(key: track, value: name) in subtitles.entries)
          choice(
            name,
            chosen: track == state.studyTrack,
            onTap: () => cubit().chooseStudyTrack(track),
          ),
        choice(
          l10n.watchNone,
          chosen: state.studyTrack == null,
          onTap: () => cubit().chooseStudyTrack(null),
        ),
      ],
      WatchSettingsPage.translation => [
        back(l10n.watchTranslation),
        const Divider(height: 1),
        for (final MapEntry(key: track, value: name) in subtitles.entries)
          choice(
            name,
            chosen: track == state.translationTrack,
            onTap: () => cubit().chooseTranslationTrack(track),
          ),
        choice(
          l10n.watchNone,
          chosen: state.translationTrack == null,
          onTap: () => cubit().chooseTranslationTrack(null),
        ),
      ],
      WatchSettingsPage.audio => [
        back(l10n.watchAudio),
        const Divider(height: 1),
        for (final MapEntry(key: track, value: name) in audio.entries)
          choice(
            name,
            chosen: track == state.audioTrack,
            onTap: () => cubit().chooseAudioTrack(track),
          ),
      ],
    };
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: Material(
        color: const Color(0xEB1F2024),
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(mainAxisSize: MainAxisSize.min, children: children),
        ),
      ),
    );
  }
}

/// Subtitle tracks named plainly: their language in the app's words, and
/// whether forced or for the hard of hearing, rather than Jellyfin's
/// "closedcaptions - Japanese - SUBRIP - External"; tracks that would read
/// the same keep their own titles beside.
Map<JellyfinSubtitleTrack, String> trackNames(
  AppLocalizations l10n,
  List<JellyfinSubtitleTrack> tracks,
) => _distinct({
  for (final track in tracks)
    track: (
      [
        _languageName(l10n, track.language) ?? track.title,
        if (track.isHearingImpaired) l10n.watchTrackCaptions,
        if (track.isForced) l10n.watchTrackForced,
      ].join(' · '),
      track.title,
    ),
});

/// Audio tracks named plainly, as [trackNames].
Map<JellyfinAudioTrack, String> audioNames(
  AppLocalizations l10n,
  List<JellyfinAudioTrack> tracks,
) => _distinct({
  for (final track in tracks)
    track: (_languageName(l10n, track.language) ?? track.title, track.title),
});

Map<T, String> _distinct<T>(Map<T, (String, String)> named) {
  final counts = <String, int>{};
  for (final (name, _) in named.values) {
    counts[name] = (counts[name] ?? 0) + 1;
  }
  return {
    for (final MapEntry(key: track, value: (name, title)) in named.entries)
      track: (counts[name] ?? 0) > 1 ? '$name ($title)' : name,
  };
}

String? _languageName(AppLocalizations l10n, String? code) {
  final tag = languageNamesOf(code).where((name) => name.length == 2);
  return tag.isEmpty ? null : contentLanguageName(l10n, tag.first);
}

/// A time of the video: 3:07, or 1:02:09 past an hour.
String watchTime(Duration time) {
  final seconds = (time.inSeconds % 60).toString().padLeft(2, '0');
  final minutes = time.inMinutes % 60;
  return time.inHours > 0
      ? '${time.inHours}:${minutes.toString().padLeft(2, '0')}:$seconds'
      : '$minutes:$seconds';
}

/// The Watch screen's keyboard shortcuts, listed as YouTube's are (? shows
/// them there too).
Future<void> showWatchShortcuts(BuildContext context) =>
    showAdaptiveSheet<void>(
      context,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        final rows = [
          ([l10n.watchKeySpace, 'K'], l10n.watchKeyPlayPause),
          (['J', 'L'], l10n.watchKeyTen),
          (['←', '→'], l10n.watchKeyFive),
          (
            ['${l10n.watchKeyShift} + ←', '${l10n.watchKeyShift} + →'],
            l10n.watchKeyLines,
          ),
          (['P'], l10n.watchPauseAtLineEnd),
          (['0 … 9'], l10n.watchKeyJump),
          ([l10n.watchKeyHome, l10n.watchKeyEnd], l10n.watchKeyStartEnd),
          (['Esc'], l10n.watchKeyClose),
          (['?'], l10n.watchKeyShortcuts),
        ];
        return SheetScaffold(
          title: l10n.watchShortcuts,
          body: Column(
            children: [
              for (final (keys, what) in rows)
                ListTile(
                  title: Text(what),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      for (final key in keys) Chip(label: Text(key)),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );

/// What the player's place says instead of the video, if anything.
String? _messageOf(AppLocalizations l10n, WatchState state) {
  if (state.playerMissing) {
    return !kIsWeb && Platform.isLinux
        ? l10n.jellyfinNoPlayerLinux
        : l10n.jellyfinNoPlayer;
  }
  if (state.failedInBrowser case (:final container, :final codec)) {
    // Jellyfin names a file's container by every name it goes by
    // (`mkv,webm`): the first is the one people know.
    return switch ((
      container?.split(',').first.toUpperCase(),
      codec?.toUpperCase(),
    )) {
      (final container?, final codec?) => l10n.watchFailedInBrowserAs(
        l10n.videoFormatWith(container, codec),
      ),
      (final format?, null) ||
      (null, final format?) => l10n.watchFailedInBrowserAs(format),
      (null, null) => l10n.watchFailedInBrowser,
    };
  }
  return state.playerFailed ? l10n.watchFailed : null;
}
