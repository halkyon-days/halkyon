import 'dart:developer';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/bloc/sound_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/data/media_type.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/widget/stored_file_image.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/widget/studyset_files.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

// Images and sounds in rich text. A block names a file of the person's by its
// URL (`assetUrl`): an image is the editor's own `image` block, a sound an
// `audio` block of ours (both known to `RichContent`). Any other URL is never
// fetched: content from elsewhere could otherwise make every device that
// shows it call a server of its choice.

/// The block attribute holding a file's URL, in images and sounds alike.
const fileUrlKey = ImageBlockKeys.url;

/// A block showing the image in the person's file [assetId].
Node fileImageNode(String assetId) => imageNode(url: assetUrl(assetId));

/// A block playing the sound in the person's file [assetId].
Node audioNode(String assetId) =>
    Node(type: audioBlockType, attributes: {fileUrlKey: assetUrl(assetId)});

/// [content] in one line for lists: its first line of text, else what it
/// shows or plays; empty for blank content.
String previewOf(RichContent content, AppLocalizations l10n) {
  final text = content.plainText.trim();
  if (text.isNotEmpty) {
    return text.split('\n').first;
  }
  return content.hasImages
      ? l10n.fileImage
      : content.hasSounds
      ? l10n.fileSound
      : content.hasVideos
      ? l10n.youtubeVideo
      : '';
}

/// Images and sounds, shown as above.
final Map<String, BlockComponentBuilder> fileBlockBuilders = {
  ImageBlockKeys.type: _FileBlockBuilder(_FileKind.image),
  audioBlockType: _FileBlockBuilder(_FileKind.sound),
};

/// An image from the person's device, kept as a file of theirs.
final imageBlock = InsertableBlock(
  name: (context) => AppLocalizations.of(context).fileImage,
  icon: LucideIcons.image,
  group: InsertGroup.media,
  keywords: const ['image', 'picture', 'photo'],
  insert: (context, editorState, at) =>
      _insertFile(context, editorState, at, _FileKind.image),
);

/// A sound from the person's device, kept as a file of theirs.
final soundBlock = InsertableBlock(
  name: (context) => AppLocalizations.of(context).fileSound,
  icon: LucideIcons.volume2,
  group: InsertGroup.media,
  keywords: const ['sound', 'audio', 'pronunciation'],
  insert: (context, editorState, at) =>
      _insertFile(context, editorState, at, _FileKind.sound),
);

/// Lets the person pick a file of [kind] and inserts it at [at]; says why
/// when it can't be taken.
Future<void> _insertFile(
  BuildContext context,
  EditorState editorState,
  Selection? at,
  _FileKind kind,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final person = PersonDependencies.of(context);
  final assets = person.assets;
  // Fails closed (the reading of 22 Oct): where it isn't known which
  // studyset a file belongs to, an account with keys adds none, as it
  // might be private.
  final scope = StudysetFiles.scopeOf(context);
  if (scope == null &&
      (person.studysets.canMakePrivate || person.studysets.keysMissing)) {
    messenger?.showSnackBar(SnackBar(content: Text(l10n.fileAfterCreate)));
    return;
  }
  final studysetId = scope?.studysetId;
  final image = kind == _FileKind.image;
  final file = await Dependencies.of(context).files.pick(
    label: image ? l10n.fileImages : l10n.fileSounds,
    extensions: image ? imageExtensions : soundExtensions,
  );
  if (file == null) {
    return;
  }
  void tell(String message) =>
      messenger?.showSnackBar(SnackBar(content: Text(message)));
  final mediaType = mediaTypeOf(file.name);
  if (mediaType == null ||
      !mediaType.startsWith(image ? 'image/' : 'audio/') ||
      file.bytes.isEmpty) {
    tell(image ? l10n.fileNotAnImage : l10n.fileNotASound);
    return;
  }
  if (file.bytes.length > AssetRepository.maxBytes) {
    tell(l10n.fileTooLarge(AssetRepository.maxBytes ~/ (1024 * 1024)));
    return;
  }
  final String id;
  try {
    id = switch ((studysetId, scope?.forSuggestion ?? false)) {
      // a Viewer's, their own until the suggestion takes it along (A43)
      (final studyset?, true) => await assets.addForSuggestion(
        file.bytes,
        fileName: file.name,
        mimeType: mediaType,
        studysetId: studyset,
      ),
      _ => await assets.add(
        file.bytes,
        fileName: file.name,
        mimeType: mediaType,
        studysetId: studysetId,
      ),
    };
  } on Exception catch (error) {
    log('Keeping a picked file failed', name: 'Editor', error: error);
    tell(l10n.fileNotKept);
    return;
  }
  await insertBlock(
    editorState,
    image ? fileImageNode(id) : audioNode(id),
    at: at,
  );
}

