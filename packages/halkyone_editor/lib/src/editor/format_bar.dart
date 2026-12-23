import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:halkyone_editor/l10n/halkyone_editor_localizations.dart';
import 'package:halkyone_editor/src/editor/editor_blocks.dart';
import 'package:halkyone_editor/src/editor/link.dart';
import 'package:halkyone_editor/src/editor/scripts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The lists a phone's format bar opens in the keyboard's place.
enum FormatBarPanel() {
  /// The blocks to insert.
  insert,

  /// The block's menu: Turn into, move, duplicate, delete.
  block,
}

/// Formats the selection of [editorState]: alignment, bold, italic,
/// underline, a link, superscript and subscript, code, and the app's own
/// [actions]. Each button shows whether the selection has its format
/// already. With [onInsert], an Insert button comes first, for blocks; the
/// [pinned] blocks have buttons at the end, outside the scrolling, so they
/// are always at hand.
///
/// The bar takes no focus, so tapping a button leaves the editor focused and
/// its selection where it was; on phones, where there are no shortcut keys,
/// it is the way to format at all. It scrolls sideways when narrow.
class const FormatBar({
  required final EditorState editorState,

  /// Called by the Insert button, which shows only with it.
  final VoidCallback? onInsert,

  /// Called by the block's button, after Insert, which shows only with it:
  /// Turn into, move and duplicate on phones, which have no keys for them
  /// (Halkyon's ADR 0076, D4).
  final VoidCallback? onBlockMenu,

  /// The app's own buttons, after code.
  final List<FormatAction> actions = const [],

  /// Called with the action whose button was pressed.
  final ValueChanged<FormatAction>? onAction,

  /// Blocks with a button of their own at the end.
  final List<InsertableBlock> pinned = const [],

  /// Called with the pinned block whose button was pressed.
  final ValueChanged<InsertableBlock>? onPinned,

  /// Which list shows in the keyboard's place on a phone, its button shown
  /// pressed (Halkyon's ADR 0076, the developer's of 18 Dec 2026).
  final FormatBarPanel? panel,

  /// Called by the button at the bar's end, which shows only with it, on
  /// phones: it hides the keyboard, or with a [panel] open is ⊗ and brings
  /// the keyboard back.
  final VoidCallback? onKeyboardButton,
  super.key,
}) extends StatefulWidget {
  /// How tall the bar is, so what docks it can make room for it.
  static const height = 44.0;

  @override
  State<FormatBar> createState() => _FormatBarState();
}

class _FormatBarState() extends State<FormatBar> {
  late StreamSubscription<EditorTransactionValue> _changes;

  @override
  void initState() {
    super.initState();
    _follow(widget.editorState);
  }

