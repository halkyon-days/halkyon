import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/video/youtube_videos.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A YouTube video, inserted from its link. It shows as a card with its
/// caption until someone plays it: nothing is asked of YouTube before that
/// (`YoutubeVideos`). Read-only, a tap plays it in place where the app can,
/// else opens it outside; in the editor, a tap opens its link and caption.
final youtubeBlock = InsertableBlock(
  name: (context) => AppLocalizations.of(context).blockYoutube,
  icon: LucideIcons.squarePlay,
  group: InsertGroup.media,
  keywords: const ['youtube', 'video'],
  insert: (context, editorState, at) async {
    final chosen = await _askForVideo(context);
    if (chosen == null) {
      return;
    }
    await insertBlock(
      editorState,
      Node(type: youtubeBlockType, attributes: _attributesOf(chosen)),
      at: at,
    );
  },
);

/// How videos are built.
final Map<String, BlockComponentBuilder> youtubeBlockBuilders = {
  youtubeBlockType: _YoutubeBuilder(),
};

/// A video and its caption, as the dialog gives them.
typedef _Chosen = ({YoutubeVideo video, String caption});

Map<String, Object?> _attributesOf(_Chosen chosen) => {
  youtubeVideoKey: chosen.video.id,
  if (chosen.video.start > 0) youtubeStartKey: chosen.video.start,
  if (chosen.caption.trim().isNotEmpty)
    youtubeCaptionKey: chosen.caption.trim(),
};

Future<_Chosen?> _askForVideo(BuildContext context, [_Chosen? initial]) =>
    showDialog<_Chosen>(
      context: context,
      builder: (context) => _VideoDialog(initial: initial),
    );

/// [seconds] as a clock: `1:30`, `1:02:03`.
String _clock(int seconds) {
  final hours = seconds ~/ 3600;
  final minutes = seconds ~/ 60 % 60;
  final rest = '${seconds % 60}'.padLeft(2, '0');
  return hours > 0
      ? '$hours:${'$minutes'.padLeft(2, '0')}:$rest'
      : '$minutes:$rest';
}

class _YoutubeBuilder() extends AtomicBlockBuilder {
  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return _YoutubeBlock(
      key: node.key,
      node: node,
      configuration: configuration,
    );
  }
}

class const _YoutubeBlock({
  required super.node,
  required super.configuration,
  super.key,
}) extends BlockComponentStatefulWidget {
  @override
  State<_YoutubeBlock> createState() => _YoutubeBlockState();
}

class _YoutubeBlockState()
    extends State<_YoutubeBlock>
    with
        SelectableMixin,
        BlockComponentConfigurable,
        AtomicBlock<_YoutubeBlock> {
  /// Whether it plays in place, once tapped read-only.
  var _playing = false;

  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  YoutubeVideo? get _video {
    final id = node.attributes[youtubeVideoKey];
    final start = node.attributes[youtubeStartKey];
    return id is String && parseYoutubeLink(id) != null
        ? (id: id, start: start is int && start > 0 ? start : 0)
        : null;
  }

  String get _caption =>
      (node.attributes[youtubeCaptionKey] as String? ?? '').trim();

  Future<void> _edit(YoutubeVideo video) async {
    final chosen = await _askForVideo(context, (
      video: video,
      caption: _caption,
    ));
    if (chosen != null && mounted) {
      final transaction = editorState.transaction
        ..updateNode(node, {
          youtubeVideoKey: null,
          youtubeStartKey: null,
          youtubeCaptionKey: null,
          ..._attributesOf(chosen),
        });
      await editorState.apply(transaction);
    }
  }

  Future<void> _play(YoutubeVideo video) async {
    final videos = Dependencies.of(context).videos;
    if (videos.playInApp) {
      setState(() => _playing = true);
      return;
    }
    final messenger = ScaffoldMessenger.maybeOf(context);
    final message = AppLocalizations.of(context).youtubeNotOpened;
    if (!await videos.open(video)) {
      messenger?.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final video = _video;
    final Widget child;
    if (video == null) {
      child = BlockNotice(
        icon: LucideIcons.videoOff,
        text: l10n.youtubeBroken,
      );
    } else if (_playing && !editing) {
      child = Dependencies.of(context).videos.player(video);
    } else {
      final playInApp = Dependencies.of(context).videos.playInApp;
      child = _VideoCard(
        caption: _caption.isEmpty ? l10n.youtubeVideo : _caption,
        source: video.start > 0
            ? l10n.youtubeFrom(_clock(video.start))
            : l10n.youtubeSource,
        tooltip: editing
            ? l10n.youtubeEdit
            : playInApp
            ? l10n.youtubePlay
            : l10n.youtubeOpen,
        onTap: () => unawaited(editing ? _edit(video) : _play(video)),
      );
    }
    return buildAtomic(removeLabel: l10n.youtubeRemove, child: child);
  }
}

/// A video not playing: a play button's look, its caption, and where it is
/// from.
class const _VideoCard({
  required final String caption,
  required final String source,
  required final String tooltip,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.error,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Icon(LucideIcons.play, color: colors.onError),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(caption, style: theme.textTheme.titleMedium),
                      Text(
                        source,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks for a video's link and caption; Save once the link names a video.
class const _VideoDialog({final _Chosen? initial}) extends StatefulWidget {
  @override
  State<_VideoDialog> createState() => _VideoDialogState();
}

class _VideoDialogState() extends State<_VideoDialog> {
  late final _link = TextEditingController(
    text: switch (widget.initial) {
      final initial? => youtubeWatchUrl(initial.video).toString(),
      null => '',
    },
  )..addListener(() => setState(() {}));
  late final _caption = TextEditingController(
    text: widget.initial?.caption ?? '',
  );

  @override
  void dispose() {
    _link.dispose();
    _caption.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final video = parseYoutubeLink(_link.text);
    final linkHelp = _link.text.trim().isEmpty
        ? null
        : video == null
        ? l10n.youtubeNotFound
        : video.start > 0
        ? l10n.youtubeFoundFrom(_clock(video.start))
        : l10n.youtubeFound;
    return AlertDialog(
      title: Text(l10n.blockYoutube),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              maxLength: TextLimits.address,
              buildCounter: nearLimitCounter,
              controller: _link,
              autofocus: true,
              keyboardType: TextInputType.url,
              decoration: requiredDecoration(
                context,
                InputDecoration(
                  labelText: l10n.youtubeLink,
                  hintText: 'https://youtu.be/…',
                  helperText: linkHelp ?? l10n.youtubeLinkHelper,
                  helperStyle: video == null && linkHelp != null
                      ? TextStyle(color: colors.error)
                      : null,
                ),
                missing: _link.text.trim().isEmpty,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              maxLength: TextLimits.title,
              buildCounter: nearLimitCounter,
              controller: _caption,
              decoration: InputDecoration(
                labelText: l10n.youtubeCaption,
                helperText: l10n.youtubeCaptionHelper,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: video == null
              ? null
              : () => Navigator.of(
                  context,
                ).pop((video: video, caption: _caption.text)),
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
