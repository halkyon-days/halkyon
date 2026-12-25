import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/model/citation.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/video/youtube_videos.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// The style this device cites sources in, from its settings.
CitationStyle citationStyleOf(BuildContext context) =>
    context.select<DeviceSettingsBloc, CitationStyle>(
      (bloc) => bloc.state.citationStyle,
    );

/// [source] cited in [style] (by default the device's), selectable to copy,
/// its link ending it and opening in the browser, with its ISBN on a line of
/// its own below and a video's Play. A source with nothing to cite says it
/// is empty.
class const SourceView({
  /// The source.
  required final Source source,

  /// The style; null for the device's.
  final CitationStyle? style,
  super.key,
}) extends StatefulWidget {
  @override
  State<SourceView> createState() => _SourceViewState();
}

class _SourceViewState() extends State<SourceView> {
  /// The taps of the citation's links, made anew with every build.
  final _taps = <TapGestureRecognizer>[];

  void _forgetTaps() {
    for (final tap in _taps) {
      tap.dispose();
    }
    _taps.clear();
  }

  @override
  void dispose() {
    _forgetTaps();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final source = widget.source;
    final runs = formatCitation(
      source,
      widget.style ?? citationStyleOf(context),
    );
    final isbn = source.isbn.trim();
    final url = source.url.trim();
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final primary = theme.colorScheme.primary;
    _forgetTaps();
    TextSpan span(CitationRun run) {
      final link = switch (run.link) {
        final link? => Uri.tryParse(link),
        null => null,
      };
      if (link == null) {
        return TextSpan(
          text: run.text,
          style: run.italic
              ? const TextStyle(fontStyle: FontStyle.italic)
              : null,
        );
      }
      final tap = TapGestureRecognizer()
        ..onTap = () => unawaited(
          launchUrl(link, mode: LaunchMode.externalApplication),
        );
      _taps.add(tap);
      return TextSpan(
        text: run.text,
        style: TextStyle(
          color: primary,
          decoration: TextDecoration.underline,
          decorationColor: primary,
        ),
        mouseCursor: SystemMouseCursors.click,
        recognizer: tap,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (runs.isNotEmpty)
          SelectableText.rich(
            TextSpan(children: [for (final run in runs) span(run)]),
            style: theme.textTheme.bodyMedium,
          )
        else if (isbn.isEmpty)
          Text(
            l10n.sourceEmpty,
            style: muted?.copyWith(fontStyle: FontStyle.italic),
          ),
        if (isbn.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: SelectableText(l10n.sourceIsbnLine(isbn), style: muted),
          ),
        if (source.kind == SourceKind.video)
          if (parseYoutubeLink(url) case final video?)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(LucideIcons.circlePlay, size: 18),
                label: Text(l10n.sourcePlay),
                onPressed: () => unawaited(playSourceVideo(context, video)),
              ),
            ),
      ],
    );
  }
}

/// Plays [video] in the app, in a dialog, where it can be; else opens it
/// outside, saying so when nothing could.
Future<void> playSourceVideo(BuildContext context, YoutubeVideo video) async {
  final videos = Dependencies.of(context).videos;
  if (videos.playInApp) {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: AspectRatio(aspectRatio: 16 / 9, child: videos.player(video)),
        ),
      ),
    );
    return;
  }
  final messenger = ScaffoldMessenger.maybeOf(context);
  final message = AppLocalizations.of(context).youtubeNotOpened;
  if (!await videos.open(video)) {
    messenger?.showSnackBar(SnackBar(content: Text(message)));
  }
}
