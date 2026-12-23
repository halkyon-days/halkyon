import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/foundation.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_editor/l10n/halkyone_editor_localizations.dart';
import 'package:halkyone_editor/src/editor/atomic_block.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Where a block is listed in the Insert menu.
enum InsertGroup() {
  /// Lines of text of a kind: headings, lists, quotes.
  text,

  /// Blocks laying out or adding to the text: tables, callouts, formulas.
  blocks,

  /// Files and videos.
  media,
}

/// A block people can insert, as the Insert menu and the `/` menu offer it.
final class const InsertableBlock({
  /// Its name in the menus.
  required final String Function(BuildContext context) name,

  /// Its icon in the menus.
  required final IconData icon,

  /// Where the Insert menu lists it.
  required final InsertGroup group,

  /// Words besides its name that find it after a `/`.
  required final List<String> keywords,

  /// Inserts it into the editor's state at the caret (null when there is
  /// none), with the editor's context, for what the block asks first.
  required final Future<void> Function(
    BuildContext context,
    EditorState editorState,
    Selection? at,
  )
  insert,

  /// Whether it may go inside a callout; else it goes after the callout.
  final bool insideCallouts = true,

  /// Whether the format bar has a button of its own for it too, at its
  /// end: for what the editor's place is for (a screenshot beside a PDF).
  final bool inFormatBar = false,
});

/// A kind of block a block of text may be turned into (Halkyon's ADR 0076,
/// D2): a paragraph, a heading, a list, a quote, code.
final class const BlockKind({
  /// Its name in the menus.
  required final String Function(BuildContext context) name,

  /// Its icon in the menus.
  required final IconData icon,

  /// The block's type.
  required final String type,

  /// What a block of it holds beside its text: a heading's level.
  final Map<String, Object?> attributes = const {},

  /// The digit that, with Ctrl and Shift, turns blocks into it, as Notion's.
  final int? key,

  /// Whether blocks nest in it, as in a list's items; what was nested in a
  /// block turned into one that doesn't comes after it.
  final bool nests = false,
});

/// A button an app adds to the format bar, after code: a mark of its
/// own on the selection.
final class const FormatAction({
  /// Its icon.
  required final IconData icon,

  /// Its name, under the context of the bar.
  required final String Function(BuildContext context) tooltip,

  /// Whether the selection has what it does already.
  required final bool Function(EditorState editorState) active,

  /// Does it, with the editor's context, for what it asks first.
  required final Future<void> Function(
    BuildContext context,
    EditorState editorState,
  )
  run,

  /// Whether the editor takes the focus back once it is done: for what asks
  /// on a screen of its own.
  final bool refocus = false,

  /// An icon of the app's own drawn in place of [icon], under the context of
  /// the bar, in the bar's size and colour (an [IconTheme]): for one no font
  /// holds, or one that changes with the content (Halkyon's furigana).
  final Widget? Function(BuildContext context)? iconOf,
});

/// A way of drawing marked text, wrapping [base], the way so far; [editing]
/// says whether the text is being written or only shown.
typedef TextMark = TextSpanDecoratorForAttribute Function(
  TextSpanDecoratorForAttribute base, {
  required bool editing,
});

