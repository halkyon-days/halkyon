import 'dart:async';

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
/// with its ISBN and its link on lines of their own below, and a video's
/// Play. A source with nothing to cite shows the citation it was imported
/// as, or says it is empty.
class const SourceView({
  /// The source.
  required final Source source,

  /// The style; null for the device's.
  final CitationStyle? style,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final runs = formatCitation(source, style ?? citationStyleOf(context));
    final raw = source.raw.trim();
    final isbn = source.isbn.trim();
    final url = source.url.trim();
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (runs.isNotEmpty)
          SelectableText.rich(
            TextSpan(
              children: [
                for (final run in runs)
                  TextSpan(
                    text: run.text,
                    style: run.italic
                        ? const TextStyle(fontStyle: FontStyle.italic)
                        : null,
                  ),
              ],
            ),
            style: theme.textTheme.bodyMedium,
          )
        else if (raw.isNotEmpty)
          SelectableText(raw, style: theme.textTheme.bodyMedium)
        else if (isbn.isEmpty && url.isEmpty)
          Text(
            l10n.sourceEmpty,
            style: muted?.copyWith(fontStyle: FontStyle.italic),
          ),
        if (isbn.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: SelectableText(l10n.sourceIsbnLine(isbn), style: muted),
          ),
        if (url.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Wrap(
              spacing: 4,
              children: [
                Text(l10n.sourceAvailableAt, style: muted),
                _Link(url: url, style: muted),
              ],
            ),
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

/// [url], opened in the browser when it is a web address; anything else
/// shows as written.
class const _Link({required final String url, required final TextStyle? style})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url);
    if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) {
      return SelectableText(url, style: style);
    }
    final primary = Theme.of(context).colorScheme.primary;
    return InkWell(
      onTap: () => launchUrl(uri, mode: LaunchMode.externalApplication),
      child: Text(
        url,
        style: style?.copyWith(
          color: primary,
          decoration: TextDecoration.underline,
          decorationColor: primary,
        ),
      ),
    );
  }
}
