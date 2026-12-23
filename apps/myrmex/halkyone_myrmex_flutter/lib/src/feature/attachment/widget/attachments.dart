import 'dart:async';
import 'dart:developer';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/row_spaces.dart';
import 'package:halkyone_myrmex_flutter/src/core/widget/menu_entry.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/model/attachment.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The key of the paperclip attaching files to a task's description.
const attachButtonKey = ValueKey('attach-files');

/// The key of the paperclip picking files for a comment.
const commentAttachKey = ValueKey('comment-attach-files');

/// The key of the attachment [id]'s tile.
ValueKey<String> attachmentKey(String id) => ValueKey('attachment-$id');

/// The key of the attachment [id]'s menu.
ValueKey<String> attachmentMenuKey(String id) =>
    ValueKey('attachment-menu-$id');

/// The media type of a file named [name], by its extension; a file of any
/// other kind is `application/octet-stream`, which the app opening it
/// judges for itself.
String attachmentMediaType(String name) {
  final dot = name.lastIndexOf('.');
  return _mediaTypes[dot < 0 ? '' : name.substring(dot + 1).toLowerCase()] ??
      'application/octet-stream';
}

const _mediaTypes = {
  'png': 'image/png',
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'gif': 'image/gif',
  'webp': 'image/webp',
  'bmp': 'image/bmp',
  'heic': 'image/heic',
  'svg': 'image/svg+xml',
  'pdf': 'application/pdf',
  'txt': 'text/plain',
  'md': 'text/markdown',
  'csv': 'text/csv',
  'html': 'text/html',
  'json': 'application/json',
  'zip': 'application/zip',
  'doc': 'application/msword',
  'docx':
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'xls': 'application/vnd.ms-excel',
  'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  'ppt': 'application/vnd.ms-powerpoint',
  'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  'odt': 'application/vnd.oasis.opendocument.text',
  'ods': 'application/vnd.oasis.opendocument.spreadsheet',
  'odp': 'application/vnd.oasis.opendocument.presentation',
  'mp3': 'audio/mpeg',
  'm4a': 'audio/mp4',
  'ogg': 'audio/ogg',
  'opus': 'audio/ogg',
  'wav': 'audio/wav',
  'flac': 'audio/flac',
  'mp4': 'video/mp4',
  'mov': 'video/quicktime',
  'webm': 'video/webm',
  'mkv': 'video/x-matroska',
};

/// [bytes] as a size people read: kilobytes up to a megabyte, then
/// megabytes with one decimal.
String attachmentSizeText(BuildContext context, int bytes) {
  final l10n = AppLocalizations.of(context);
  const mb = 1024 * 1024;
  if (bytes < mb) {
    return l10n.attachmentSizeKb((bytes / 1024).ceil());
  }
  return l10n.attachmentSizeMb(
    NumberFormat('0.0', l10n.localeName).format(bytes / mb),
  );
}

/// Lets the person pick files to attach, of any kind; those over 100 MB
/// are said and left out.
Future<List<PickedAttachment>> pickAttachments(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final List<PickedFile> picked;
  try {
    picked = await MyrmexDependencies.of(
      context,
    ).files.pickMany(label: l10n.attachmentAnyFile, extensions: const []);
  } on Object catch (error) {
    // The platform's dialog didn't open: said, never a silent button.
    log('Files not picked: $error', name: 'Attachments');
    messenger.showSnackBar(SnackBar(content: Text(l10n.attachmentPickFailed)));
    return const [];
  }
  return [
    for (final file in picked)
      if (file.bytes.length > AttachmentRepository.maxBytes)
        ...() {
          messenger.showSnackBar(
            SnackBar(content: Text(l10n.attachmentTooLarge(file.name))),
          );
          return const <PickedAttachment>[];
        }()
      else if (file.bytes.isNotEmpty)
        (
          name: file.name,
          mimeType: attachmentMediaType(file.name),
          bytes: file.bytes,
        ),
  ];
}