enum _FileKind() {
  image,
  sound,
}

class _FileBlockBuilder(final _FileKind _kind) extends AtomicBlockBuilder {
  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return _FileBlock(
      key: node.key,
      node: node,
      kind: _kind,
      configuration: configuration,
    );
  }
}

/// A file in the document: selected, copied and deleted as a whole, like the
/// editor's own image block.
class const _FileBlock({
  required super.node,
  required final _FileKind kind,
  required super.configuration,
  super.key,
}) extends BlockComponentStatefulWidget {
  @override
  State<_FileBlock> createState() => _FileBlockState();
}

class _FileBlockState()
    extends State<_FileBlock>
    with SelectableMixin, BlockComponentConfigurable, AtomicBlock<_FileBlock> {
  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final assetId = assetIdOf(node.attributes[fileUrlKey]);
    final content = switch ((widget.kind, assetId)) {
      (_, null) => BlockNotice(
        icon: LucideIcons.imageOff,
        text: l10n.fileFromElsewhere,
      ),
      (_FileKind.image, final id?) => Column(
        children: [
          _FileImage(
            assetId: id,
            maxWidth: (node.attributes[ImageBlockKeys.width] as num?)
                ?.toDouble(),
          ),
          // A screenshot of a PDF leads back to its page.
          if ((node.attributes[imagePdfKey], node.attributes[imagePageKey])
              case (final String pdfId, final int page))
            TextButton.icon(
              icon: const Icon(LucideIcons.fileText, size: 16),
              label: Text(l10n.pdfPageShort(page)),
              onPressed: () => context.push(RoutePaths.pdf(pdfId, page: page)),
            ),
        ],
      ),
      (_FileKind.sound, final id?) => _Sound(assetId: id),
    };
    return buildAtomic(
      removeLabel: switch (widget.kind) {
        _FileKind.image => l10n.fileRemoveImage,
        _FileKind.sound => l10n.fileRemoveSound,
      },
      child: content,
    );
  }
}

/// An image of the person's, at most as wide as the text and a little taller
/// than a card's face needs.
class const _FileImage({
  required final String assetId,
  final double? maxWidth,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: maxWidth ?? double.infinity,
        maxHeight: 360,
      ),
      child: Image(
        image: StoredFileImage(PersonDependencies.of(context).assets, assetId),
        fit: BoxFit.contain,
        semanticLabel: AppLocalizations.of(context).fileImage,
        errorBuilder: (context, error, stackTrace) => BlockNotice(
          icon: LucideIcons.imageOff,
          text: error is FileNotHereException
              ? AppLocalizations.of(context).fileImageUnavailable
              : AppLocalizations.of(context).fileImageUnreadable,
        ),
      ),
    ),
  );
}

/// A sound of the person's: a button that plays and stops it.
class const _Sound({required final String assetId}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => SoundBloc(
      PersonDependencies.of(context).assets,
      Dependencies.of(context).sounds,
      assetId,
    ),
    child: const _SoundButton(),
  );
}

class const _SoundButton() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<SoundBloc>().state;
    switch (state) {
      case SoundState.missing:
        return BlockNotice(
          icon: LucideIcons.volumeOff,
          text: l10n.fileSoundUnavailable,
          action: TextButton(
            onPressed: () =>
                context.read<SoundBloc>().add(const SoundEventToggled()),
            child: Text(l10n.commonTryAgain),
          ),
        );
      // Trying again wouldn't change the file.
      case SoundState.unplayable:
        return BlockNotice(
          icon: LucideIcons.volumeOff,
          text: l10n.fileSoundUnplayable,
        );
      case SoundState.idle || SoundState.loading || SoundState.playing:
        break;
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: FilledButton.tonalIcon(
        onPressed: () =>
            context.read<SoundBloc>().add(const SoundEventToggled()),
        icon: switch (state) {
          SoundState.loading => const ButtonLoadingIndicator(),
          SoundState.playing => const Icon(LucideIcons.square),
          SoundState.idle ||
          SoundState.missing ||
          SoundState.unplayable => const Icon(
            LucideIcons.play,
          ),
        },
        label: Text(
          state == SoundState.playing ? l10n.fileStopSound : l10n.filePlaySound,
        ),
      ),
    );
  }
}

