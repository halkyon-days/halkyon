import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_editor/l10n/halkyone_editor_localizations.dart';
import 'package:halkyone_editor/src/editor/atomic_block.dart';
import 'package:halkyone_editor/src/editor/code_colours.dart';
import 'package:halkyone_editor/src/editor/code_screen.dart';
import 'package:halkyone_editor/src/editor/code_tokens.dart';
import 'package:halkyone_editor/src/editor/editor_blocks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The attribute holding a code block's text while it is in the editor, where
/// it is taken whole: kept, its text is in its `delta` (Halkyon's ADR 0062,
/// D2; `rich_content_document.dart` turns one into the other).
const codeTextKey = 'code';

/// Code on lines of its own, written on its own screen ([editCode]) and
/// inserted once saved; a tap on it in the editor opens it again.
final codeBlock = InsertableBlock(
  name: (context) => HalkyonEditorLocalizations.of(context).blockCode,
  icon: LucideIcons.codeXml,
  group: InsertGroup.blocks,
  keywords: const ['code block', 'program', 'source', 'snippet', 'script'],
  insert: (context, editorState, at) async {
    final code = await editCode(
      context,
      initial: (text: '', language: CodeDefaults.maybeOf(context)?.language),
    );
    if (code == null || code.text.trim().isEmpty) {
      return;
    }
    await insertBlock(editorState, codeNode(code), at: at);
  },
);

/// How code blocks are built.
final Map<String, BlockComponentBuilder> codeBlockBuilders = {
  codeBlockType: _CodeBlockBuilder(),
};

/// [code] as a block of the editor's document.
Node codeNode(Code code) => Node(
  type: codeBlockType,
  attributes: {codeTextKey: code.text, codeLanguageKey: ?code.language},
);

/// Enter after three backticks on a line of their own, as Markdown fences
/// code (the language behind them, if any), writes code in that line's place.
/// The screen opens over [context]; left without saving, the line stays.
CharacterShortcutEvent codeFence(BuildContext context) =>
    CharacterShortcutEvent(
      key: 'fence code',
      character: '\n',
      handler: (editorState) async {
        final selection = editorState.selection;
        final node = selection == null || !selection.isCollapsed
            ? null
            : editorState.getNodeAtPath(selection.end.path);
        final fence = node?.type == ParagraphBlockKeys.type
            ? _fence.firstMatch(node!.delta?.toPlainText() ?? '')
            : null;
        // A table's cells hold no code.
        if (fence == null ||
            node!.findParent((each) => each.type == TableBlockKeys.type) !=
                null) {
          return false;
        }
        unawaited(() async {
          final code = await editCode(
            context,
            initial: (
              text: '',
              // A fence naming none starts in the language of new blocks;
              // one saying `text` stays plain.
              language: fence.group(1)!.isEmpty
                  ? CodeDefaults.maybeOf(context)?.language
                  : codeLanguageOf(fence.group(1)),
            ),
          );
          if (code == null || code.text.trim().isEmpty || node.parent == null) {
            editorState.selection = selection;
            return;
          }
          await editorState.apply(
            editorState.transaction..deleteText(node, 0, node.delta!.length),
          );
          await insertBlock(
            editorState,
            codeNode(code),
            at: Selection.collapsed(Position(path: node.path)),
          );
        }());
        return true;
      },
    );

/// The text of a block in the editor: its line, or its code.
String? textOfNode(Node node) => node.type == codeBlockType
    ? node.attributes[codeTextKey] as String? ?? ''
    : node.delta?.toPlainText();

/// The text selected in an editor.
extension SelectedText on EditorState {
  /// The text of [selection], as the editor gives it, and the code in it,
  /// which the editor leaves out as it does every block taken whole.
  String selectedText(Selection selection) {
    final nodes = getNodesInSelection(selection);
    return [
      for (final (index, node) in nodes.indexed)
        if (node.type == codeBlockType)
          textOfNode(node)!
        else if (node.delta case final delta?)
          delta
              .slice(
                index == 0 ? selection.startIndex : 0,
                index == nodes.length - 1 ? selection.endIndex : delta.length,
              )
              .toPlainText(),
    ].join('\n');
  }
}