/// The blocks an editor knows: how each type is built, which of them
/// people can insert, in the menus' order, and what typing does in them
/// besides what the editor does anyway; with them what an app adds around
/// its blocks, marks within lines above all, which the package can't know.
final class const EditorBlocks({
  required final Map<String, BlockComponentBuilder> builders,
  required final List<InsertableBlock> insertable,

  /// Tried before the editor's own, so they may take a key from it.
  final List<CharacterShortcutEvent> shortcuts = const [],

  /// How marks of the app's own are drawn, over superscript and subscript,
  /// each wrapping the one before it.
  final List<TextMark> textMarks = const [],

  /// The format bar's buttons for those marks, in their order.
  final List<FormatAction> formatActions = const [],

  /// Called as an editor goes, for what its text left outside it.
  final List<VoidCallback> onEditorClosed = const [],

  /// What blocks of text may be turned into, in the menus' order.
  final List<BlockKind> kinds = const [],
}) {
  /// These blocks and [more]'s, [more]'s after these.
  EditorBlocks plus(EditorBlocks more) => EditorBlocks(
    builders: {...builders, ...more.builders},
    insertable: [...insertable, ...more.insertable],
    shortcuts: [...shortcuts, ...more.shortcuts],
    textMarks: [...textMarks, ...more.textMarks],
    formatActions: [...formatActions, ...more.formatActions],
    onEditorClosed: [...onEditorClosed, ...more.onEditorClosed],
    kinds: [...kinds, ...more.kinds],
  );

  /// These blocks, but offering only [offered] to insert; what is in a
  /// document already is drawn all the same.
  EditorBlocks offering(List<InsertableBlock> offered) => EditorBlocks(
    builders: builders,
    insertable: offered,
    shortcuts: shortcuts,
    textMarks: textMarks,
    formatActions: formatActions,
    onEditorClosed: onEditorClosed,
    kinds: kinds,
  );
}

