import 'dart:async';
import 'dart:convert';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_editor/src/editor/code_block.dart';
import 'package:material_ui/material_ui.dart';

/// Copying and pasting between the app's editors with every format kept
/// (decided 2026-10-11): bold, links, furigana, formulas, callouts,
/// spoilers… The system's clipboard holds plain text only (the editor's own
/// copy drops what it makes of the formats), so the blocks copied last stay
/// here beside it; a paste takes them while the system's clipboard still
/// holds their text, and plain text otherwise, as from another app. Other
/// apps get the plain text.
///
/// The blocks stay in memory for as long as the app runs, whoever is signed
/// in, as the text on the system's clipboard does.
abstract final class EditorClipboard() {
  /// What was copied last: its text, and its blocks as the editor's JSON.
  static ({String text, List<Map<String, Object?>> blocks})? _copied;

  /// Copies the selection of [editorState]; false without text selected.
  static bool copy(EditorState editorState) {
    final selection = editorState.selection?.normalized;
    if (selection == null || selection.isCollapsed) {
      return false;
    }
    final text = editorState.selectedText(selection);
    final blocks = [
      for (final node in editorState.getSelectedNodes(selection: selection))
        // A copy of its own: later edits mustn't reach what was copied.
        jsonDecode(jsonEncode(node.toJson())) as Map<String, Object?>,
    ];
    if (blocks.isEmpty) {
      return false;
    }
    _copied = (text: text, blocks: blocks);
    unawaited(Clipboard.setData(ClipboardData(text: text)));
    return true;
  }

  /// Copies the selection of [editorState] and takes it out.
  static Future<void> cut(EditorState editorState) async {
    if (copy(editorState)) {
      await editorState.deleteSelectionIfNeeded();
    }
  }

  /// Pastes at the selection of [editorState]: what was copied here, with
  /// its formats, while the system's clipboard holds its text; whatever the
  /// clipboard holds otherwise, as the editor pastes it.
  static Future<void> paste(EditorState editorState) async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    final copied = _copied;
    if (copied == null || text == null || _lines(text) != _lines(copied.text)) {
      pasteCommand.execute(editorState);
      return;
    }
    final blocks = [
      for (final json in copied.blocks)
        Node.fromJson(Map<String, Object>.from(json)),
    ];
    switch (blocks) {
      // A block without text (a formula, an image…) goes after the one at
      // the caret, which the editor's paste of one block leaves out.
      case [final block] when block.delta == null:
        final selection = await editorState.deleteSelectionIfNeeded();
        if (selection == null) {
          return;
        }
        final transaction = editorState.transaction
          ..insertNode(selection.end.path.next, block)
          ..afterSelection = Selection.collapsed(
            Position(path: selection.end.path.next),
          );
        await editorState.apply(transaction);
      case [final block]:
        await editorState.pasteSingleLineNode(block);
      default:
        await editorState.pasteMultiLineNodes(blocks);
    }
  }

  /// [text] as compared: the system may end lines its own way.
  static String _lines(String text) => text.replaceAll('\r\n', '\n');

  /// Forgets what was copied; for tests.
  @visibleForTesting
  static void clear() => _copied = null;
}

/// The editor's shortcuts, copying, cutting and pasting through
/// [EditorClipboard] and with [link] for Ctrl+K in place of the editor's
/// own link menu; the rest as the editor has them.
List<CommandShortcutEvent> clipboardShortcuts({
  required CommandShortcutEvent link,
}) => [
  for (final event in standardCommandShortcutEvents)
    if (!_replaced.contains(event)) event,
  link,
  CommandShortcutEvent(
    key: copyCommand.key,
    getDescription: () => copyCommand.description ?? '',
    command: 'ctrl+c',
    macOSCommand: 'cmd+c',
    handler: (editorState) => EditorClipboard.copy(editorState)
        ? KeyEventResult.handled
        : KeyEventResult.ignored,
  ),
  CommandShortcutEvent(
    key: cutCommand.key,
    getDescription: () => cutCommand.description ?? '',
    command: 'ctrl+x',
    macOSCommand: 'cmd+x',
    handler: (editorState) {
      if (editorState.selection == null) {
        return KeyEventResult.ignored;
      }
      unawaited(EditorClipboard.cut(editorState));
      return KeyEventResult.handled;
    },
  ),
  CommandShortcutEvent(
    key: pasteCommand.key,
    getDescription: () => pasteCommand.description ?? '',
    command: 'ctrl+v',
    macOSCommand: 'cmd+v',
    handler: (editorState) {
      if (editorState.selection == null) {
        return KeyEventResult.ignored;
      }
      unawaited(EditorClipboard.paste(editorState));
      return KeyEventResult.handled;
    },
  ),
];

final _replaced = {showLinkMenuCommand, copyCommand, cutCommand, pasteCommand};
