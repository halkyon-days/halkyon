import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/assistant_attachments.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_topic.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

// What the field asking an assistant and a conversation's follow-up share
// below their text, as Claude's apps have it (decided 2026-11-02, ADR 0021,
// D67): + attaching files, and the microphone dictating while nothing could
// be sent, which gives way to the button that sends (D69). Boxed as
// Claude's are, each on a tile of its own (the developer's review of 3 Nov
// 2026), the microphone listening and Send too (4 Nov 2026).

/// Whether questions are written on a desktop's keyboard: Enter sends and
/// Shift+Enter breaks the line, as Claude's and ChatGPT's apps have it (the
/// developer's, 1 Dec 2026); a phone's keyboard keeps its send key.
bool get writesOnDesktop => switch (defaultTargetPlatform) {
  TargetPlatform.linux ||
  TargetPlatform.macOS ||
  TargetPlatform.windows => true,
  _ => false,
};

/// What a question's field does with Enter: a new line on a desktop,
/// where [SendKeys] sends, the send key on a phone.
TextInputAction get questionInputAction =>
    writesOnDesktop ? TextInputAction.newline : TextInputAction.send;

/// Lowers a phone's keyboard as a question goes, whether sent by its key or
/// by the button (the developer's, 1 Dec 2026); a desktop keeps the field
/// for the next.
void lowerKeyboardAfterSending() {
  if (!writesOnDesktop) {
    FocusManager.instance.primaryFocus?.unfocus();
  }
}

/// A question's field written on a desktop's keyboard: Enter and Ctrl+Enter
/// (Cmd+Enter) send through [onSend], Shift+Enter breaks the line, and
/// Enter finishing what an input method composes in [controller] (kana
/// becoming kanji) is the input method's.
class const SendKeys({
  required final TextEditingController controller,
  required final VoidCallback onSend,
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => !writesOnDesktop
      ? child
      : Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onKeyEvent: (node, event) {
            final key = event.logicalKey;
            if (event is KeyUpEvent ||
                (key != LogicalKeyboardKey.enter &&
                    key != LogicalKeyboardKey.numpadEnter) ||
                HardwareKeyboard.instance.isShiftPressed ||
                controller.value.composing.isValid) {
              return KeyEventResult.ignored;
            }
            if (event is KeyDownEvent) {
              onSend();
            }
            return KeyEventResult.handled;
          },
          child: child,
        );
}

/// The look of a question's buttons, as Claude's apps box theirs: a tile a
/// shade above the field's ([background] where it stands out, as Send),
/// its corners rounded.
ButtonStyle boxedButtonStyle(
  BuildContext context, {
  Color? background,
  Color? foreground,
}) {
  final colors = Theme.of(context).colorScheme;
  return IconButton.styleFrom(
    backgroundColor: background ?? colors.surfaceContainerHighest,
    foregroundColor: foreground,
    disabledBackgroundColor: colors.surfaceContainerHighest,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    ),
    fixedSize: const Size.square(40),
    minimumSize: const Size.square(40),
    padding: EdgeInsets.zero,
  );
}

/// What + offers besides the files: a row leading to another choice, as
/// Claude's sheet has Permission (the developer's review of 3 Nov 2026).
typedef AddRow = ({
  IconData icon,
  String title,
  String? value,
  VoidCallback onTap,
});