final _fence = RegExp(r'^```\s*(\S*)\s*$');

class _CodeBlockBuilder() extends AtomicBlockBuilder {
  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return _CodeBlock(key: node.key, node: node, configuration: configuration);
  }
}

class const _CodeBlock({
  required super.node,
  required super.configuration,
  super.key,
}) extends BlockComponentStatefulWidget {
  @override
  State<_CodeBlock> createState() => _CodeBlockState();
}

class _CodeBlockState()
    extends State<_CodeBlock>
    with SelectableMixin, BlockComponentConfigurable, AtomicBlock<_CodeBlock> {
  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  Code get _code => (
    text: node.attributes[codeTextKey] as String? ?? '',
    language: node.attributes[codeLanguageKey] as String?,
  );

  Future<void> _edit() async {
    final code = await editCode(context, initial: _code);
    if (code != null && mounted) {
      final transaction = editorState.transaction
        ..updateNode(node, {
          codeTextKey: code.text,
          codeLanguageKey: code.language,
        });
      await editorState.apply(transaction);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonEditorLocalizations.of(context);
    final code = _code;
    final shown = code.text.trim().isEmpty
        ? BlockNotice(icon: LucideIcons.codeXml, text: l10n.codeEmpty)
        : _CodeBox(code: code);
    return buildAtomic(
      removeLabel: l10n.blockRemove,
      child: !editing
          ? shown
          : Semantics(
              button: true,
              hint: l10n.codeEdit,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _edit,
                child: shown,
              ),
            ),
    );
  }
}

/// [code] as it is read: its language and Copy above its lines, which are as
/// long as they are and scroll sideways within the box.
class const _CodeBox({required final Code code}) extends StatefulWidget {
  @override
  State<_CodeBox> createState() => _CodeBoxState();
}

class _CodeBoxState() extends State<_CodeBox> {
  final _sideways = ScrollController();

  /// Read once for the code shown, not at every build.
  late var _pieces = codeTokens(widget.code.text, widget.code.language);

  @override
  void didUpdateWidget(_CodeBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.code != widget.code) {
      _pieces = codeTokens(widget.code.text, widget.code.language);
    }
  }

  @override
  void dispose() {
    _sideways.dispose();
    super.dispose();
  }

  void _copy() {
    final l10n = HalkyonEditorLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    unawaited(Clipboard.setData(ClipboardData(text: widget.code.text)));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.codeCopied)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonEditorLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final language = switch (widget.code.language) {
      null => null,
      final language => codeLanguageName(language),
    };
    final copy = IconButton(
      icon: const Icon(LucideIcons.copy, size: 16),
      color: colors.onSurfaceVariant,
      tooltip: l10n.codeCopy,
      visualDensity: VisualDensity.compact,
      onPressed: _copy,
    );
    final lines = RawScrollbar(
      controller: _sideways,
      thumbVisibility: true,
      thickness: 4,
      radius: const Radius.circular(2),
      thumbColor: colors.onSurfaceVariant.withValues(alpha: 0.4),
      crossAxisMargin: 4,
      mainAxisMargin: 12,
      child: SingleChildScrollView(
        controller: _sideways,
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(12, language == null ? 12 : 0, 12, 12),
        child: Text.rich(
          codeSpan(theme, widget.code.text, _pieces),
          softWrap: false,
          // Code reads from left to right in every language.
          textDirection: TextDirection.ltr,
          style: codeTextStyle(theme),
          strutStyle: codeStrut(theme),
        ),
      ),
    );
    return Semantics(
      container: true,
      label: language == null ? l10n.codeTitle : l10n.codeLabelIn(language),
      child: Ink(
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: language == null
              // Copy beside the lines: no row above them for it alone.
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: lines),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 4, top: 2),
                      child: copy,
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 12,
                        end: 4,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: ExcludeSemantics(
                              child: Text(
                                language,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                          copy,
                        ],
                      ),
                    ),
                    lines,
                  ],
                ),
        ),
      ),
    );
  }
}
