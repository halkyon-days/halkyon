import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

void main() {
  RichContent paragraph(String text) => RichContent({
    'document': {
      'type': 'page',
      'children': [
        {
          'type': 'paragraph',
          'data': {
            'delta': [
              {'insert': text},
            ],
          },
        },
      ],
    },
  });

  Future<void> show(WidgetTester tester, RichContent content) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: editorTestDelegates,
        home: Scaffold(
          body: ListView(children: [RichContentView(content: content)]),
        ),
      ),
    );
    // Flushes the editor's timers.
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets("draws the text in the device's reading typeface and spacing "
      "(Halkyon's ADR 0060)", (tester) async {
    await tester.pumpWidget(
      ReadingLookScope(
        look: const ReadingLook(
          typeface: ReadingTypeface.atkinsonHyperlegible,
          widerSpacing: true,
        ),
        child: MaterialApp(
          localizationsDelegates: editorTestDelegates,
          home: Scaffold(
            body: ListView(
              children: [RichContentView(content: paragraph('Read me'))],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    final style = editorStyleOf(
      tester.element(find.byType(RichContentView)),
    ).textStyleConfiguration.text;
    expect(style.fontFamily, 'packages/halkyone_ui/Atkinson Hyperlegible');
    expect(style.height, 1.5);
    expect(style.letterSpacing, greaterThan(0));
    final drawn = tester
        .widgetList<RichText>(find.byType(RichText))
        .where(
          (text) => text.text.toPlainText().contains('Read me'),
        );
    expect(drawn, isNotEmpty);
  });

  testWidgets('shows a table whose sizes are whole numbers, or missing, as '
      'JSON written elsewhere may hold them', (tester) async {
    Map<String, Object?> cell(int column, int row, Map<String, Object?> data) =>
        {
          'type': 'table/cell',
          'data': {'colPosition': column, 'rowPosition': row, ...data},
          'children': [
            {
              'type': 'paragraph',
              'data': {
                'delta': [
                  {'insert': '$column$row'},
                ],
              },
            },
          ],
        };
    for (final (table, cells) in [
      // As an archive from elsewhere brought it: whole numbers.
      (
        {
          'colsLen': 2,
          'rowsLen': 1,
          'colsHeight': 82,
          'colDefaultWidth': 160,
          'rowDefaultHeight': 40,
          'colMinimumWidth': 40,
        },
        {'width': 80, 'height': 40},
      ),
      // Without the editor's sizes.
      (<String, Object?>{'colsLen': 2, 'rowsLen': 1}, <String, Object?>{}),
    ]) {
      await show(
        tester,
        RichContent({
          'document': {
            'type': 'page',
            'children': [
              {
                'type': 'table',
                'data': table,
                'children': [cell(0, 0, cells), cell(1, 0, cells)],
              },
            ],
          },
        }),
      );

      expect(tester.takeException(), isNull);
      expect(find.textContaining('00', findRichText: true), findsOneWidget);
      expect(find.textContaining('10', findRichText: true), findsOneWidget);
    }
  });

  testWidgets('a row holding a cell of several lines grows to fit it, read '
      'only as in the editor', (tester) async {
    Map<String, Object?> cell(int row, String text) => {
      'type': 'table/cell',
      'data': {'colPosition': 0, 'rowPosition': row},
      'children': [
        {
          'type': 'paragraph',
          'data': {
            'delta': [
              {'insert': text},
            ],
          },
        },
      ],
    };
    await show(
      tester,
      RichContent({
        'document': {
          'type': 'page',
          'children': [
            {
              'type': 'table',
              'data': {'colsLen': 1, 'rowsLen': 2},
              'children': [cell(0, 'る\nう\nつ'), cell(1, 'す')],
            },
          ],
        },
      }),
    );
    await tester.pump();

    final cells = find.byType(TableCelBlockWidget);
    expect(
      tester.getSize(cells.at(0)).height,
      greaterThan(2 * tester.getSize(cells.at(1)).height),
    );
  });

  testWidgets('shows the content', (tester) async {
    await show(tester, paragraph('猫は動物です。'));

    expect(find.textContaining('猫は動物です。', findRichText: true), findsOneWidget);
  });

  testWidgets('shows new content when it changes', (tester) async {
    await show(tester, paragraph('猫'));
    await show(tester, paragraph('犬'));

    expect(find.textContaining('犬', findRichText: true), findsOneWidget);
    expect(find.textContaining('猫', findRichText: true), findsNothing);
  });

  testWidgets('is display only: a tap on its text goes to what surrounds it, '
      'and no keyboard opens', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: editorTestDelegates,
        home: Scaffold(
          body: ListView(
            children: [
              GestureDetector(
                onTap: () => tapped++,
                child: RichContentView(content: paragraph('猫は動物です。')),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.textContaining('猫', findRichText: true));
    await tester.pump(const Duration(seconds: 1));

    expect(tapped, 1);
    expect(tester.testTextInput.hasAnyClients, isFalse);
  }, variant: TargetPlatformVariant.all());

  group('asked to centre', () {
    Map<String, Object?> block(
      String type,
      String text, [
      Map<String, Object?> data = const {},
    ]) => {
      'type': type,
      'data': {
        ...data,
        'delta': [
          {'insert': text},
        ],
      },
    };

    Future<void> showCentred(
      WidgetTester tester,
      List<Map<String, Object?>> blocks,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: editorTestDelegates,
          home: Scaffold(
            body: ListView(
              children: [
                RichContentView(
                  content: RichContent({
                    'document': {'type': 'page', 'children': blocks},
                  }),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
    }

    double centreOf(WidgetTester tester, String text) =>
        tester.getCenter(find.text(text, findRichText: true)).dx;
    double leftOf(WidgetTester tester, String text) =>
        tester.getTopLeft(find.text(text, findRichText: true)).dx;

    testWidgets('centres paragraphs and headings', (tester) async {
      await showCentred(tester, [
        block('heading', 'Greetings', {'level': 2}),
        block('paragraph', 'hola'),
      ]);

      expect(centreOf(tester, 'Greetings'), moreOrLessEquals(200, epsilon: 1));
      expect(centreOf(tester, 'hola'), moreOrLessEquals(200, epsilon: 1));
    });

    testWidgets('leaves a list at the start: centred, its markers would '
        'drift apart', (tester) async {
      await showCentred(tester, [
        block('bulleted_list', 'hola'),
        block('bulleted_list', 'buenos días'),
      ]);

      expect(leftOf(tester, 'hola'), lessThan(60));
      expect(leftOf(tester, 'buenos días'), leftOf(tester, 'hola'));
    });

    testWidgets('keeps the alignment a paragraph was given in the editor', (
      tester,
    ) async {
      await showCentred(tester, [
        block('paragraph', 'hola', {'align': 'left'}),
      ]);

      expect(leftOf(tester, 'hola'), lessThan(40));
    });
  });

  testWidgets('selectable, part of its text is chosen with the mouse and '
      "copied with Ctrl+C, nothing in it changing (the developer's, 27 Nov "
      "2026: an assistant's answer)", (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: editorTestDelegates,
        home: Scaffold(
          body: ListView(
            children: [
              RichContentView(
                content: paragraph('Water boils at a hundred degrees'),
                selectable: true,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    final text = find.text(
      'Water boils at a hundred degrees',
      findRichText: true,
    );
    final rect = tester.getRect(text);
    final mouse = await tester.startGesture(
      rect.centerLeft + const Offset(1, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    for (var step = 1; step <= 10; step++) {
      await mouse.moveTo(
        rect.centerLeft + Offset(rect.width / 2 * step / 10, 0),
      );
      await tester.pump();
    }
    await mouse.up();
    await tester.pump(const Duration(seconds: 1));
    await tester.sendKeyDownEvent(shortcutModifier);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.sendKeyUpEvent(shortcutModifier);
    await tester.pump(const Duration(seconds: 1));

    expect(copied, 'Water boils at a');

    await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
    await tester.pump(const Duration(seconds: 1));
    expect(text, findsOneWidget, reason: 'typing changes nothing');
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
}
