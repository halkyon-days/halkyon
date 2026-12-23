import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/foundation.dart';
import 'package:halkyone_editor/src/editor/editor_blocks.dart';
import 'package:material_ui/material_ui.dart';

/// The `/` menu of [blocks] in place of the editor's own, whose items can't
/// be translated and whose Image item makes images that never show. Desktop
/// only, as the editor's (phones use the Insert button).
CharacterShortcutEvent slashMenu(BuildContext context, EditorBlocks blocks) {
  final style = _slashMenuStyle(Theme.of(context).colorScheme);
  final items = [
    // Named here, in the build: the menu asks later, outside any.
    for (final (block, name) in blocks.insertable.map(
      (block) => (block, block.name(context)),
    ))
      SelectionMenuItem(
        getName: () => name,
        icon: (editorState, selected, style) => Icon(
          block.icon,
          size: 18,
          color: selected
              ? style.selectionMenuItemSelectedIconColor
              : style.selectionMenuItemIconColor,
        ),
        keywords: block.keywords,
        // The menu's context is in the overlay; the editor's is the one
        // with its surroundings. The menu goes first: it would stay above
        // everything until the block is in, a dialog asking for it too.
        handler: (editorState, menuService, menuContext) {
          menuService.dismiss();
          return block.insert(context, editorState, editorState.selection);
        },
      ),
  ];
  return CharacterShortcutEvent(
    key: slashCommand.key,
    character: slashCommand.character,
    handler: (editorState) => _showSlashMenu(editorState, items, style),
  );
}

/// The kinds of line the menu opens in, as the editor's own.
const _menuLines = {
  ParagraphBlockKeys.type,
  HeadingBlockKeys.type,
  TodoListBlockKeys.type,
  BulletedListBlockKeys.type,
  NumberedListBlockKeys.type,
  QuoteBlockKeys.type,
};

/// Types the `/` and opens the menu by it, as the editor's own command does
/// (`customSlashCommand`), which always opens the editor's [SelectionMenu].
Future<bool> _showSlashMenu(
  EditorState editorState,
  List<SelectionMenuItem> items,
  SelectionMenuStyle style,
) async {
  if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
    return false;
  }
  final selected = editorState.selection;
  if (selected == null) {
    return false;
  }
  if (!selected.isCollapsed) {
    await editorState.deleteSelection(selected);
  }
  final caret = editorState.selection;
  if (caret == null || !caret.isCollapsed) {
    return true;
  }
  final node = editorState.getNodeAtPath(caret.start.path);
  if (node == null || !_opensMenu(node)) {
    return false;
  }
  // Until the menu keeps the focus itself.
  keepEditorFocusNotifier.increase();
  await editorState.insertTextAtPosition('/', position: caret.start);
  void letGo() => WidgetsBinding.instance.addPostFrameCallback(
    (_) => keepEditorFocusNotifier.decrease(),
  );
  final context = editorState.getNodeAtPath(caret.start.path)?.context;
  if (context == null || !context.mounted) {
    letGo();
    return true;
  }
  final menu = _SlashMenu(
    context: context,
    editorState: editorState,
    selectionMenuItems: items,
    singleColumn: true,
    style: style,
  );
  unawaited(menu.show().then((_) => letGo()));
  return true;
}

bool _opensMenu(Node node) {
  if (!_menuLines.contains(node.type)) {
    return false;
  }
  final parent = node.parent;
  return node.level <= 1 || parent == null || _opensMenu(parent);
}

/// The editor's menu by the caret wherever the editor is. The editor's own
/// place for it takes the editor to fill the window: it looks for room in
/// the editor rather than the window, and places the menu above the line
/// from the editor's foot in an overlay reaching to the window's, so from a
/// card's field it opened far below.
class _SlashMenu({
  required super.context,
  required super.editorState,
  required super.selectionMenuItems,
  required super.singleColumn,
  required super.style,
}) extends SelectionMenu {
  /// Between the menu and the line.
  static const _gap = 10.0;

  /// Between the menu and the window's sides.
  static const _margin = 8.0;

  @override
  (double? left, double? top, double? right, double? bottom) getPosition() {
    final overlay =
        Overlay.of(context, rootOverlay: true).context.findRenderObject()!
            as RenderBox;
    final room = overlay.size;
    final line = editorState.service.selectionService.selectionRects.first;
    final at = overlay.globalToLocal(line.topLeft) & line.size;
    final left = math.max(
      _margin,
      math.min(at.right, room.width - menuWidth - _margin),
    );
    final below = room.height - at.bottom - _gap;
    final above = at.top - _gap;
    return below >= menuHeight || below >= above
        ? (left, at.bottom + _gap, null, null)
        : (left, null, null, room.height - above);
  }
}

/// The `/` menu in the theme's colours rather than the editor's own: on the
/// surface Material gives menus, as the app's other menus are, the item the
/// arrow keys reach tinted as a focused menu item is.
SelectionMenuStyle _slashMenuStyle(ColorScheme colors) {
  // Material's state layer for a focused menu item: the text colour at 10%.
  final focused = Color.alphaBlend(
    colors.onSurface.withValues(alpha: 0.1),
    colors.surfaceContainer,
  );
  return SelectionMenuStyle(
    selectionMenuBackgroundColor: colors.surfaceContainer,
    selectionMenuItemTextColor: colors.onSurface,
    selectionMenuItemIconColor: colors.onSurfaceVariant,
    selectionMenuItemSelectedTextColor: colors.onSurface,
    selectionMenuItemSelectedIconColor: colors.onSurface,
    selectionMenuItemSelectedColor: focused,
    selectionMenuUnselectedLabelColor: colors.onSurfaceVariant,
    selectionMenuDividerColor: colors.outlineVariant,
    selectionMenuLinkBorderColor: colors.outline,
    selectionMenuInvalidLinkColor: colors.error,
    selectionMenuButtonColor: colors.primary,
    selectionMenuButtonTextColor: colors.onPrimary,
    selectionMenuButtonIconColor: colors.onPrimary,
    selectionMenuButtonBorderColor: colors.primary,
    selectionMenuTabIndicatorColor: colors.primary,
  );
}
