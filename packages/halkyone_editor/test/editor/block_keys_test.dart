import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// Notion's keys and the block's menu in the editor (Halkyon's ADR 0076, D1,
/// D3, D4).
void main() {
  late RichContent latest;

  Future<EditorState> edit(
    WidgetTester tester,
    List<String> lines, {
    EditorBlocks? blocks,
    Widget Function(Widget editor) around = _itself,
  }) async {
    latest = RichContent.empty();
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: editorTestDelegates,
        home: Scaffold(
          body: SizedBox(
            height: 600,
            child: around(
              RichContentEditor(
                initialContent: RichContent({
                  'document': {
                    'type': 'page',
                    'children': [
                      for (final line in lines)
                        {
                          'type': 'paragraph',
                          'data': {
                            'delta': [
                              {'insert': line},
                            ],
                          },
                        },
                    ],
                  },
                }),
                onChanged: (content) => latest = content,
                formatBar: true,
                blocks: blocks,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    final state = tester
        .widget<AppFlowyEditor>(find.byType(AppFlowyEditor))
        .editorState;
    await tester.tap(find.text(lines.first, findRichText: true));
    await tester.pump(const Duration(seconds: 1));
    state.selection = Selection.collapsed(Position(path: [0], offset: 1));
    await tester.pump();
    return state;
  }

  Future<void> press(
    WidgetTester tester,
    LogicalKeyboardKey key, {
    bool shift = false,
  }) async {
    await tester.sendKeyDownEvent(shortcutModifier);
    if (shift) {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    }
    await tester.sendKeyEvent(key);
    if (shift) {
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    }
    await tester.sendKeyUpEvent(shortcutModifier);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
  }

  List<(String, String)> blocksOf(EditorState state) => [
    for (final node in state.document.root.children)
      (node.type, textOfNode(node) ?? ''),
  ];

  testWidgets('Ctrl+Shift+2 turns the block into a heading, 0 back into '
      'text', (tester) async {
    final state = await edit(tester, ['Go']);

    await press(tester, LogicalKeyboardKey.digit2, shift: true);
    expect(state.getNodeAtPath([0])!.type, 'heading');
    expect(state.getNodeAtPath([0])!.attributes['level'], 2);

    await press(tester, LogicalKeyboardKey.digit0, shift: true);
    expect(blocksOf(state), [('paragraph', 'Go')]);
    expect(latest.plainText, contains('Go'));
  });

  testWidgets('Ctrl+Shift+8 turns it into code, in the language of new '
      'code blocks there', (tester) async {
    final state = await edit(
      tester,
      ['x := 1'],
      around: (editor) =>
          CodeDefaults(language: 'go', onChosen: (_) {}, child: editor),
    );

    await press(tester, LogicalKeyboardKey.digit8, shift: true);

    final node = state.getNodeAtPath([0])!;
    expect(node.type, codeBlockType);
    expect(node.attributes[codeLanguageKey], 'go');
  });

  testWidgets("an app's own kind takes its key: 7, Notion's toggle", (
    tester,
  ) async {
    final state = await edit(
      tester,
      ['secret'],
      blocks: basicBlocks.plus(
        EditorBlocks(
          builders: {'spoiler': ParagraphBlockComponentBuilder()},
          insertable: const [],
          kinds: [
            BlockKind(
              name: (context) => 'Spoiler',
              icon: LucideIcons.eyeOff,
              type: 'spoiler',
              key: 7,
            ),
          ],
        ),
      ),
    );

    await press(tester, LogicalKeyboardKey.digit7, shift: true);

    expect(blocksOf(state), [('spoiler', 'secret')]);
  });

  testWidgets('Ctrl+D duplicates the block; Ctrl+Shift+arrows move it', (
    tester,
  ) async {
    final state = await edit(tester, ['a', 'b']);

    await press(tester, LogicalKeyboardKey.keyD);
    expect(blocksOf(state), [
      ('paragraph', 'a'),
      ('paragraph', 'a'),
      ('paragraph', 'b'),
    ]);

    await press(tester, LogicalKeyboardKey.arrowDown, shift: true);
    expect(blocksOf(state), [
      ('paragraph', 'a'),
      ('paragraph', 'b'),
      ('paragraph', 'a'),
    ]);
    expect(state.selection?.start.path, [2]);

    await press(tester, LogicalKeyboardKey.arrowUp, shift: true);
    expect(state.selection?.start.path, [1]);
  });

  testWidgets(
    "Ctrl+/ opens the block's menu, naming each kind's keys on a desktop; a "
    'kind chosen turns the block',
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
    (tester) async {
      final state = await edit(tester, ['Go']);

      await press(tester, LogicalKeyboardKey.slash);
      expect(find.text('Turn into'), findsOneWidget);
      expect(find.text('Ctrl+Shift+1'), findsOneWidget);
      expect(find.text('Ctrl+D'), findsOneWidget);
      await tester.tap(find.text('Heading 1'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));

      expect(state.getNodeAtPath([0])!.type, 'heading');
      expect(state.getNodeAtPath([0])!.attributes['level'], 1);
    },
  );

  testWidgets("the format bar's button opens the menu too, for phones; "
      'Move down and Delete there', (tester) async {
    final state = await edit(tester, ['a', 'b']);

    await tester.tap(find.byTooltip('Turn into, move or duplicate'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Move down'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move down'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    expect(blocksOf(state), [('paragraph', 'b'), ('paragraph', 'a')]);

    await tester.tap(find.byTooltip('Turn into, move or duplicate'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    expect(blocksOf(state), [('paragraph', 'b')]);
  });
}

Widget _itself(Widget editor) => editor;
