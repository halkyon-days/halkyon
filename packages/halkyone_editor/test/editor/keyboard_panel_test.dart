import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// On phones, Insert and the block's button open their lists in the
/// keyboard's place, at its height, the format bar staying where it was,
/// as Notion's (Halkyon's ADR 0076, the developer's of 18 Dec 2026).
void main() {
  const keyboard = 300.0;

  Future<EditorState> edit(
    WidgetTester tester,
    List<String> lines, {
    double? height,
  }) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: editorTestDelegates,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              height: height ?? double.infinity,
              child: RichContentEditor(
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
                onChanged: (_) {},
                formatBar: true,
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
    // The caret where the tap puts it: the editor's selection service
    // puts it back there as the window changes.
    await tester.tap(find.text(lines.first, findRichText: true));
    await tester.pump(const Duration(seconds: 1));
    return state;
  }

  /// The keyboard going as the panel opens, or coming back.
  Future<void> keyboardTo(WidgetTester tester, double height) async {
    tester.view.viewInsets = FakeViewPadding(bottom: height);
    await tester.pumpAndSettle();
  }

  double barTop(WidgetTester tester) =>
      tester.getTopLeft(find.byType(FormatBar)).dy;

  List<(String, String)> blocksOf(EditorState state) => [
    for (final node in state.document.root.children)
      (node.type, textOfNode(node) ?? ''),
  ];

  testWidgets('Insert hides the keyboard and lists the blocks in its place, '
      'the bar staying put; a block chosen is inserted and the keyboard '
      'comes back', (tester) async {
    final state = await edit(tester, ['Go']);
    final top = barTop(tester);
    expect(tester.testTextInput.hasAnyClients, isTrue);

    await tester.tap(find.byTooltip('Insert'));
    await tester.pump();
    expect(tester.testTextInput.hasAnyClients, isFalse, reason: 'hidden');
    await keyboardTo(tester, 0);

    expect(find.byType(KeyboardPanel), findsOneWidget);
    expect(tester.getSize(find.byType(KeyboardPanel)).height, keyboard);
    expect(barTop(tester), top, reason: 'the bar where it was');
    expect(find.byType(BottomSheet), findsNothing, reason: 'no sheet');
    expect(find.byTooltip('Back to the keyboard'), findsOneWidget);

    await tester.tap(find.text('Divider'));
    await tester.pump();
    expect(find.byType(KeyboardPanel), findsNothing);
    expect(tester.testTextInput.hasAnyClients, isTrue, reason: 'back');
    await keyboardTo(tester, keyboard);
    expect(barTop(tester), top);
    expect(blocksOf(state).map((block) => block.$1), contains('divider'));
  });

  testWidgets("the block's button lists Turn into, then Move up, Move down, "
      'Duplicate and Delete; a kind chosen turns the block', (tester) async {
    final state = await edit(tester, ['Go', 'on']);

    await tester.tap(find.byTooltip('Turn into, move or duplicate'));
    await tester.pump();
    await keyboardTo(tester, 0);
    expect(find.text('Turn into'), findsOneWidget);
    for (final action in ['Move up', 'Move down', 'Duplicate', 'Delete']) {
      expect(find.text(action), findsOneWidget, reason: action);
    }
    final heading = find.text('Heading 1');
    final quote = find.text('Quote');
    expect(
      tester.getTopLeft(heading).dy,
      tester.getTopLeft(find.text('Text').first).dy,
      reason: 'two columns, as Notion lists them',
    );
    expect(quote, findsOneWidget);

    await tester.tap(heading);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(KeyboardPanel), findsNothing);
    expect(state.getNodeAtPath([0])!.type, 'heading');
    expect(tester.testTextInput.hasAnyClients, isTrue);
  });

  testWidgets('Move down there moves the block, the caret going with it', (
    tester,
  ) async {
    final state = await edit(tester, ['a', 'b']);

    await tester.tap(find.byTooltip('Turn into, move or duplicate'));
    await tester.pump();
    await keyboardTo(tester, 0);
    await tester.ensureVisible(find.text('Move down'));
    await tester.tap(find.text('Move down'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    expect(blocksOf(state), [('paragraph', 'b'), ('paragraph', 'a')]);
    expect(state.selection?.start.path, [1]);
  });

  testWidgets("its button again, or ⊗ at the bar's end, closes it for the "
      'keyboard; the button there hides the keyboard', (tester) async {
    await edit(tester, ['Go']);

    await tester.tap(find.byTooltip('Insert'));
    await tester.pump();
    await keyboardTo(tester, 0);
    final insert = tester.widget<IconButton>(
      find.ancestor(
        of: find.byIcon(LucideIcons.plus),
        matching: find.byType(IconButton),
      ),
    );
    expect(insert.isSelected, isTrue, reason: 'its button shows it open');
    await tester.tap(find.byTooltip('Insert'));
    await tester.pump();
    expect(find.byType(KeyboardPanel), findsNothing);
    expect(tester.testTextInput.hasAnyClients, isTrue);
    await keyboardTo(tester, keyboard);

    await tester.tap(find.byTooltip('Turn into, move or duplicate'));
    await tester.pump();
    await keyboardTo(tester, 0);
    await tester.tap(find.byTooltip('Back to the keyboard'));
    await tester.pump();
    expect(find.byType(KeyboardPanel), findsNothing);
    expect(tester.testTextInput.hasAnyClients, isTrue);
    await keyboardTo(tester, keyboard);

    await tester.tap(find.byTooltip('Hide the keyboard'));
    await tester.pump();
    expect(find.byType(FormatBar), findsNothing, reason: 'the editor left');
  });

  testWidgets('a field written in place, with more below it, opens its menus '
      'as sheets: no room for a list below its bar', (tester) async {
    await edit(tester, ['Go'], height: 200);

    await tester.tap(find.byTooltip('Insert'));
    await tester.pumpAndSettle();
    expect(find.byType(KeyboardPanel), findsNothing);
    expect(find.text('Divider'), findsOneWidget, reason: 'in the sheet');
  });

  testWidgets(
    'on a desktop, Insert still opens its menu, and no keyboard button',
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
    (tester) async {
      await edit(tester, ['Go']);
      expect(find.byTooltip('Hide the keyboard'), findsNothing);
      await tester.tap(find.byTooltip('Insert'));
      await tester.pumpAndSettle();
      expect(find.byType(KeyboardPanel), findsNothing);
      expect(find.text('Divider'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    },
  );
}
