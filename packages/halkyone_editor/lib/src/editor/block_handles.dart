import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_editor/l10n/halkyone_editor_localizations.dart';
import 'package:halkyone_editor/src/editor/block_actions.dart';
import 'package:halkyone_editor/src/editor/code_block.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// How wide the handles are together, drawn left of the block.
const _handlesWidth = 48.0;

/// Notion's handles beside the block under a mouse (Halkyon's ADR 0076, D1):
/// *+* adds a line below it, Alt-click above, and asks what to insert there
/// ([onAdd]); *⠿* is dragged to move the block, a line showing where it
/// lands, or clicked for its menu ([onMenu]), the block selected. Drawn in
/// the margin left of [child], the editor, over whatever is there.
class const BlockHandles({
  required final EditorState editorState,

  /// Called once a line is added, the caret in it.
  required final VoidCallback onAdd,

  /// Called once the block is selected.
  required final VoidCallback onMenu,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<BlockHandles> createState() => _BlockHandlesState();
}

class _BlockHandlesState() extends State<BlockHandles> {
  final _overlay = OverlayPortalController();

  /// The block the handles are beside.
  Node? _block;

  /// Whether the pointer is over the editor, or over the handles.
  var _inEditor = false;
  var _onHandles = false;

  /// While a block is dragged: where it would land.
  ({Node target, bool after})? _drop;
  var _dragging = false;

  @override
  void initState() {
    super.initState();
    _overlay.show();
  }

  /// The deepest block in [parent] spanning the height [dy], a table taken
  /// whole.
  static Node? _blockAt(Node parent, double dy) {
    for (final child in parent.children) {
      final rect = child.rect;
      if (rect != Rect.zero && dy >= rect.top && dy < rect.bottom) {
        if (child.type == TableBlockKeys.type) {
          return child;
        }
        return _blockAt(child, dy) ?? child;
      }
    }
    return null;
  }

  void _hover(Offset global) {
    _inEditor = true;
    final block = _blockAt(widget.editorState.document.root, global.dy);
    if (block != _block) {
      setState(() => _block = block);
    }
  }

  void _leave() {
    _inEditor = false;
    // The pointer may be on its way to the handles, in the margin.
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 150), () {
        if (mounted && !_inEditor && !_onHandles && !_dragging) {
          setState(() => _block = null);
        }
      }),
    );
  }

  void _add(Node block) {
    final above = HardwareKeyboard.instance.isAltPressed;
    final at = above ? block.path : block.path.next;
    final transaction = widget.editorState.transaction
      ..insertNode(at, paragraphNode())
      ..afterSelection = Selection.collapsed(Position(path: at));
    unawaited(() async {
      await widget.editorState.apply(transaction);
      widget.onAdd();
    }());
  }

  void _menu(Node block) {
    widget.editorState.selection = switch (block.delta) {
      final delta? => Selection(
        start: Position(path: block.path),
        end: Position(path: block.path, offset: delta.length),
      ),
      null => Selection.collapsed(Position(path: block.path)),
    };
    widget.onMenu();
  }

  void _dragTo(Node block, Offset global) {
    final target = _blockAt(widget.editorState.document.root, global.dy);
    final drop =
        target == null ||
            target == block ||
            block.path.isAncestorOf(target.path)
        ? null
        : (target: target, after: global.dy > target.rect.center.dy);
    if (drop != _drop) {
      setState(() => _drop = drop);
    }
  }

  void _dropped(Node block) {
    final drop = _drop;
    setState(() {
      _drop = null;
      _dragging = false;
      _block = null;
    });
    if (drop != null) {
      unawaited(
        moveBlockTo(
          widget.editorState,
          block,
          drop.target,
          after: drop.after,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => OverlayPortal(
    controller: _overlay,
    overlayChildBuilder: _handles,
    child: MouseRegion(
      onHover: (event) => _hover(event.position),
      onExit: (_) => _leave(),
      // The handles go as the editor scrolls, the block moving away.
      child: NotificationListener<ScrollNotification>(
        onNotification: (_) {
          if (_block != null && !_dragging) {
            setState(() => _block = null);
          }
          return false;
        },
        child: widget.child,
      ),
    ),
  );

  Widget _handles(BuildContext context) {
    final block = _block;
    final overlay = Overlay.of(context).context.findRenderObject();
    if (block == null || overlay is! RenderBox || !overlay.hasSize) {
      return const SizedBox.shrink();
    }
    final l10n = HalkyonEditorLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    Rect local(Rect global) => Rect.fromPoints(
      overlay.globalToLocal(global.topLeft),
      overlay.globalToLocal(global.bottomRight),
    );
    final rect = local(block.rect);
    final drop = _drop;
    final dropRect = drop == null ? null : local(drop.target.rect);
    final label = switch (textOfNode(block)) {
      final text? when text.trim().isNotEmpty => text.trim(),
      _ => '…',
    };
    return Stack(
      children: [
        Positioned(
          left: (rect.left - _handlesWidth).clamp(0, double.infinity),
          top: rect.top,
          child: MouseRegion(
            onEnter: (_) => _onHandles = true,
            onExit: (_) {
              _onHandles = false;
              _leave();
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Handle(
                  icon: LucideIcons.plus,
                  tooltip: l10n.blockAddTooltip,
                  onTap: () => _add(block),
                ),
                Draggable<Node>(
                  data: block,
                  onDragStarted: () => setState(() => _dragging = true),
                  onDragUpdate: (details) =>
                      _dragTo(block, details.globalPosition),
                  onDragEnd: (_) => _dropped(block),
                  feedback: Material(
                    elevation: 4,
                    borderRadius: BorderRadius.circular(6),
                    color: colors.surfaceContainerHigh,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                  child: _Handle(
                    icon: LucideIcons.gripVertical,
                    tooltip: l10n.blockDragTooltip,
                    onTap: () => _menu(block),
                    cursor: SystemMouseCursors.grab,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (dropRect != null)
          Positioned(
            left: dropRect.left,
            width: dropRect.width,
            top: (drop!.after ? dropRect.bottom : dropRect.top) - 1,
            height: 2,
            child: IgnorePointer(child: ColoredBox(color: colors.primary)),
          ),
      ],
    );
  }
}

/// One of the handles: faint until the pointer is on it.
class const _Handle({
  required final IconData icon,
  required final String tooltip,
  required final VoidCallback onTap,
  final MouseCursor cursor = SystemMouseCursors.click,
}) extends StatefulWidget {
  @override
  State<_Handle> createState() => _HandleState();
}

class _HandleState() extends State<_Handle> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: widget.tooltip,
      // As the study buttons' keys: not at once (Halkyon's 3 Dec 2026).
      waitDuration: const Duration(milliseconds: 500),
      child: MouseRegion(
        cursor: widget.cursor,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            width: _handlesWidth / 2,
            height: 24,
            decoration: BoxDecoration(
              color: _hovered ? colors.surfaceContainerHighest : null,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Icon(
              widget.icon,
              size: 18,
              color: _hovered
                  ? colors.onSurface
                  : colors.onSurfaceVariant.withValues(alpha: 0.6),
            ),
          ),
        ),
      ),
    );
  }
}
