import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A block taken as a whole, like the editor's own image block: selected,
/// copied and deleted as one, with no caret inside it. Its state mixes this
/// in after [SelectableMixin] and [BlockComponentConfigurable], and builds
/// with [buildAtomic].
///
/// In an editor it has a remove button, top right: on hover with a mouse,
/// always on touch screens, which have no hover. Read-only, it is only what
/// it shows.
mixin AtomicBlock<T extends BlockComponentStatefulWidget>
    on State<T>, SelectableMixin<T>, BlockComponentConfigurable<T> {
  final _contentKey = GlobalKey();
  var _hovered = false;

  /// The editor it is in.
  late final EditorState editorState = context.read<EditorState>();

  /// Whether it is in an editor rather than shown read-only.
  bool get editing => editorState.editable;

  RenderBox? get _renderBox => context.findRenderObject() as RenderBox?;

  /// Removes the block from the document.
  void remove() {
    final transaction = editorState.transaction..deleteNode(node);
    unawaited(editorState.apply(transaction));
  }

  /// The block around [child]: selectable as a whole, with the remove button
  /// labelled [removeLabel] while [editing].
  Widget buildAtomic({required Widget child, required String removeLabel}) {
    final touch = switch (defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS => true,
      _ => false,
    };
    final content = Padding(key: _contentKey, padding: padding, child: child);
    return Padding(
      padding: margin,
      child: BlockSelectionContainer(
        node: node,
        delegate: this,
        listenable: editorState.selectionNotifier,
        remoteSelection: editorState.remoteSelections,
        blockColor: editorState.editorStyle.selectionColor,
        supportTypes: const [BlockSelectionType.block],
        child: !editing
            ? content
            : MouseRegion(
                onEnter: (_) => setState(() => _hovered = true),
                onExit: (_) => setState(() => _hovered = false),
                child: Stack(
                  children: [
                    // Room beside the button, so it covers nothing.
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 40),
                      child: content,
                    ),
                    PositionedDirectional(
                      top: 0,
                      end: 0,
                      child: AnimatedOpacity(
                        opacity: touch || _hovered ? 1 : 0,
                        duration: const Duration(milliseconds: 120),
                        child: IconButton.filledTonal(
                          icon: const Icon(LucideIcons.x, size: 16),
                          tooltip: removeLabel,
                          visualDensity: VisualDensity.compact,
                          onPressed: remove,
                        ),
                      ),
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
  Rect getBlockRect({bool shiftWithBaseOffset = false}) {
    final box = _contentKey.currentContext?.findRenderObject();
    return box is RenderBox ? Offset.zero & box.size : Rect.zero;
  }

  @override
  Rect? getCursorRectInPosition(
    Position position, {
    bool shiftWithBaseOffset = false,
  }) {
    final size = _renderBox?.size;
    return size == null
        ? null
        : Rect.fromLTWH(-size.width / 2, 0, size.width, size.height);
  }

  @override
  List<Rect> getRectsInSelection(
    Selection selection, {
    bool shiftWithBaseOffset = false,
  }) {
    final parent = _renderBox;
    if (parent == null) {
      return [];
    }
    final box = _contentKey.currentContext?.findRenderObject();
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

/// A builder of atomic blocks: valid without text or children of their own.
abstract class AtomicBlockBuilder() extends BlockComponentBuilder {
  @override
  BlockComponentValidate get validate =>
      (node) => node.delta == null && node.children.isEmpty;
}

/// The box an atomic block shows when it holds nothing yet, or what it holds
/// can't be shown: [icon] and [text], and [action] if there is something to
/// do about it.
class const BlockNotice({
  required final IconData icon,
  required final String text,
  final Widget? action,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(color: color),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}
