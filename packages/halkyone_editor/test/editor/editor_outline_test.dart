import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// An editor filling a page of its own (Halkyon's developer's, 19 Dec 2026,
/// as Notion's): room either side of the text for the handles and the
/// outline of its headings, which a pointer opens into their names.
void main() {
  final desktop = TargetPlatformVariant.only(TargetPlatform.linux);

  Map<String, Object?> block(String type, String text, [int? level]) => {
    'type': type,
    'data': {
      'level': ?level,
      'delta': [
        {'insert': text},
      ],
    },
  };

  /// A page of [blocks], each a type, its text and a heading's level.
  Future<EditorState> page(
    WidgetTester tester,
    List<Map<String, Object?>> blocks, {
    bool asPage = true,
  }) async {
    tester.view.physicalSize = const Size(1000, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: editorTestDelegates,
        home: Scaffold(
          body: SizedBox(
            height: 600,
            child: RichContentEditor(
              initialContent: RichContent({
                'document': {'type': 'page', 'children': blocks},
              }),
              onChanged: (_) {},
              page: asPage,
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

  /// Notes, a heading of each level and a long section before the last.
  final notes = [
    block('heading', 'Kana', 1),
    block('paragraph', 'Hiragana first'),
    block('heading', 'Hiragana', 2),
    block('heading', 'Dakuten', 3),
    for (var i = 0; i < 40; i++) block('paragraph', 'Line $i'),
    block('heading', 'Kanji', 1),
    block('paragraph', 'Last'),
  ];

  Finder dashes() => find.descendant(
    of: find.byType(EditorOutline),
    matching: find.byKey(const ValueKey('dash')),
  );

  testWidgets(
    "its text stands clear of the editor's start, the handles beside it",
    variant: desktop,
    (tester) async {
      await page(tester, [block('paragraph', 'Some text')]);

      final editor = tester.getRect(find.byType(AppFlowyEditor));
      final text = tester.getRect(find.text('Some text', findRichText: true));
      expect(text.left - editor.left, greaterThanOrEqualTo(48));

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(text.center);
      await tester.pumpAndSettle();
      final handles = tester.getRect(find.byIcon(LucideIcons.plus));
      expect(handles.left, greaterThanOrEqualTo(editor.left));
      expect(handles.right, lessThanOrEqualTo(text.left));
    },
  );

  testWidgets(
    'its headings are dashes at its end, shorter the lower their level, '
    'the one read now marked',
    variant: desktop,
    (tester) async {
      await page(tester, notes);

      expect(dashes(), findsNWidgets(4));
      final widths = [
        for (final dash in dashes().evaluate())
          tester.getSize(find.byWidget(dash.widget)).width,
      ];
      expect(widths[0], greaterThan(widths[1]));
      expect(widths[1], greaterThan(widths[2]));
      expect(widths[3], widths[0]);
      final editor = tester.getRect(find.byType(AppFlowyEditor));
      expect(
        tester.getRect(find.byType(EditorOutline)).right,
        greaterThan(editor.right - 48),
      );
      final text = tester.getRect(find.text('Kana', findRichText: true));
      expect(
        tester.getRect(find.byType(EditorOutline)).left,
        greaterThan(text.right),
      );
      expect(
        tester.widget<EditorOutline>(find.byType(EditorOutline)).current,
        0,
      );
    },
  );

  testWidgets(
    "under the pointer it lists the headings' names, and a click goes to one",
    variant: desktop,
    (tester) async {
      await page(tester, notes);
      expect(find.text('Kanji', findRichText: true), findsNothing);
      expect(find.text('Hiragana'), findsNothing);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(dashes().first));
      await tester.pumpAndSettle();
      for (final name in ['Kana', 'Hiragana', 'Dakuten', 'Kanji']) {
        expect(find.text(name), findsOneWidget);
      }
      // Indented by level.
      expect(
        tester.getRect(find.text('Dakuten')).left,
        greaterThan(tester.getRect(find.text('Hiragana')).left),
      );

      await tester.tap(find.text('Kanji'));
      await tester.pumpAndSettle();
      expect(find.text('Kanji', findRichText: true), findsWidgets);
      expect(
        tester.widget<EditorOutline>(find.byType(EditorOutline)).current,
        3,
      );

      // Away from it, the dashes again.
      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      expect(find.text('Hiragana'), findsNothing);
      expect(dashes(), findsNWidgets(4));
    },
  );

  testWidgets(
    'none with a single heading, nor in an editor not filling a page',
    variant: desktop,
    (tester) async {
      await page(tester, [
        block('heading', 'Kana', 1),
        block('paragraph', 'Hiragana first'),
      ]);
      expect(find.byType(EditorOutline), findsNothing);

      await page(tester, notes, asPage: false);
      expect(find.byType(EditorOutline), findsNothing);
      final editor = tester.getRect(find.byType(AppFlowyEditor));
      expect(
        tester.getRect(find.text('Hiragana first', findRichText: true)).left,
        editor.left,
      );
    },
  );

  testWidgets('none on a phone, whose text keeps its width', (tester) async {
    await page(tester, notes);

    expect(find.byType(EditorOutline), findsNothing);
    final editor = tester.getRect(find.byType(AppFlowyEditor));
    expect(
      tester.getRect(find.text('Hiragana first', findRichText: true)).left,
      editor.left,
    );
  });

  test('the heading read now: the last at or above the first block in '
      'view; scrolled to the end, the last in view', () {
    final headings = <OutlineHeading>[
      (level: 1, text: 'A', index: 0),
      (level: 2, text: 'B', index: 3),
      (level: 1, text: 'C', index: 8),
    ];
    int current(int first, int last) =>
        currentHeading(headings, first: first, last: last, count: 10);

    expect(current(0, 9), 0, reason: 'all of it in view');
    expect(current(0, 5), 0);
    expect(current(4, 7), 1);
    expect(current(5, 9), 2, reason: 'scrolled to the end');
  });
}
