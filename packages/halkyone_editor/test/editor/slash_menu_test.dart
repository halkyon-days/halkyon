import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

void main() {
  /// The `/` menu opened in an editor 200 high, [above] from the window's top
  /// and [left] from its start, whose line holds [text]: where the menu and
  /// the caret are.
  Future<({Rect menu, Rect caret, Size window})> openMenu(
    WidgetTester tester, {
    required double above,
    double left = 300,
    String text = '',
  }) async {
    const window = Size(1000, 1000);
    tester.view
      ..physicalSize = window
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: editorTestDelegates,
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.only(top: above, left: left),
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                height: 200,
                child: RichContentEditor(
                  initialContent: RichContent.plain(text),
                  autofocus: true,
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    final editor = tester.widget<AppFlowyEditor>(find.byType(AppFlowyEditor));
    final slash = editor.characterShortcutEvents.singleWhere(
      (event) => event.character == '/',
    );

    await slash.handler(editor.editorState);
    await tester.pumpAndSettle();

    return (
      menu: tester.getRect(find.byType(SelectionMenuWidget)),
      caret: editor.editorState.selectionRects().single,
      window: window,
    );
  }

  /// Closes the menu, as the editor expects when it goes.
  Future<void> close(WidgetTester tester) async {
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(SelectionMenuWidget), findsNothing);
  }

  testWidgets('the / menu opens right below the line in a short editor with '
      'room under it', (tester) async {
    final (:menu, :caret, window: _) = await openMenu(tester, above: 100);

    expect(menu.top, moreOrLessEquals(caret.bottom + 10, epsilon: 1));
    expect(menu.left, moreOrLessEquals(caret.right, epsilon: 1));
    await close(tester);
  });

  testWidgets("the / menu opens right above the line near the window's foot", (
    tester,
  ) async {
    final (:menu, :caret, window: _) = await openMenu(tester, above: 790);

    expect(menu.bottom, moreOrLessEquals(caret.top - 10, epsilon: 1));
    expect(menu.top, greaterThanOrEqualTo(0));
    await close(tester);
  });

  testWidgets('the / menu stays in the window at its end', (tester) async {
    final (:menu, :caret, :window) = await openMenu(
      tester,
      above: 100,
      left: 700,
      text: 'twelve words',
    );

    expect(caret.right + menu.width, greaterThan(window.width));
    expect(menu.right, lessThanOrEqualTo(window.width));
    expect(menu.top, moreOrLessEquals(caret.bottom + 10, epsilon: 1));
    await close(tester);
  });

  testWidgets('a block chosen in the / menu is inserted, and the menu goes', (
    tester,
  ) async {
    await openMenu(tester, above: 100);

    await tester.tap(find.text('Heading 2'));
    await tester.pumpAndSettle();

    final editorState = tester
        .widget<AppFlowyEditor>(find.byType(AppFlowyEditor))
        .editorState;
    expect(editorState.document.root.children.first.type, 'heading');
    expect(find.byType(SelectionMenuWidget), findsNothing);
    expect(RichContentEditor.popupHasFocus, isFalse);
  });
}