/// Attaches [files] to the task [taskId], or to its comment [commentId];
/// says what couldn't be.
Future<void> attachFiles(
  BuildContext context,
  List<PickedAttachment> files, {
  required String taskId,
  String? commentId,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final attachments = PersonScope.of<MyrmexPerson>(context).attachments;
  for (final file in files) {
    try {
      await attachments.add(file, taskId: taskId, commentId: commentId);
    } on KeysMissing {
      messenger.showSnackBar(SnackBar(content: Text(l10n.keysMissing)));
      return;
    } on ViewOnly {
      messenger.showSnackBar(SnackBar(content: Text(l10n.projectViewOnly)));
      return;
    } on Object {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.attachmentNotAdded(file.name))),
      );
    }
  }
}

/// The paperclip, picking files to attach and handing them to [onPicked].
class const AttachButton({
  required final void Function(List<PickedAttachment> files) onPicked,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context).attachmentAdd,
    icon: const Icon(LucideIcons.paperclip),
    onPressed: () async {
      final files = await pickAttachments(context);
      if (files.isNotEmpty) {
        onPicked(files);
      }
    },
  );
}

/// The files attached to a task's description or a comment, in a row
/// below its text (Halkyon's ADR 0043, D8, as Todoist's): an image as its
/// thumbnail, opening full-size; any other file as a chip with its name and
/// size, opening in the app the system picks. Each has a menu to save a
/// copy or remove it. [trailing] follows them (the paperclip).
class const AttachmentRow({
  required final List<StoredAttachment> attachments,
  final Widget? trailing,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      for (final attachment in attachments)
        _AttachmentTile(
          key: attachmentKey(attachment.id),
          attachment: attachment,
        ),
      ?trailing,
    ],
  );
}

class const _AttachmentTile({
  required final StoredAttachment attachment,
  super.key,
}) extends StatefulWidget {
  @override
  State<_AttachmentTile> createState() => _AttachmentTileState();
}

class _AttachmentTileState() extends State<_AttachmentTile> {
  /// The file, once fetched; null while it isn't (yet).
  Uint8List? _bytes;

  /// Whether it is being fetched.
  var _fetching = false;

  AttachmentContent get _content => widget.attachment.content!;

  @override
  void initState() {
    super.initState();
    // A picture is fetched as it shows (D5); a file when it is opened.
    if (_content.isImage) {
      unawaited(_fetch());
    }
  }

  @override
  void didUpdateWidget(_AttachmentTile old) {
    super.didUpdateWidget(old);
    if (old.attachment.id != widget.attachment.id) {
      _bytes = null;
      if (_content.isImage) {
        unawaited(_fetch());
      }
    }
  }

  /// Fetches the file, from this device or the server, [asked] for by the
  /// person (then even on mobile data while files are held back).
  Future<Uint8List?> _fetch({bool asked = false}) async {
    if (_bytes case final bytes?) {
      return bytes;
    }
    setState(() => _fetching = true);
    final bytes = await PersonScope.of<MyrmexPerson>(
      context,
    ).attachments.fileOf(widget.attachment, asked: asked);
    if (mounted) {
      setState(() {
        _fetching = false;
        _bytes = bytes;
      });
    }
    return bytes;
  }

