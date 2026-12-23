import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_editor/l10n/halkyone_editor_localizations.dart';
import 'package:halkyone_editor/src/editor/code_block.dart';
import 'package:halkyone_editor/src/editor/editor_blocks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The blocks every editor knows, an app's own or none beside them: the
/// editor's own, and those of them people can insert.
final basicBlocks = EditorBlocks(
  builders: {...standardBlockComponentBuilderMap, ...codeBlockBuilders},
  insertable: [
    for (final level in [1, 2, 3])
      _textBlock(
        name: (l10n) => l10n.blockHeading(level),
        icon: const [
          LucideIcons.heading1,
          LucideIcons.heading2,
          LucideIcons.heading3,
        ][level - 1],
        keywords: ['heading', 'h$level', 'title'],
        node: () => headingNode(level: level),
      ),
    _textBlock(
      name: (l10n) => l10n.blockBulletedList,
      icon: LucideIcons.list,
      keywords: const ['bulleted list', 'bullet', 'unordered'],
      node: bulletedListNode,
    ),
    _textBlock(
      name: (l10n) => l10n.blockNumberedList,
      icon: LucideIcons.listOrdered,
      keywords: const ['numbered list', 'ordered', 'number'],
      node: numberedListNode,
    ),
    _textBlock(
      name: (l10n) => l10n.blockChecklist,
      icon: LucideIcons.listTodo,
      keywords: const ['checklist', 'todo', 'checkbox', 'task'],
      node: () => todoListNode(checked: false),
    ),
    _textBlock(
      name: (l10n) => l10n.blockQuote,
      icon: LucideIcons.textQuote,
      keywords: const ['quote', 'citation'],
      node: quoteNode,
    ),
    InsertableBlock(
      name: (context) => HalkyonEditorLocalizations.of(context).blockDivider,
      icon: LucideIcons.separatorHorizontal,
      group: InsertGroup.blocks,
      keywords: const ['divider', 'horizontal rule', 'line', 'separator'],
      insert: (context, editorState, at) =>
          insertBlock(editorState, dividerNode(), at: at),
    ),
    InsertableBlock(
      name: (context) => HalkyonEditorLocalizations.of(context).blockTable,
      icon: LucideIcons.table,
      group: InsertGroup.blocks,
      keywords: const ['table', 'grid', 'rows', 'columns'],
      insideCallouts: false,
      // Two rows of two cells, the caret in the first.
      insert: (context, editorState, at) => insertBlock(
        editorState,
        TableNode.fromList([
          ['', ''],
          ['', ''],
        ]).node,
        at: at,
        caretIn: const [0, 0],
        lineAfter: true,
        insideCallouts: false,
      ),
    ),
    codeBlock,
  ],
  // Notion's keys, with Ctrl and Shift (Halkyon's ADR 0076, D3); 7, Notion's
  // toggle, is an app's (Halkyon's spoiler).
  kinds: [
    BlockKind(
      name: (context) => HalkyonEditorLocalizations.of(context).blockText,
      icon: LucideIcons.pilcrow,
      type: ParagraphBlockKeys.type,
      key: 0,
      nests: true,
    ),
    for (final level in [1, 2, 3])
      BlockKind(
        name: (context) =>
            HalkyonEditorLocalizations.of(context).blockHeading(level),
        icon: const [
          LucideIcons.heading1,
          LucideIcons.heading2,
          LucideIcons.heading3,
        ][level - 1],
        type: HeadingBlockKeys.type,
        attributes: {HeadingBlockKeys.level: level},
        key: level,
      ),
    BlockKind(
      name: (context) => HalkyonEditorLocalizations.of(context).blockChecklist,
      icon: LucideIcons.listTodo,
      type: TodoListBlockKeys.type,
      attributes: const {TodoListBlockKeys.checked: false},
      key: 4,
      nests: true,
    ),
    BlockKind(
      name: (context) =>
          HalkyonEditorLocalizations.of(context).blockBulletedList,
      icon: LucideIcons.list,
      type: BulletedListBlockKeys.type,
      key: 5,
      nests: true,
    ),
    BlockKind(
      name: (context) =>
          HalkyonEditorLocalizations.of(context).blockNumberedList,
      icon: LucideIcons.listOrdered,
      type: NumberedListBlockKeys.type,
      key: 6,
      nests: true,
    ),
    BlockKind(
      name: (context) => HalkyonEditorLocalizations.of(context).blockQuote,
      icon: LucideIcons.textQuote,
      type: QuoteBlockKeys.type,
    ),
    BlockKind(
      name: (context) => HalkyonEditorLocalizations.of(context).blockCode,
      icon: LucideIcons.codeXml,
      type: codeBlockType,
      key: 8,
    ),
  ],
);

/// The blocks of the editors and views below [context]: an app's
/// ([EditorBlocksScope]), else [basicBlocks].
EditorBlocks editorBlocksOf(BuildContext context) =>
    EditorBlocksScope.maybeOf(context) ?? basicBlocks;

/// A line of text of a kind, which the caret goes into.
InsertableBlock _textBlock({
  required String Function(HalkyonEditorLocalizations l10n) name,
  required IconData icon,
  required List<String> keywords,
  required Node Function() node,
}) => InsertableBlock(
  name: (context) => name(HalkyonEditorLocalizations.of(context)),
  icon: icon,
  group: InsertGroup.text,
  keywords: keywords,
  insert: (context, editorState, at) =>
      insertBlock(editorState, node(), at: at, caretIn: const []),
);