  @override
  void didUpdateWidget(FormatBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.editorState != widget.editorState) {
      _unfollow(oldWidget.editorState);
      _follow(widget.editorState);
    }
  }

  @override
  void dispose() {
    _unfollow(widget.editorState);
    super.dispose();
  }

  // The buttons show the formats of the selection: anew whenever it moves
  // or the document changes.
  void _follow(EditorState editorState) {
    editorState.selectionNotifier.addListener(_changed);
    _changes = editorState.transactionStream.listen((_) => _changed());
  }

  void _unfollow(EditorState editorState) {
    editorState.selectionNotifier.removeListener(_changed);
    unawaited(_changes.cancel());
  }

  void _changed() {
    if (mounted) {
      setState(() {});
    }
  }

  /// Whether every block in the selection is aligned [align]; no alignment
  /// is left.
  bool _isAligned(String align) {
    final editorState = widget.editorState;
    final selection = editorState.selection;
    if (selection == null) {
      return false;
    }
    final nodes = editorState.getNodesInSelection(selection);
    return nodes.isNotEmpty &&
        nodes.every(
          (node) =>
              ((node.attributes[blockComponentAlign] as String?) ?? 'left') ==
              align,
        );
  }

  void _align(String align) {
    final editorState = widget.editorState;
    final selection = editorState.selection;
    if (selection == null) {
      return;
    }
    unawaited(
      editorState.updateNode(
        selection,
        (node) => node.copyWith(
          attributes: {...node.attributes, blockComponentAlign: align},
        ),
      ),
    );
  }

  /// Whether all of the selection has the mark [key]; at a caret, whether
  /// the next text typed takes it.
  bool _has(String key) =>
      widget.editorState.selection != null &&
      (widget.editorState.getDeltaAttributeValueInSelection<bool>(key) ??
          false);

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonEditorLocalizations.of(context);
    final editorState = widget.editorState;
    final formats = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Row(
        children: [
          if (widget.onInsert case final onInsert?) ...[
            _FormatButton(
              icon: const Icon(LucideIcons.plus),
              tooltip: l10n.editorInsert,
              active: widget.panel == FormatBarPanel.insert,
              onPressed: onInsert,
            ),
            if (widget.onBlockMenu case final onBlockMenu?)
              _FormatButton(
                // Notion's turn-into arrows: a grip is for dragging, which a
                // phone's bar doesn't.
                icon: const Icon(LucideIcons.repeat),
                tooltip: l10n.blockActionsTooltip,
                active: widget.panel == FormatBarPanel.block,
                onPressed: onBlockMenu,
              ),
            const _Divider(),
          ],
          _FormatButton(
            icon: const Icon(LucideIcons.textAlignStart),
            tooltip: l10n.formatAlignLeft,
            active: _isAligned('left'),
            onPressed: () => _align('left'),
          ),
          _FormatButton(
            icon: const Icon(LucideIcons.textAlignCenter),
            tooltip: l10n.formatAlignCenter,
            active: _isAligned('center'),
            onPressed: () => _align('center'),
          ),
          _FormatButton(
            icon: const Icon(LucideIcons.textAlignEnd),
            tooltip: l10n.formatAlignRight,
            active: _isAligned('right'),
            onPressed: () => _align('right'),
          ),
          const _Divider(),
          _FormatButton(
            icon: const Icon(LucideIcons.bold),
            tooltip: l10n.formatBold,
            active: _has(AppFlowyRichTextKeys.bold),
            onPressed: () =>
                editorState.toggleAttribute(AppFlowyRichTextKeys.bold),
          ),
          _FormatButton(
            icon: const Icon(LucideIcons.italic),
            tooltip: l10n.formatItalic,
            active: _has(AppFlowyRichTextKeys.italic),
            onPressed: () =>
                editorState.toggleAttribute(AppFlowyRichTextKeys.italic),
          ),
          _FormatButton(
            icon: const Icon(LucideIcons.underline),
            tooltip: l10n.formatUnderline,
            active: _has(AppFlowyRichTextKeys.underline),
            onPressed: () =>
                editorState.toggleAttribute(AppFlowyRichTextKeys.underline),
          ),
          _FormatButton(
            icon: const Icon(LucideIcons.link),
            tooltip: l10n.formatLink,
            active: hasLink(editorState),
            onPressed: () => editLink(context, editorState),
          ),
          const _Divider(),
          _FormatButton(
            icon: const Icon(LucideIcons.superscript),
            tooltip: l10n.formatSuperscript,
            active: _has(superscriptKey),
            onPressed: () => toggleScript(editorState, superscriptKey),
          ),
          _FormatButton(
            icon: const Icon(LucideIcons.subscript),
            tooltip: l10n.formatSubscript,
            active: _has(subscriptKey),
            onPressed: () => toggleScript(editorState, subscriptKey),
          ),
          _FormatButton(
            icon: const Icon(LucideIcons.code),
            tooltip: l10n.formatCode,
            active: _has(AppFlowyRichTextKeys.code),
            onPressed: () =>
                editorState.toggleAttribute(AppFlowyRichTextKeys.code),
          ),
          for (final action in widget.actions)
            _FormatButton(
              icon: action.iconOf?.call(context) ?? Icon(action.icon),
              tooltip: action.tooltip(context),
              active: action.active(editorState),
              onPressed: () => widget.onAction?.call(action),
            ),
        ],
      ),
    );
    return ExcludeFocus(
      child: SizedBox(
        height: FormatBar.height,
        child: Row(
          children: [
            Expanded(child: formats),
            if (widget.pinned.isNotEmpty) ...[
              const _Divider(),
              for (final block in widget.pinned)
                _FormatButton(
                  icon: Icon(block.icon),
                  tooltip: block.name(context),
                  active: false,
                  onPressed: () => widget.onPinned?.call(block),
                ),
              const SizedBox(width: 4),
            ],
            if (widget.onKeyboardButton case final onKeyboardButton?) ...[
              const _Divider(),
              _FormatButton(
                icon: Icon(
                  widget.panel == null
                      ? LucideIcons.keyboardOff
                      : LucideIcons.circleX,
                ),
                tooltip: widget.panel == null
                    ? l10n.editorHideKeyboard
                    : l10n.editorBackToKeyboard,
                active: false,
                onPressed: onKeyboardButton,
              ),
              const SizedBox(width: 4),
            ],
          ],
        ),
      ),
    );
  }
}

/// A format's button: its icon tinted, on a faint fill, while [active].
class const _FormatButton({
  /// An [Icon], or an icon of an app's own; sized and tinted here.
  required final Widget icon,
  required final String tooltip,
  required final bool active,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IconButton(
      icon: IconTheme.merge(
        data: IconThemeData(
          size: 18,
          color: active ? colors.primary : colors.onSurfaceVariant,
        ),
        child: icon,
      ),
      tooltip: tooltip,
      isSelected: active,
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        backgroundColor: active
            ? colors.primary.withValues(alpha: 0.12)
            : Colors.transparent,
      ),
    );
  }
}

/// Between groups of buttons.
class const _Divider() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 24,
    child: VerticalDivider(
      width: 12,
      color: Theme.of(context).colorScheme.outlineVariant,
    ),
  );
}
