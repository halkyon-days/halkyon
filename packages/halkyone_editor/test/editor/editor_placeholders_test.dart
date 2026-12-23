import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final german = lookupHalkyonEditorLocalizations(const Locale('de'));

  /// The placeholder an empty [node] shows, among the builders for [l10n].
  String placeholderOf(Node node, HalkyonEditorLocalizations l10n) =>
      buildersWithUnknown(
        basicBlocks,
        l10n,
      )[node.type]!.configuration.placeholderText(node);

  test("the editor's own text blocks say what they are in the app's "
      'language', () {
    expect(placeholderOf(bulletedListNode(), german), german.blockListItem);
    expect(placeholderOf(numberedListNode(), german), german.blockListItem);
    expect(
      placeholderOf(todoListNode(checked: false), german),
      german.blockChecklistItem,
    );
    expect(placeholderOf(quoteNode(), german), german.blockQuote);
    expect(
      placeholderOf(headingNode(level: 2), german),
      german.blockHeading(2),
    );
  });

  test('an empty line hints at the / menu on the desktop only, where it '
      'is', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(placeholderOf(paragraphNode(), german), german.editorSlashHint);

    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(placeholderOf(paragraphNode(), german).trim(), isEmpty);
    debugDefaultTargetPlatformOverride = null;
  });

  test('the blocks keep what else the editor set them up with', () {
    final todo =
        buildersWithUnknown(basicBlocks, german)[TodoListBlockKeys.type]!
            as TodoListBlockComponentBuilder;

    expect(todo.toggleChildrenTriggers, isNotEmpty);
  });
}
