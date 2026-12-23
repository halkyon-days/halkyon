import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/foundation.dart';
import 'package:halkyone_editor/l10n/halkyone_editor_localizations.dart';
import 'package:halkyone_editor/src/editor/block_actions.dart';
import 'package:halkyone_editor/src/editor/code_screen.dart';
import 'package:halkyone_editor/src/editor/editor_blocks.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Whether keys are named as on a Mac, Cmd in place of Ctrl.
bool get _mac => defaultTargetPlatform == TargetPlatform.macOS;

/// Ctrl and Shift (Cmd on a Mac) with [key], as the menus name it.
String _withShift(String key) => _mac ? '⌘⇧$key' : 'Ctrl+Shift+$key';

/// Notion's keys for blocks (Halkyon's ADR 0076, D3): Ctrl+Shift and a
/// kind's digit turns the blocks selected into it, Ctrl+D duplicates them,
/// Ctrl+Shift and an arrow moves them, Ctrl+/ calls [onMenu]. Code takes the
/// language of new code blocks around [context].
List<CommandShortcutEvent> blockShortcuts(
  BuildContext context,
  EditorBlocks blocks, {
  required VoidCallback onMenu,
}) {
  CommandShortcutEvent event(
    String key,
    String command,
    Future<bool> Function(EditorState state) run,
  ) => CommandShortcutEvent(
    key: 'block: $key',
    getDescription: () => key,
    command: 'ctrl+$command',
    macOSCommand: 'cmd+$command',
    handler: (state) {
      if (selectedBlocks(state).isEmpty) {
        return KeyEventResult.ignored;
      }
      unawaited(run(state));
      return KeyEventResult.handled;
    },
  );
  return [
    for (final kind in blocks.kinds)
      if (kind.key case final digit?)
        event(
          'turn into ${kind.type} $digit',
          // appflowy's name for it; one it doesn't know throws on every key.
          'shift+digit $digit',
          (state) => turnInto(
            state,
            kind,
            codeLanguage: CodeDefaults.maybeOf(context)?.language,
          ),
        ),
    event('duplicate', 'd', duplicateBlocks),
    event('move up', 'shift+arrow up', (state) => moveBlocks(state, up: true)),
    event(
      'move down',
      'shift+arrow down',
      (state) => moveBlocks(state, up: false),
    ),
    CommandShortcutEvent(
      key: 'block: menu',
      getDescription: () => 'menu',
      command: 'ctrl+slash',
      macOSCommand: 'cmd+slash',
      handler: (state) {
        if (selectedBlocks(state).isEmpty) {
          return KeyEventResult.ignored;
        }
        onMenu();
        return KeyEventResult.handled;
      },
    ),
  ];
}

/// One of the block menu's choices: its icon, its name, its keys on a
/// desktop, and what it does to the blocks selected.
typedef BlockChoice = ({
  IconData icon,
  String name,
  String? keys,
  Future<bool> Function(EditorState state) run,
});

/// What the menu of the blocks selected in [state] offers (Halkyon's ADR
/// 0076, D1, D4): Turn into each of [blocks]' kinds, where the blocks
/// turn, then Duplicate, Move up and down, Delete. The sheet lists them,
/// and on phones the panel in the keyboard's place.
({List<BlockChoice> turnInto, List<BlockChoice> actions}) blockChoices(
  BuildContext context,
  EditorState state,
  EditorBlocks blocks,
) {
  final l10n = HalkyonEditorLocalizations.of(context);
  final codeLanguage = CodeDefaults.maybeOf(context)?.language;
  final turnable = selectedBlocks(state).any(canTurn);
  return (
    turnInto: [
      if (turnable)
        for (final kind in blocks.kinds)
          (
            icon: kind.icon,
            name: kind.name(context),
            keys: switch (kind.key) {
              null => null,
              final key => _withShift('$key'),
            },
            run: (state) => turnInto(state, kind, codeLanguage: codeLanguage),
          ),
    ],
    actions: [
      (
        icon: LucideIcons.copy,
        name: l10n.blockDuplicate,
        keys: _mac ? '⌘D' : 'Ctrl+D',
        run: duplicateBlocks,
      ),
      (
        icon: LucideIcons.arrowUp,
        name: l10n.blockMoveUp,
        keys: _withShift('↑'),
        run: (state) => moveBlocks(state, up: true),
      ),
      (
        icon: LucideIcons.arrowDown,
        name: l10n.blockMoveDown,
        keys: _withShift('↓'),
        run: (state) => moveBlocks(state, up: false),
      ),
      (
        icon: LucideIcons.trash2,
        name: l10n.blockDelete,
        keys: null,
        run: deleteBlocks,
      ),
    ],
  );
}

/// The menu of the blocks selected in [state] (Halkyon's ADR 0076, D1, D4),
/// as a sheet: [blockChoices], each with its keys. Completes once what was
/// chosen is done.
Future<void> showBlockMenu(
  BuildContext context,
  EditorState state,
  EditorBlocks blocks,
) async {
  final selection = state.selection;
  final choices = blockChoices(context, state, blocks);
  final chosen = await showAdaptiveSheet<Future<bool> Function(EditorState)>(
    context,
    builder: (context) => _BlockMenu(choices: choices),
  );
  // The sheet took the focus, and the editor's selection with it.
  if (state.selection == null && selection != null) {
    state.selection = selection;
  }
  if (chosen != null) {
    await chosen(state);
  }
}

class const _BlockMenu({
  required final ({List<BlockChoice> turnInto, List<BlockChoice> actions})
  choices,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonEditorLocalizations.of(context);
    final theme = Theme.of(context);
    final desktop = switch (theme.platform) {
      TargetPlatform.android || TargetPlatform.iOS => false,
      _ => true,
    };
    Widget item(BlockChoice choice) => ListTile(
      leading: Icon(choice.icon),
      title: Text(choice.name),
      trailing: desktop && choice.keys != null
          ? Text(
              choice.keys!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          : null,
      onTap: () => Navigator.of(context).pop(choice.run),
    );
    return SheetScaffold(
      title: l10n.blockActions,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (choices.turnInto.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(
                l10n.blockTurnInto,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            for (final choice in choices.turnInto) item(choice),
            const Divider(),
          ],
          for (final choice in choices.actions) item(choice),
        ],
      ),
    );
  }
}