/// The + below a question's field: a sheet as Claude's "Add to session"
/// (the developer's review of 3 Nov 2026), three tiles above, Camera and
/// Photos where the assistant [assistant] reads [images] (Camera where the
/// device takes photos), and Files, none without [files] (a web search's);
/// then [rows], each leading to a choice of its own. What is taken or picked is read on the device
/// ([AssistantAttachments]), each read handing its part to [onAttached],
/// each refused saying why.
class const AttachButton({
  required final bool images,
  required final String assistant,
  required final ValueChanged<AssistantPart> onAttached,
  final List<AddRow> rows = const [],

  /// Whether files may be attached at all; a web search takes none.
  final bool files = true,
  super.key,
}) extends StatelessWidget {
  /// Reads the [picked] files, as images only where the assistant reads
  /// them.
  Future<void> _read(BuildContext context, List<PickedFile> picked) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final reader = AssistantAttachments(Dependencies.of(context).pdfEngine);
    for (final file in picked) {
      final read = await reader.read(file, images: images);
      if (read.part case final part?) {
        onAttached(part);
      } else if (read.refused case final refused?) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(switch (refused) {
              AttachmentRefusal.notRead => l10n.assistantAttachNotRead(
                file.name,
              ),
              AttachmentRefusal.tooLarge => l10n.assistantAttachTooLarge(
                file.name,
              ),
              AttachmentRefusal.noImages => l10n.assistantAttachNoImages(
                file.name,
                assistant,
              ),
            }),
          ),
        );
      }
    }
  }

  Future<void> _open(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final dependencies = Dependencies.of(context);
    final photos = dependencies.photos;
    final chosen = await showAdaptiveSheet<_Source>(
      context,
      builder: (sheet) => _AddSheet(
        sources: [
          if (files && images && photos.hasCamera) _Source.camera,
          if (files && images) _Source.photos,
          if (files) _Source.files,
        ],
        rows: rows,
      ),
    );
    if (chosen == null || !context.mounted) {
      return;
    }
    final picked = switch (chosen) {
      _Source.camera => [?await photos.take()],
      _Source.photos => await photos.pick(),
      _Source.files => await dependencies.files.pickMany(
        label: l10n.assistantAttachFiles,
        extensions: AssistantAttachments.extensionsFor(images: images),
      ),
    };
    if (context.mounted) {
      await _read(context, picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return IconButton(
      tooltip: !files
          ? l10n.assistantContext
          : images
          ? l10n.assistantAttach
          : l10n.assistantAttachFile,
      style: boxedButtonStyle(context),
      icon: const Icon(LucideIcons.plus, size: 20),
      onPressed: () => unawaited(_open(context)),
    );
  }
}

/// Where what + adds comes from.
enum _Source() {
  camera,
  photos,
  files,
}

/// +'s sheet: the [sources] as tiles side by side, then the [rows] in one
/// rounded group. A tile closes it with its source; a row closes it and
/// leads on.
class const _AddSheet({
  required final List<_Source> sources,
  required final List<AddRow> rows,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SheetScaffold(
      title: l10n.assistantAddTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          if (sources.isNotEmpty)
            SheetTiles(
              children: [
                for (final source in sources)
                  SheetTile(
                    icon: switch (source) {
                      _Source.camera => LucideIcons.camera,
                      _Source.photos => LucideIcons.image,
                      _Source.files => LucideIcons.fileUp,
                    },
                    label: switch (source) {
                      _Source.camera => l10n.assistantAddCamera,
                      _Source.photos => l10n.assistantAddPhotos,
                      _Source.files => l10n.assistantAddFiles,
                    },
                    onTap: () => Navigator.of(context).pop(source),
                  ),
              ],
            ),
          if (rows.isNotEmpty) ...[
            if (sources.isNotEmpty) const SizedBox(height: 12),
            RoundedGroup(
              children: [
                for (final row in rows)
                  RoundedRow(
                    icon: row.icon,
                    title: row.title,
                    value: row.value,
                    onTap: () {
                      Navigator.of(context).pop();
                      row.onTap();
                    },
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

/// Rows set apart as one rounded group, as Claude's sheets have them: a
/// tile a shade above the sheet, its first and last corners rounded, a
/// hairline of the sheet between rows.
class const RoundedGroup({required final List<Widget> children, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0) const SizedBox(height: 2),
            Material(
              color: theme.colorScheme.surfaceContainerHigh,
              child: child,
            ),
          ],
        ],
      ),
    );
  }
}

/// A row of a [RoundedGroup]: its icon in a circle, its [title], beneath it
/// its [value] where it has one, and at its end [trailing], a chevron where
/// none is given.
class const RoundedRow({
  required final IconData icon,
  required final String title,

  /// Shown in the icon's place, as a picture's thumbnail.
  final Widget? leading,
  final String? value,
  final Widget? trailing,
  final VoidCallback? onTap,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      onTap: onTap,
      leading:
          leading ??
          CircleAvatar(
            radius: 20,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            foregroundColor: theme.colorScheme.onSurface,
            child: Icon(icon, size: 20),
          ),
      title: Text(title),
      subtitle: value == null ? null : Text(value!),
      trailing:
          trailing ??
          Icon(
            LucideIcons.chevronRight,
            color: theme.colorScheme.onSurfaceVariant,
          ),
    );
  }
}

/// The files attached to a question, as chips above its text, each with
/// a button taking it off again ([onRemove]).
class const AttachedFiles({
  required final List<AssistantPart> files,
  required final ValueChanged<AssistantPart> onRemove,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final file in files)
            InputChip(
              visualDensity: VisualDensity.compact,
              avatar: file.image == null
                  ? const Icon(LucideIcons.fileText)
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Image.memory(
                        file.image!.bytes,
                        fit: BoxFit.cover,
                        errorBuilder: (context, _, _) =>
                            const Icon(LucideIcons.image),
                      ),
                    ),
              label: CutText(
                file.name ?? '',
                maxLines: 1,
              ),
              deleteIcon: const Icon(LucideIcons.x, size: 16),
              deleteButtonTooltipMessage: l10n.assistantAttachRemove,
              onDeleted: () => onRemove(file),
            ),
        ],
      ),
    );
  }
}

