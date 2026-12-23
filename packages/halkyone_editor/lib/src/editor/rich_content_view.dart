import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/widgets.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_editor/l10n/halkyone_editor_localizations.dart';
import 'package:halkyone_editor/src/editor/basic_blocks.dart';
import 'package:halkyone_editor/src/editor/editor_blocks.dart';
import 'package:halkyone_editor/src/editor/editor_clipboard.dart';
import 'package:halkyone_editor/src/editor/editor_style.dart';
import 'package:halkyone_editor/src/editor/rich_content_document.dart';

/// Shows [content] read-only: the one renderer for rich text wherever it is
/// shown rather than edited, so every block looks the same everywhere.
///
/// Display only: its text can't be selected, and a tap on it goes to what
/// surrounds it (a field opening in the composer, say); what a block holds
/// to act on, such as a sound's button, still takes its taps. The editor's
/// own selection would show a caret in text nobody can change and, on
/// phones, open the keyboard for it.
///
/// Takes the height of its content, so it fits into scrolling lists.
class const RichContentView({
  /// The content to show.
  required final RichContent content,

  /// The text's style; the theme's `bodyLarge` without.
  final TextStyle? textStyle,

  /// How paragraphs and headings align where the editor gave them no
  /// alignment of their own; at the start without. Lists, quotes and the
  /// other blocks keep the start: centred, a list's markers drift apart.
  final TextAlign? textAlign,

  /// The blocks it knows; those above it ([editorBlocksOf]) without.
  final EditorBlocks? blocks,

  /// Whether its text can be chosen and copied, with a mouse and Ctrl+C,
  /// as an assistant's answer can (the developer's, 27 Nov 2026); nothing
  /// in it can be changed either way. Display only without, as above.
  final bool selectable = false,
  super.key,
}) extends StatefulWidget {
  @override
  State<RichContentView> createState() => _RichContentViewState();
}

class _RichContentViewState() extends State<RichContentView> {
  late EditorState _editorState = _readOnly(widget.content, widget.textAlign);

  @override
  void didUpdateWidget(RichContentView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.content != oldWidget.content ||
        widget.textAlign != oldWidget.textAlign) {
      // The old editor is still attached until this frame is built.
      final previous = _editorState;
      WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
      _editorState = _readOnly(widget.content, widget.textAlign);
    }
  }

  @override
  void dispose() {
    _editorState.dispose();
    super.dispose();
  }

  // The editor lays itself out in an overlay that needs a bounded height;
  // IntrinsicHeight gives it its content's height, as the editor's own example
  // does for editors in a list.
  @override
  Widget build(BuildContext context) {
    final blocks = widget.blocks ?? editorBlocksOf(context);
    return IntrinsicHeight(
      child: EditorInk(
        child: AppFlowyEditor(
          key: ObjectKey(_editorState),
          editorState: _editorState,
          editorStyle: editorStyleOf(
            context,
            editing: false,
            textStyle: widget.textStyle,
            blocks: blocks,
          ),
          blockComponentBuilders: buildersWithUnknown(
            blocks,
            HalkyonEditorLocalizations.of(context),
          ),
          editable: false,
          disableSelectionService: !widget.selectable,
          disableKeyboardService: !widget.selectable,
          // Selectable, only choosing and copying: no character typed
          // acts, and of the shortcuts only these.
          characterShortcutEvents: const [],
          commandShortcutEvents: widget.selectable ? _choosing : const [],
          shrinkWrap: true,
        ),
      ),
    );
  }
}

/// [content] to show, its top-level paragraphs and headings aligned as
/// [textAlign] says where they don't say themselves. The editor lays a text
/// block's text out only as wide as it is, so aligning the text alone moves
/// nothing: the block's own `align` places it. The document is never saved.
EditorState _readOnly(RichContent content, TextAlign? textAlign) {
  final document = content.toDocument();
  final align = switch (textAlign) {
    TextAlign.center => 'center',
    TextAlign.right => 'right',
    _ => null,
  };
  if (align != null) {
    for (final node in document.root.children) {
      if ((node.type == ParagraphBlockKeys.type ||
              node.type == HeadingBlockKeys.type) &&
          node.attributes[blockComponentAlign] == null) {
        node.updateAttributes({blockComponentAlign: align});
      }
    }
  }
  return EditorState(document: document)..editable = false;
}

/// What a selectable view answers on the keyboard: copying what is chosen,
/// through [EditorClipboard], and choosing all of it.
final _choosing = [
  selectAllCommand,
  CommandShortcutEvent(
    key: copyCommand.key,
    getDescription: () => copyCommand.description ?? '',
    command: 'ctrl+c',
    macOSCommand: 'cmd+c',
    handler: (editorState) => EditorClipboard.copy(editorState)
        ? KeyEventResult.handled
        : KeyEventResult.ignored,
  ),
];
