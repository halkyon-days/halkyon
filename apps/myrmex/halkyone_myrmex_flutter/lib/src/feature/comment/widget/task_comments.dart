import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note_fields.dart';
import 'package:halkyone_myrmex_flutter/src/core/widget/menu_entry.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/model/attachment.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/widget/attachments.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/model/comment.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/widget/emoji_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The key of the field writing a comment.
const commentFieldKey = ValueKey('comment-field');

/// The key of the button sending a comment.
const commentSendKey = ValueKey('comment-send');

/// The heading over a task's comments, folding them.
const previewHeadingKey = ValueKey('comments-heading');

/// The task's name on its comments' sheet, leading back to it.
const commentsBackKey = ValueKey('comments-back');

/// The bar at the foot of a task's sheet (ADR 0033, D36, as Todoist's),
/// which stays while the task scrolls and opens its comments to write one.
class const AddCommentBar({required final String taskId, super.key})
    extends StatelessWidget {
  static const barKey = ValueKey('add-comment-bar');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: Material(
          color: theme.colorScheme.surfaceContainerHighest,
          clipBehavior: Clip.antiAlias,
          shape: const StadiumBorder(),
          child: InkWell(
            key: barKey,
            onTap: () => unawaited(showComments(context, taskId, write: true)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Text(
                l10n.commentAdd,
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A box of a task's comments: a comment's, or Show all's.
Widget _box(
  BuildContext context, {
  required Widget child,
  VoidCallback? onTap,
}) => Material(
  color: Theme.of(context).colorScheme.surfaceContainerHigh,
  clipBehavior: Clip.antiAlias,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  child: InkWell(onTap: onTap, child: child),
);

/// What a task's sheet shows of its comments (as Todoist's): how many, with
/// a chevron folding them, the latest in its box on one line, and Show all;
/// nothing without any, the bar at the foot being there.
class const CommentsPreview({required final String taskId, super.key})
    extends StatefulWidget {
  @override
  State<CommentsPreview> createState() => _CommentsPreviewState();
}

class _CommentsPreviewState() extends State<CommentsPreview> {
  var _open = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final comments = context.watch<MyrmexCubit>().state.commentsOn(
      widget.taskId,
    );
    if (comments.isEmpty) {
      return const SizedBox.shrink();
    }
    void show() => unawaited(showComments(context, widget.taskId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        InkWell(
          key: previewHeadingKey,
          borderRadius: BorderRadius.circular(16),
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${l10n.commentsTitle}  ${comments.length}',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                Icon(
                  _open ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
        if (_open) ...[
          _box(
            context,
            onTap: show,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                spacing: 12,
                children: [
                  _Avatar(
                    radius: 12,
                    writer: _writerOf(context, comments.last),
                  ),
                  Expanded(
                    child: Text(
                      comments.last.content!.text.plainText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          _box(
            context,
            onTap: show,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                l10n.commentShowAll,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The person's own profile, asked once a session; null without one, as
/// offline.
final _mine = Expando<Future<PublicProfile?>>();

/// Who wrote a comment, as it shows them (ADR 0052, D8).
sealed class const _Writer();

/// The person.
final class const _You() extends _Writer;

/// A member of the comment's project, as the device keeps them.
final class const _Member(final SpaceFace face) extends _Writer;

/// Someone who signed it but isn't among the members kept: gone since.
final class const _FormerMember() extends _Writer;

/// Nobody known: its writer's signature doesn't hold.
final class const _Unknown() extends _Writer;

_Writer _writerOf(BuildContext context, StoredComment comment) {
  final myrmex = PersonScope.of<MyrmexPerson>(context);
  final writer = comment.writtenBy;
  if (writer == null) {
    return const _Unknown();
  }
  if (writer == myrmex.person.authUserId) {
    return const _You();
  }
  final state = context.read<MyrmexCubit>().state;
  final space = switch (state.taskOf(comment.content!.taskId)?.content) {
    TaskContent(:final projectId) => state.projectOf(projectId)?.sharedIn,
    null => null,
  };
  return switch (space == null
      ? null
      : myrmex.spaceFaces.byAccount(space, writer)) {
    final face? => _Member(face),
    null => const _FormerMember(),
  };
}

Future<PublicProfile?> _profileOf(BuildContext context) {
  final profiles = AppScope.of(context).profiles;
  return _mine[PersonScope.of<MyrmexPerson>(context)] ??= () async {
    try {
      return await profiles.mine();
    } on Object {
      return null;
    }
  }();
}

/// The writer's picture, or their name's first letter on a circle; a
/// figure for someone gone or unknown.
class const _Avatar({required final _Writer writer, final double radius = 14})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (writer) {
    _You() => _ownAvatar(context),
    _Member(:final face) => MemberFace(face: face, size: radius * 2),
    _FormerMember() || _Unknown() => CircleAvatar(
      radius: radius,
      child: Icon(
        writer is _Unknown ? LucideIcons.userX : LucideIcons.user,
        size: radius,
      ),
    ),
  };

  Widget _ownAvatar(BuildContext context) => FutureBuilder(
    future: _profileOf(context),
    builder: (context, snapshot) {
      final profile = snapshot.data;
      final name = _nameOf(profile);
      return CircleAvatar(
        radius: radius,
        foregroundImage: switch (profile?.avatarUrl) {
          final url? => NetworkImage(url),
          null => null,
        },
        child: name.isEmpty
            ? Icon(LucideIcons.user, size: radius)
            : Text(
                name.substring(0, 1).toUpperCase(),
                style: TextStyle(fontSize: radius),
              ),
      );
    },
  );
}

String _nameOf(PublicProfile? profile) => switch (profile) {
  null => '',
  PublicProfile(:final displayName) when displayName.isNotEmpty => displayName,
  PublicProfile(:final handle) => handle,
};

/// The comments on the task [taskId] on a sheet of their own (D36, as
/// Todoist's), over the task's: each in its box, the latest in view, the
/// field at the foot, ready to write with the keyboard open where [write]
/// says so, a bar to tap where not.
Future<void> showComments(
  BuildContext context,
  String taskId, {
  bool write = false,
}) => showAdaptiveSheet<void>(
  context,
  builder: (context) => _CommentsSheet(taskId: taskId, write: write),
);

class const _CommentsSheet({
  required final String taskId,
  required final bool write,
}) extends StatefulWidget {
  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState() extends State<_CommentsSheet> {
  var _draft = RichContent.empty();

  /// The files picked to go with the comment written (ADR 0043, D8).
  var _files = <PickedAttachment>[];
  var _sent = 0;
  final _last = GlobalKey();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
    _showLatest();
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _onFocus() => setState(() {});

  void _showLatest() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_last.currentContext case final context? when context.mounted) {
      Scrollable.ensureVisible(context);
    }
  });

  /// Whether there is something to send: text, or files alone.
  bool get _sendable => !_draft.isBlank || _files.isNotEmpty;

  Future<void> _send(MyrmexPerson myrmex) async {
    final text = _draft;
    final files = _files;
    if (!_sendable) {
      return;
    }
    setState(() {
      _draft = RichContent.empty();
      _files = [];
      _sent++;
    });
    final id = await myrmex.comments.add(
      CommentContent(
        taskId: widget.taskId,
        text: withLinks(text),
        writtenAt: clock.now(),
      ),
    );
    if (files.isNotEmpty && mounted) {
      await attachFiles(
        context,
        files,
        taskId: widget.taskId,
        commentId: id,
      );
    }
    _showLatest();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final myrmex = PersonScope.of<MyrmexPerson>(context);
    final state = context.watch<MyrmexCubit>().state;
    final comments = state.commentsOn(widget.taskId);
    final title = state.tasks
        .where((task) => task.id == widget.taskId)
        .firstOrNull
        ?.content
        .title;
    return SheetScaffold(
      title: l10n.commentsTitle,
      closeButton: sheetShowsAsDialog(context),
      heading: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.commentsTitle, style: theme.textTheme.titleLarge),
          if (title != null)
            InkWell(
              key: commentsBackKey,
              onTap: () => Navigator.of(context).pop(),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
                    ),
                  ),
                  Icon(LucideIcons.chevronRight, size: 14, color: muted),
                ],
              ),
            ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (comments.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              child: Text(
                l10n.commentNone,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall,
              ),
            ),
          for (final (index, comment) in comments.indexed)
            _Comment(
              key: index == comments.length - 1 ? _last : null,
              comment: comment,
            ),
        ],
      ),
      footer: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(24),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The files picked, to go with it, each taken off with its ×.
            if (_files.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8, right: 12),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final file in _files)
                      InputChip(
                        avatar: const Icon(LucideIcons.paperclip, size: 16),
                        label: Text(file.name),
                        deleteButtonTooltipMessage: l10n.attachmentRemove,
                        onDeleted: () => setState(
                          () => _files = [
                            for (final kept in _files)
                              if (!identical(kept, file)) kept,
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: KeyedSubtree(
                    key: ValueKey(_sent),
                    child: NoteComposer(
                      key: commentFieldKey,
                      initial: null,
                      hint: l10n.commentAdd,
                      focusNode: _focus,
                      autofocus: widget.write || _sent > 0,
                      linesWhileWriting: 2,
                      onChanged: (note) => setState(() => _draft = note),
                    ),
                  ),
                ),
                AttachButton(
                  key: commentAttachKey,
                  onPicked: (files) =>
                      setState(() => _files = [..._files, ...files]),
                ),
                if (_focus.hasFocus || _sendable)
                  IconButton.filled(
                    style: filledIconButtonStyle(context),
                    key: commentSendKey,
                    tooltip: l10n.commentSend,
                    icon: const Icon(LucideIcons.arrowUp),
                    onPressed: _sendable
                        ? () => unawaited(_send(myrmex))
                        : null,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A comment in a box of its own (D36, as Todoist's): who wrote it and when,
/// its menu, then its text and its reactions under the name.
class const _Comment({required final StoredComment comment, super.key})
    extends StatelessWidget {
  Future<void> _edit(BuildContext context, CommentContent content) async {
    final l10n = AppLocalizations.of(context);
    final myrmex = PersonScope.of<MyrmexPerson>(context);
    final edited = await editNote(
      context,
      content.text,
      title: l10n.commentEdit,
    );
    if (!edited.isBlank && edited != content.text) {
      await myrmex.comments.update(
        comment.id,
        content.edited(edited, clock.now()),
      );
    }
  }

  Future<void> _react(BuildContext context, CommentContent content) async {
    final myrmex = PersonScope.of<MyrmexPerson>(context);
    if (await pickEmoji(context) case final emoji?) {
      await myrmex.comments.update(comment.id, content.reactedWith(emoji));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final content = comment.content!;
    final local = content.writtenAt.toLocal();
    final when =
        '${dayText(context, Day.of(local), Day.of(clock.now()))}, '
        '${timeText(context, local.hour * 60 + local.minute)}';
    final myrmex = PersonScope.of<MyrmexPerson>(context);
    final attachments = context.select<MyrmexCubit, List<StoredAttachment>>(
      (cubit) => cubit.state.attachmentsOfComment(comment.id),
    );
    final writer = _writerOf(context, comment);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: _box(
        context,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _Avatar(writer: writer),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FutureBuilder(
                            future: writer is _You
                                ? _profileOf(context)
                                : Future<PublicProfile?>.value(),
                            builder: (context, snapshot) {
                              final name = switch (writer) {
                                _You() => _nameOf(snapshot.data),
                                _Member(:final face) => memberNameOf(face),
                                _FormerMember() => l10n.commentFormerMember,
                                _Unknown() => l10n.commentWriterUnknown,
                              };
                              return Text.rich(
                                TextSpan(
                                  children: [
                                    if (name.isNotEmpty)
                                      TextSpan(
                                        text: '$name  ',
                                        style: theme.textTheme.labelLarge,
                                      ),
                                    TextSpan(
                                      text: content.editedAt == null
                                          ? when
                                          : l10n.commentEdited(when),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(color: muted),
                                    ),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              );
                            },
                          ),
                        ),
                        PopupMenuButton<VoidCallback>(
                          tooltip: l10n.commentMenu,
                          icon: const Icon(LucideIcons.ellipsis),
                          onSelected: (action) => action(),
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: () => unawaited(_react(context, content)),
                              child: MenuEntry(
                                LucideIcons.smilePlus,
                                l10n.commentReact,
                              ),
                            ),
                            PopupMenuItem(
                              value: () => unawaited(
                                Clipboard.setData(
                                  ClipboardData(text: content.text.plainText),
                                ),
                              ),
                              child: MenuEntry(
                                LucideIcons.copy,
                                l10n.commentCopy,
                              ),
                            ),
                            // Their own alone: another's edit would break
                            // the writer's signature (D8).
                            if (writer is _You)
                              PopupMenuItem(
                                value: () => unawaited(_edit(context, content)),
                                child: MenuEntry(
                                  LucideIcons.pencil,
                                  l10n.commentEdit,
                                ),
                              ),
                            PopupMenuItem(
                              value: () async {
                                if (await confirmDestructiveAction(
                                  context,
                                  title: l10n.commentDeleteTitle,
                                  message: content.text.plainText,
                                  confirmLabel: l10n.commentDelete,
                                )) {
                                  await myrmex.comments.delete([comment.id]);
                                }
                              },
                              child: MenuEntry(
                                LucideIcons.trash2,
                                l10n.commentDelete,
                                destructive: true,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (!content.text.isBlank)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 12),
                        child: RichContentView(content: content.text),
                      ),
                    if (attachments.isNotEmpty)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          top: 8,
                          end: 12,
                        ),
                        child: AttachmentRow(attachments: attachments),
                      ),
                    if (content.reactions.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (final emoji in content.reactions)
                            Tooltip(
                              message: l10n.commentReactionRemove(emoji),
                              child: Material(
                                color: theme.colorScheme.primaryContainer,
                                clipBehavior: Clip.antiAlias,
                                shape: StadiumBorder(
                                  side: BorderSide(
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                                child: InkWell(
                                  onTap: () => myrmex.comments.update(
                                    comment.id,
                                    content.reactedWith(emoji),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    child: Text('$emoji 1'),
                                  ),
                                ),
                              ),
                            ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: l10n.commentReact,
                            icon: const Icon(LucideIcons.smilePlus, size: 18),
                            onPressed: () =>
                                unawaited(_react(context, content)),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
