import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A callout: a box of a kind (a note, a tip, a warning…) whose blocks are
/// written in place below its header, as a quote's text is. Its kind, title
/// and whether it starts folded are chosen from the header's menu.
///
/// In the editor it always shows what it holds; shown read-only, a folded
/// one opens and closes with the header's button, for that view alone.
/// A callout can't go inside another.
final calloutBlock = InsertableBlock(
  name: (context) => AppLocalizations.of(context).blockCallout,
  icon: LucideIcons.messageSquareWarning,
  group: InsertGroup.blocks,
  keywords: const ['callout', 'note', 'info', 'tip', 'warning', 'admonition'],
  insideCallouts: false,
  insert: (context, editorState, at) => insertBlock(
    editorState,
    Node(
      type: calloutBlockType,
      attributes: {calloutKindKey: calloutKinds.first},
      children: [paragraphNode()],
    ),
    at: at,
    caretIn: const [0],
    lineAfter: true,
    insideCallouts: false,
  ),
);

/// How callouts are built.
final Map<String, BlockComponentBuilder> calloutBlockBuilders = {
  calloutBlockType: _CalloutBuilder(),
};

/// Enter on an empty last line of a callout leaves it, as on an empty item
/// of a list: the line moves out after the callout, the caret with it.
final leaveCalloutOnEnter = CharacterShortcutEvent(
  key: 'leave a callout',
  character: '\n',
  handler: (editorState) async {
    final selection = editorState.selection;
    final node = selection == null || !selection.isCollapsed
        ? null
        : editorState.getNodeAtPath(selection.end.path);
    final callout = node?.parent;
    if (node == null ||
        callout == null ||
        callout.type != calloutBlockType ||
        node.next != null ||
        callout.children.length < 2 ||
        !isEmptyLine(node)) {
      return false;
    }
    final after = callout.path.next;
    final transaction = editorState.transaction..deleteNode(node);
    if (!(callout.next != null && isEmptyLine(callout.next!))) {
      transaction.insertNode(after, paragraphNode());
    }
    transaction.afterSelection = Selection.collapsed(Position(path: after));
    await editorState.apply(transaction);
    return true;
  },
);

/// The name of the callout kind [kind] (as `calloutKindKey` holds it), in
/// [l10n]'s language; a note's for any other.
String calloutKindName(AppLocalizations l10n, Object? kind) =>
    _Kind.of(kind).label(l10n);

/// A callout's kind: its icon, name and colour.
enum _Kind(final IconData icon) {
  note(LucideIcons.pin),
  info(LucideIcons.info),
  tip(LucideIcons.lightbulb),
  success(LucideIcons.circleCheck),
  question(LucideIcons.circleQuestionMark),
  warning(LucideIcons.triangleAlert),
  danger(LucideIcons.octagonAlert),
  quote(LucideIcons.quote);

  /// The kind [name] names; a note for any other.
  static _Kind of(Object? name) =>
      _Kind.values.where((kind) => kind.name == name).firstOrNull ?? note;

  String label(AppLocalizations l10n) => switch (this) {
    note => l10n.calloutNote,
    info => l10n.calloutInfo,
    tip => l10n.calloutTip,
    success => l10n.calloutSuccess,
    question => l10n.calloutQuestion,
    warning => l10n.calloutWarning,
    danger => l10n.calloutDanger,
    quote => l10n.calloutQuote,
  };

  /// The colour of its icon, title and bar: theme colours that keep their
  /// contrast on the surface in light and dark alike.
  Color color(ThemeData theme) {
    final colors = theme.colorScheme;
    final extras = theme.extras;
    return switch (this) {
      note => colors.primary,
      info => extras.info,
      tip => colors.tertiary,
      success => extras.success,
      question => colors.secondary,
      warning => extras.warning,
      danger => colors.error,
      quote => colors.onSurfaceVariant,
    };
  }
}

class _CalloutBuilder() extends BlockComponentBuilder {
  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return _Callout(key: node.key, node: node, configuration: configuration);
  }

  @override
  BlockComponentValidate get validate =>
      (node) => node.delta == null;
}

class const _Callout({
  required super.node,
  required super.configuration,
  super.key,
}) extends BlockComponentStatefulWidget {
  @override
  State<_Callout> createState() => _CalloutState();
}

