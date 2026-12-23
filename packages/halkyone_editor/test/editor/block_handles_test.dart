import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

const _drag = 'Drag to move\nClick or Ctrl+/ for the menu';
const _add = 'Click to add below\nAlt-click to add above';

/// Notion's handles beside the block under a mouse (Halkyon's ADR 0076, D1).
void main() {
  final desktop = TargetPlatformVariant.only(TargetPlatform.linux);

  Future<EditorState> edit(WidgetTester tester, List<String> lines) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: editorTestDelegates,
        home: Scaffold(
          body: Padding(
            // A margin for the handles, as a card's field has.
            padding: const EdgeInsets.all(64),
            child: SizedBox(
              height: 600,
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
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    return tester
        .widget<AppFlowyEditor>(find.byType(AppFlowyEditor))
        .editorState;
  }

  TestGesture? mouse;
  setUp(() => mouse = null);

  /// Moves the test's one mouse over [line].
  Future<void> hover(WidgetTester tester, String line) async {
    var pointer = mouse;
    if (pointer == null) {
      pointer = mouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
      );
      addTearDown(pointer.removePointer);
      await pointer.addPointer(location: Offset.zero);
    }
    await pointer.moveTo(
      tester.getCenter(find.text(line, findRichText: true)),
    );
    await tester.pumpAndSettle();
  }

  List<String> texts(EditorState state) => [
    for (final node in state.document.root.children) textOfNode(node) ?? '',
  ];

  testWidgets(
    'show beside the block under the mouse, left of it',
    variant: desktop,
    (
      tester,
    ) async {
      await edit(tester, ['a', 'b']);
      expect(find.byTooltip(_drag), findsNothing);

      await hover(tester, 'b');

      expect(find.byTooltip(_drag), findsOneWidget);
      expect(find.byTooltip(_add), findsOneWidget);
      final handle = tester.getCenter(find.byTooltip(_drag));
      final line = tester.getRect(find.text('b', findRichText: true));
      expect(handle.dx, lessThan(line.left));
      expect(handle.dy, closeTo(line.center.dy, 12));
    },
  );

  testWidgets("⠿ clicked opens that block's menu", variant: desktop, (
    tester,
  ) async {
    final state = await edit(tester, ['a', 'b']);

    await hover(tester, 'b');
    await tester.tap(find.byTooltip(_drag));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Heading 1'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));

    expect(state.getNodeAtPath([0])!.type, 'paragraph');
    expect(state.getNodeAtPath([1])!.type, 'heading');
  });

  testWidgets(
    '+ adds a line below and asks what to insert there; Alt-click '
    'above',
    variant: desktop,
    (tester) async {
      final state = await edit(tester, ['a', 'b']);

      await hover(tester, 'a');
      await tester.tap(find.byTooltip(_add));
      await tester.pumpAndSettle();
      expect(find.text('Insert'), findsWidgets);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(texts(state), ['a', '', 'b']);

      await hover(tester, 'b');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.tap(find.byTooltip(_add));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(texts(state), ['a', '', '', 'b']);
    },
  );

  testWidgets(
    '⠿ dragged moves the block where it is dropped',
    variant: desktop,
    (
      tester,
    ) async {
      final state = await edit(tester, ['a', 'b', 'c']);

      await hover(tester, 'c');
      final from = tester.getCenter(find.byTooltip(_drag));
      final to =
          tester.getRect(find.text('a', findRichText: true)).topCenter +
          const Offset(0, 2);
      final drag = await tester.startGesture(
        from,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump(const Duration(milliseconds: 100));
      for (var step = 1; step <= 10; step++) {
        await drag.moveTo(Offset.lerp(from, to, step / 10)!);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await drag.up();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));

      expect(texts(state), ['c', 'a', 'b']);
    },
  );

  testWidgets('none on a phone', (tester) async {
    await edit(tester, ['a']);
    await tester.tap(find.text('a', findRichText: true));
    await tester.pumpAndSettle();

    expect(find.byTooltip(_drag), findsNothing);
  });
}