/// Where a suggestion replaces an image with another (Halkyon's ADR 0065,
/// D17): both as one picture, the one as it is now on the left of a line
/// dragged across, the proposed one on its right; read-only, for the
/// blocks a suggestion's marks are drawn with.
final BlockComponentBuilder imageChangeBlockBuilder = _ImageChangeBuilder();

class _ImageChangeBuilder() extends AtomicBlockBuilder {
  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return _ImageChangeBlock(
      key: node.key,
      node: node,
      configuration: configuration,
    );
  }
}

class const _ImageChangeBlock({
  required super.node,
  required super.configuration,
  super.key,
}) extends BlockComponentStatefulWidget {
  @override
  State<_ImageChangeBlock> createState() => _ImageChangeBlockState();
}

class _ImageChangeBlockState()
    extends State<_ImageChangeBlock>
    with
        SelectableMixin,
        BlockComponentConfigurable,
        AtomicBlock<_ImageChangeBlock> {
  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  @override
  Widget build(BuildContext context) {
    String? idOf(String side) => switch (node.attributes[side]) {
      {fileUrlKey: final Object? url} => assetIdOf(url),
      _ => null,
    };
    return buildAtomic(
      removeLabel: AppLocalizations.of(context).fileRemoveImage,
      child: ImageCompare(now: idOf('now'), proposed: idOf('proposed')),
    );
  }
}

/// The image [now] and the one [proposed] in its place as one picture:
/// [now] left of a line dragged across it, [proposed] right of it, each
/// named in its corner; a slider below moves the line too, for the
/// keyboard and screen readers. An image from elsewhere ([now] or
/// [proposed] null) shows as the file block says it.
class const ImageCompare({
  required final String? now,
  required final String? proposed,
  super.key,
}) extends StatefulWidget {
  /// The picture's height.
  static const height = 300.0;

  @override
  State<ImageCompare> createState() => _ImageCompareState();
}

class _ImageCompareState() extends State<ImageCompare> {
  /// Where the line stands, from the left edge (0) to the right (1).
  var _split = 0.5;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget image(String? id) => id == null
        ? BlockNotice(icon: LucideIcons.imageOff, text: l10n.fileFromElsewhere)
        : _FileImage(assetId: id);
    Widget corner(String text, AlignmentGeometry alignment) => Align(
      alignment: alignment,
      child: Container(
        margin: const EdgeInsets.all(8),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(text, style: theme.textTheme.labelMedium),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: ImageCompare.height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (details) => setState(
                  () => _split = (details.localPosition.dx / width).clamp(
                    0.0,
                    1.0,
                  ),
                ),
                onTapDown: (details) => setState(
                  () => _split = (details.localPosition.dx / width).clamp(
                    0.0,
                    1.0,
                  ),
                ),
                child: ExcludeSemantics(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      image(widget.proposed),
                      ClipRect(
                        clipper: _LeftOf(_split),
                        child: ColoredBox(
                          color: theme.colorScheme.surface,
                          child: image(widget.now),
                        ),
                      ),
                      Positioned(
                        left: width * _split - 1,
                        top: 0,
                        bottom: 0,
                        child: Container(
                          width: 2,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      corner(l10n.draftNow, AlignmentDirectional.topStart),
                      corner(l10n.draftProposed, AlignmentDirectional.topEnd),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Slider(
          value: _split,
          semanticFormatterCallback: (value) =>
              '${l10n.suggestionImageCompare}: ${(value * 100).round()} %',
          onChanged: (value) => setState(() => _split = value),
        ),
      ],
    );
  }
}

/// The part of a picture left of [split], a share of its width.
class _LeftOf(final double split) extends CustomClipper<Rect> {
  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * split, size.height);

  @override
  bool shouldReclip(_LeftOf oldClipper) => oldClipper.split != split;
}