class _CalloutState()
    extends State<_Callout>
    with SelectableMixin, BlockComponentConfigurable {
  final _boxKey = GlobalKey();

  late final _editorState = context.read<EditorState>();

  /// Whether it shows its blocks, read-only.
  late var _open = widget.node.attributes[calloutFoldedKey] != true;

  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  RenderBox? get _renderBox => context.findRenderObject() as RenderBox?;

  void _update(Map<String, Object?> attributes) {
    final transaction = _editorState.transaction..updateNode(node, attributes);
    unawaited(_editorState.apply(transaction));
  }

  void _remove() {
    final transaction = _editorState.transaction..deleteNode(node);
    unawaited(_editorState.apply(transaction));
  }

  /// Puts a line into an emptied callout, the caret on it.
  void _writeInside() {
    final transaction = _editorState.transaction
      ..insertNode([...node.path, 0], paragraphNode())
      ..afterSelection = Selection.collapsed(Position(path: [...node.path, 0]));
    unawaited(_editorState.apply(transaction));
  }

  Future<void> _editTitle(_Kind kind) async {
    final title = await showDialog<String>(
      context: context,
      builder: (context) => _TitleDialog(
        title: node.attributes[calloutTitleKey] as String? ?? '',
        kindLabel: kind.label(AppLocalizations.of(context)),
      ),
    );
    if (title != null && mounted) {
      _update({calloutTitleKey: title.trim()});
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final editing = _editorState.editable;
    final kind = _Kind.of(node.attributes[calloutKindKey]);
    final accent = kind.color(theme);
    final title = (node.attributes[calloutTitleKey] as String? ?? '').trim();
    final folded = node.attributes[calloutFoldedKey] == true;
    final open = editing || _open;

    final header = Row(
      children: [
        Icon(kind.icon, size: 20, color: accent),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title.isEmpty ? kind.label(l10n) : title,
            style: theme.textTheme.titleSmall?.copyWith(
              color: accent,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (editing)
          _CalloutMenu(
            kind: kind,
            folded: folded,
            onKind: (kind) => _update({calloutKindKey: kind.name}),
            onEditTitle: () => _editTitle(kind),
            onFolded: (folded) => _update({calloutFoldedKey: folded}),
            onRemove: _remove,
          )
        else
          IconButton(
            icon: Icon(
              open ? LucideIcons.chevronDown : LucideIcons.chevronRight,
              size: 20,
            ),
            tooltip: open ? l10n.calloutHide : l10n.calloutShow,
            visualDensity: VisualDensity.compact,
            onPressed: () => setState(() => _open = !_open),
          ),
      ],
    );

    return Padding(
      padding: margin,
      child: ClipRRect(
        key: _boxKey,
        borderRadius: BorderRadius.circular(8),
        child: ColoredBox(
          color: accent.withValues(alpha: 0.10),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 8, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    if (open)
                      for (final child in node.children)
                        _editorState.renderer.build(context, child),
                    if (editing && node.children.isEmpty)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          onPressed: _writeInside,
                          child: Text(l10n.calloutWriteInside),
                        ),
                      ),
                  ],
                ),
              ),
              // The bar along its start.
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                child: SizedBox(width: 4, child: ColoredBox(color: accent)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Position start() => Position(path: node.path);

  @override
  Position end() => Position(path: node.path, offset: 1);

  @override
  Position getPositionInOffset(Offset start) => end();

  @override
  bool get shouldCursorBlink => false;

  @override
  CursorStyle get cursorStyle => CursorStyle.cover;

  @override
  Rect getBlockRect({bool shiftWithBaseOffset = false}) =>
      getRectsInSelection(Selection.invalid()).first;

  @override
  Rect? getCursorRectInPosition(
    Position position, {
    bool shiftWithBaseOffset = false,
  }) => getRectsInSelection(Selection.collapsed(position)).firstOrNull;

  @override
  List<Rect> getRectsInSelection(
    Selection selection, {
    bool shiftWithBaseOffset = false,
  }) {
    final parent = _renderBox;
    if (parent == null) {
      return [];
    }
    final box = _boxKey.currentContext?.findRenderObject();
    return [
      if (box is RenderBox)
        box.localToGlobal(Offset.zero, ancestor: parent) & box.size
      else
        Offset.zero & parent.size,
    ];
  }

  @override
  Selection getSelectionInRange(Offset start, Offset end) =>
      Selection.single(path: node.path, startOffset: 0, endOffset: 1);

  @override
  Offset localToGlobal(Offset offset, {bool shiftWithBaseOffset = false}) =>
      _renderBox!.localToGlobal(offset);
}

/// The header's menu, in the editor: the kind, the title, whether it starts
/// folded, and removing it.
class const _CalloutMenu({
  required final _Kind kind,
  required final bool folded,
  required final ValueChanged<_Kind> onKind,
  required final VoidCallback onEditTitle,
  required final ValueChanged<bool> onFolded,
  required final VoidCallback onRemove,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return MenuAnchor(
      menuChildren: [
        for (final option in _Kind.values)
          MenuItemButton(
            leadingIcon: Icon(option.icon, color: option.color(theme)),
            trailingIcon: option == kind
                ? const Icon(LucideIcons.check, size: 18)
                : null,
            onPressed: () => onKind(option),
            child: Text(option.label(l10n)),
          ),
        const Divider(),
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.pencil),
          onPressed: onEditTitle,
          child: Text(l10n.calloutEditTitle),
        ),
        CheckboxMenuButton(
          value: folded,
          onChanged: (value) => onFolded(value ?? false),
          child: Text(l10n.calloutFoldedAtFirst),
        ),
        const Divider(),
        MenuItemButton(
          leadingIcon: Icon(LucideIcons.trash2, color: theme.colorScheme.error),
          onPressed: onRemove,
          child: Text(l10n.calloutRemove),
        ),
      ],
      builder: (context, controller, child) => IconButton(
        icon: const Icon(LucideIcons.ellipsis, size: 20),
        tooltip: l10n.calloutOptions,
        visualDensity: VisualDensity.compact,
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}

/// Asks for a callout's title; empty for its kind's name.
class const _TitleDialog({
  required final String title,
  required final String kindLabel,
}) extends StatefulWidget {
  @override
  State<_TitleDialog> createState() => _TitleDialogState();
}

class _TitleDialogState() extends State<_TitleDialog> {
  late final _field = TextEditingController(text: widget.title);

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void save() => Navigator.of(context).pop(_field.text);
    return AlertDialog(
      title: Text(l10n.calloutTitleDialog),
      content: TextField(
        maxLength: TextLimits.title,
        buildCounter: nearLimitCounter,
        controller: _field,
        autofocus: true,
        decoration: InputDecoration(
          labelText: l10n.calloutTitleLabel,
          hintText: widget.kindLabel,
          helperText: l10n.calloutTitleHelper,
        ),
        onSubmitted: (_) => save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(onPressed: save, child: Text(l10n.commonSave)),
      ],
    );
  }
}