/// Gives the editors and views below the blocks of an app.
class const EditorBlocksScope({
  required final EditorBlocks blocks,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// The blocks the scope above [context] gives, if there is one.
  static EditorBlocks? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EditorBlocksScope>()?.blocks;

  @override
  bool updateShouldNotify(EditorBlocksScope oldWidget) =>
      blocks != oldWidget.blocks;
}

/// The builders of [blocks] with a box for any type they don't know, as
/// content from a newer app may hold: it says so, and the block stays.
///
/// The editor's own text blocks say what they are in the app's language
/// ([l10n]) while empty: the editor's own placeholders follow a locale of
/// their own, set for the whole process, in few languages and not British
/// English.
Map<String, BlockComponentBuilder> buildersWithUnknown(
  EditorBlocks blocks,
  HalkyonEditorLocalizations l10n,
) => {
  for (final MapEntry(key: type, value: builder) in blocks.builders.entries)
    type: _withPlaceholder(builder, l10n),
  errorBlockComponentBuilderKey: _UnknownBlockBuilder(),
};

/// [builder] alike, but saying what its block is in [l10n]'s language while
/// empty, for the editor's own text blocks; others as they are.
BlockComponentBuilder _withPlaceholder(
  BlockComponentBuilder builder,
  HalkyonEditorLocalizations l10n,
) {
  BlockComponentConfiguration saying(String Function(Node node) text) =>
      builder.configuration.copyWith(placeholderText: text);
  return switch (builder) {
    final ParagraphBlockComponentBuilder paragraph =>
      ParagraphBlockComponentBuilder(
        // A space, not nothing, keeps an empty line its height.
        configuration: saying(
          (_) => switch (defaultTargetPlatform) {
            // Phones insert through the Insert button, not a `/` menu.
            TargetPlatform.android || TargetPlatform.iOS => ' ',
            _ => l10n.editorSlashHint,
          },
        ),
        showPlaceholder: paragraph.showPlaceholder,
      ),
    final TodoListBlockComponentBuilder todo => TodoListBlockComponentBuilder(
      configuration: saying((_) => l10n.blockChecklistItem),
      textStyleBuilder: todo.textStyleBuilder,
      iconBuilder: todo.iconBuilder,
      toggleChildrenTriggers: todo.toggleChildrenTriggers,
    ),
    final BulletedListBlockComponentBuilder bulleted =>
      BulletedListBlockComponentBuilder(
        configuration: saying((_) => l10n.blockListItem),
        iconBuilder: bulleted.iconBuilder,
      ),
    final NumberedListBlockComponentBuilder numbered =>
      NumberedListBlockComponentBuilder(
        configuration: saying((_) => l10n.blockListItem),
        iconBuilder: numbered.iconBuilder,
      ),
    final QuoteBlockComponentBuilder quote => QuoteBlockComponentBuilder(
      configuration: saying((_) => l10n.blockQuote),
      iconBuilder: quote.iconBuilder,
    ),
    final HeadingBlockComponentBuilder heading => HeadingBlockComponentBuilder(
      configuration: saying(
        (node) => l10n.blockHeading(
          node.attributes[HeadingBlockKeys.level] as int? ?? 1,
        ),
      ),
      textStyleBuilder: heading.textStyleBuilder,
    ),
    _ => builder,
  };
}

/// The character shortcuts of [blocks], then the editor's own, its `/`
/// menu replaced by [slash].
List<CharacterShortcutEvent> characterShortcutsOf(
  EditorBlocks blocks,
  CharacterShortcutEvent slash,
) => [
  ...blocks.shortcuts,
  for (final event in standardCharacterShortcutEvents)
    if (event.key != slash.key) event,
  slash,
];

/// Inserts [block] at [at] (the caret; the end of the document without
/// one): in place of the empty line the caret is on, else after the block
/// the caret is in. A block may not go inside a callout unless
/// [insideCallouts], and never inside a table: then it goes after them.
///
/// The caret then goes to [caretIn], a path inside the block (`[]` for the
/// block itself, a heading say), or else to an empty line after the block.
/// That line is added unless one follows already; with a [caretIn] only if
/// [lineAfter], for a block that is typed into but can't be left by typing,
/// such as a table.
Future<void> insertBlock(
  EditorState editorState,
  Node block, {
  Selection? at,
  Path? caretIn,
  bool lineAfter = false,
  bool insideCallouts = true,
}) async {
  final root = editorState.document.root;
  var current = at == null ? null : editorState.getNodeAtPath(at.end.path);
  // Up to a block directly in the page, or in a callout if allowed.
  while (current != null &&
      current.parent != null &&
      current.parent != root &&
      !(insideCallouts && current.parent!.type == calloutBlockType)) {
    current = current.parent;
  }
  final transaction = editorState.transaction;
  final Path path;
  final Node? after;
  if (current == null) {
    path = [root.children.length];
    after = null;
  } else if (isEmptyLine(current)) {
    path = current.path;
    after = current.next;
    transaction
      ..insertNode(path, block)
      ..deleteNode(current);
  } else {
    path = current.path.next;
    after = current.next;
  }
  if (current == null || !isEmptyLine(current)) {
    transaction.insertNode(path, block);
  }
  if ((caretIn == null || lineAfter) &&
      (after == null || !isEmptyLine(after))) {
    transaction.insertNode(path.next, paragraphNode());
  }
  transaction.afterSelection = Selection.collapsed(
    Position(path: caretIn == null ? path.next : [...path, ...caretIn]),
  );
  await editorState.apply(transaction);
}

/// Whether [node] is an empty paragraph, nothing in it.
bool isEmptyLine(Node node) =>
    node.type == ParagraphBlockKeys.type &&
    (node.delta?.isEmpty ?? false) &&
    node.children.isEmpty;

class _UnknownBlockBuilder() extends BlockComponentBuilder {
  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return _UnknownBlock(
      key: node.key,
      node: node,
      configuration: configuration,
    );
  }

  @override
  BlockComponentValidate get validate =>
      (_) => true;
}

/// A block this app can't show, from a newer one: it says so, and stays as
/// it is unless the person removes it.
class const _UnknownBlock({
  required super.node,
  required super.configuration,
  super.key,
}) extends BlockComponentStatefulWidget {
  @override
  State<_UnknownBlock> createState() => _UnknownBlockState();
}

class _UnknownBlockState()
    extends State<_UnknownBlock>
    with
        SelectableMixin,
        BlockComponentConfigurable,
        AtomicBlock<_UnknownBlock> {
  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonEditorLocalizations.of(context);
    return buildAtomic(
      removeLabel: l10n.blockRemove,
      child: BlockNotice(
        icon: LucideIcons.circleFadingArrowUp,
        text: l10n.blockUnknown,
      ),
    );
  }
}