  /// The file, fetched as the person asked; says so where it can't be had.
  Future<Uint8List?> _fetched() async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final bytes = await _fetch(asked: true);
    if (bytes == null) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.attachmentUnavailable)),
      );
    }
    return bytes;
  }

  Future<void> _open() async {
    final dependencies = MyrmexDependencies.of(context);
    final bytes = await _fetched();
    if (bytes == null || !mounted) {
      return;
    }
    if (_content.isImage) {
      await _showImage(context, bytes, _content.name);
      return;
    }
    // Where no app opens it (iOS, or none for its kind), a copy is saved
    // where the person chooses instead.
    if (!await dependencies.opener.open(
      bytes,
      name: _content.name,
      mimeType: _content.mimeType,
    )) {
      await dependencies.fileSaver.save(
        bytes: bytes,
        name: _content.name,
        mimeType: _content.mimeType,
      );
    }
  }

  Future<void> _save() async {
    final saver = MyrmexDependencies.of(context).fileSaver;
    if (await _fetched() case final bytes?) {
      await saver.save(
        bytes: bytes,
        name: _content.name,
        mimeType: _content.mimeType,
      );
    }
  }

  Future<void> _remove() async {
    final l10n = AppLocalizations.of(context);
    final attachments = PersonScope.of<MyrmexPerson>(context).attachments;
    if (await confirmDestructiveAction(
      context,
      title: l10n.attachmentRemoveTitle,
      message: _content.name,
      confirmLabel: l10n.attachmentRemove,
    )) {
      await attachments.delete([widget.attachment.id]);
    }
  }

  Widget _menu(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopupMenuButton<VoidCallback>(
      key: attachmentMenuKey(widget.attachment.id),
      tooltip: l10n.attachmentMenu,
      icon: const Icon(LucideIcons.ellipsisVertical, size: 18),
      onSelected: (action) => action(),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: () => unawaited(_save()),
          child: MenuEntry(LucideIcons.download, l10n.attachmentSave),
        ),
        PopupMenuItem(
          value: () => unawaited(_remove()),
          child: MenuEntry(
            LucideIcons.trash2,
            l10n.attachmentRemove,
            destructive: true,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final bytes = _bytes;
    if (_content.isImage && bytes != null) {
      return Tooltip(
        message: _content.name,
        child: Stack(
          children: [
            Material(
              clipBehavior: Clip.antiAlias,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () => unawaited(_open()),
                child: Image.memory(
                  bytes,
                  width: 88,
                  height: 88,
                  fit: BoxFit.cover,
                  cacheWidth: 264,
                  errorBuilder: (context, _, _) => const SizedBox.square(
                    dimension: 88,
                    child: Icon(LucideIcons.imageOff),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              top: 0,
              end: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface.withValues(alpha: 0.8),
                  shape: BoxShape.circle,
                ),
                child: _menu(context),
              ),
            ),
          ],
        ),
      );
    }
    // A file, or a picture not on this device yet: its chip, fetched when
    // tapped.
    final here = bytes != null;
    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: _fetching ? null : () => unawaited(_open()),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 0, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              if (_fetching)
                const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(_iconOf(_content.mimeType), size: 20),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 200),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _content.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge,
                    ),
                    Text(
                      attachmentSizeText(context, _content.byteSize),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (_content.isImage && !here && !_fetching)
                Tooltip(
                  message: l10n.attachmentDownload,
                  child: const Icon(LucideIcons.cloudDownload, size: 18),
                ),
              _menu(context),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _iconOf(String mimeType) => switch (mimeType) {
  'application/pdf' => LucideIcons.fileText,
  final type when type.startsWith('image/') => LucideIcons.image,
  final type when type.startsWith('audio/') => LucideIcons.fileAudio,
  final type when type.startsWith('video/') => LucideIcons.fileVideo,
  final type when type.startsWith('text/') => LucideIcons.fileText,
  final type when type.contains('spreadsheet') || type.contains('excel') =>
    LucideIcons.fileSpreadsheet,
  'application/zip' => LucideIcons.fileArchive,
  _ => LucideIcons.file,
};

/// [bytes], a picture named [name], full-size over everything, to zoom.
Future<void> _showImage(BuildContext context, Uint8List bytes, String name) =>
    showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                maxScale: 8,
                child: Center(
                  child: Image.memory(bytes, semanticLabel: name),
                ),
              ),
            ),
            SafeArea(
              child: Align(
                alignment: AlignmentDirectional.topStart,
                child: IconButton(
                  color: Colors.white,
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(LucideIcons.x),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ],
        ),
      ),
    );

/// The files attached to the task [taskId]'s description, in a row under
/// it (nothing while there are none, so the sheet keeps its height).
class const TaskAttachments({required final String taskId, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final attachments = context.select<MyrmexCubit, List<StoredAttachment>>(
      (cubit) => cubit.state.attachmentsOf(taskId),
    );
    if (attachments.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(48, 0, 12, 12),
      child: AttachmentRow(attachments: attachments),
    );
  }
}

/// The paperclip beside a task's description, attaching files to it.
class const TaskAttachButton({required final String taskId, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AttachButton(
    key: attachButtonKey,
    onPicked: (files) => unawaited(attachFiles(context, files, taskId: taskId)),
  );
}