/// The button ending a question's row (D69): while nothing could be sent,
/// the microphone, where the device recognises speech (`SpeechInput`),
/// dictating into [controller] in the app's language where its cursor
/// stands and listening again after each pause (halkyone_app's
/// [Dictation]), until stopped; once something could be sent (a word
/// written, a part chosen, a file attached: [canSend]), or where nothing
/// listens, the button sending, [onSend]. Each boxed as + is.
class const SpeakOrSend({
  required final TextEditingController controller,
  required final bool Function() canSend,
  required final VoidCallback onSend,
  required final String sendTooltip,
  final IconData sendIcon = LucideIcons.arrowUp,

  super.key,
}) extends StatefulWidget {
  @override
  State<SpeakOrSend> createState() => _SpeakOrSendState();
}

class _SpeakOrSendState() extends State<SpeakOrSend> {
  late final _dictation = Dictation(
    Dependencies.of(context).speech,
    widget.controller,
  );

  Future<void> _listen() async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final words = HalkyonAppLocalizations.of(context);
    final problem = switch (await _dictation.start(
      language: Localizations.localeOf(context).toLanguageTag(),
      // Shown by the voice input app, where it shows a prompt (Meditate's ADR 0038, D18).
      prompt: l10n.assistantSpeak,
    )) {
      // Listening in line, or the voice input app has listened.
      SpeechStart.listening || SpeechStart.finished => null,
      // A phone without Google's services has no recogniser installed.
      SpeechStart.noRecognizer => words.speechNoRecognizer,
      SpeechStart.unavailable => l10n.assistantSpeechUnavailable,
    };
    if (problem != null) {
      messenger.showSnackBar(SnackBar(content: Text(problem)));
    }
  }

  @override
  void dispose() {
    _dictation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: Listenable.merge([widget.controller, _dictation]),
      builder: (context, _) {
        if (_dictation.listening) {
          return IconButton(
            tooltip: l10n.assistantStopListening,
            style: boxedButtonStyle(
              context,
              background: colors.primaryContainer,
              foreground: colors.onPrimaryContainer,
            ),
            icon: const Icon(LucideIcons.square, size: 18),
            onPressed: () => unawaited(_dictation.stop()),
          );
        }
        final canSend = widget.canSend();
        if (canSend || !_dictation.supported) {
          return IconButton(
            tooltip: widget.sendTooltip,
            style: boxedButtonStyle(
              context,
              background: colors.primary,
              foreground: colors.onPrimary,
            ),
            icon: Icon(widget.sendIcon, size: 20),
            onPressed: canSend ? widget.onSend : null,
          );
        }
        return IconButton(
          tooltip: l10n.assistantSpeak,
          style: boxedButtonStyle(context),
          icon: const Icon(LucideIcons.mic, size: 20),
          onPressed: () => unawaited(_listen()),
        );
      },
    );
  }
}
