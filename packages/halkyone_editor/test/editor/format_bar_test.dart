import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

void main() {
  late RichContent latest;

  /// Edits [text], or [content].
  Future<EditorState> edit(
    WidgetTester tester,
    String text, {
    RichContent? content,
  }) async {
    latest = content ?? RichContent.plain(text);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: editorTestDelegates,
        home: Scaffold(
          body: ListView(
            children: [
              SizedBox(
                height: 400,
                child: RichContentEditor(
                  initialContent: latest,
                  onChanged: (content) => latest = content,
                  formatBar: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    return tester
        .widget<AppFlowyEditor>(find.byType(AppFlowyEditor))
        .editorState;
  }

  /// Focuses the editor and selects [start] to [end] of its first line.
  Future<void> select(
    WidgetTester tester,
    EditorState editorState,
    int start,
    int end,
  ) async {
    await tester.tap(find.byType(AppFlowyEditor));
    await tester.pump(const Duration(seconds: 1));
    editorState.selection = Selection.single(
      path: [0],
      startOffset: start,
      endOffset: end,
    );
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> press(WidgetTester tester, String tooltip) async {
    await tester.tap(find.byTooltip(tooltip));
    await tester.pump(const Duration(seconds: 1));
  }

  /// The attributes of the first line's runs, in order.
  List<Map<String, Object?>?> runs() {
    final document = latest.editorJson['document']! as Map<String, Object?>;
    final first = (document['children']! as List).first as Map;
    return [
      for (final run in (first['data']! as Map)['delta']! as List)
        (run as Map)['attributes'] as Map<String, Object?>?,
    ];
  }

  testWidgets('shows while the editor has the focus, and only then', (
    tester,
  ) async {
    await edit(tester, 'Water is H2O');
    expect(find.byType(FormatBar), findsNothing);

    await tester.tap(find.byType(AppFlowyEditor));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(FormatBar), findsOneWidget);

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(FormatBar), findsNothing);
  });

  testWidgets("the block's button shows Notion's turn-into arrows, not a "
      'grip, which is for dragging', (tester) async {
    await edit(tester, 'Water is H2O');
    await tester.tap(find.byType(AppFlowyEditor));
    await tester.pump(const Duration(seconds: 1));

    final button = find.byTooltip('Turn into, move or duplicate');
    expect(
      find.descendant(of: button, matching: find.byIcon(LucideIcons.repeat)),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(FormatBar),
        matching: find.byIcon(LucideIcons.gripVertical),
      ),
      findsNothing,
    );
  });

  testWidgets('bold marks the selection, shows it, and keeps the editor '
      'focused', (tester) async {
    final editorState = await edit(tester, 'Water is H2O');
    await select(tester, editorState, 0, 5);

    await press(tester, 'Bold');

    expect(runs().first, {AppFlowyRichTextKeys.bold: true});
    expect(find.byType(FormatBar), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byTooltip('Bold'),
              matching: find.byType(IconButton),
            ),
          )
          .isSelected,
      isTrue,
    );
  });

  testWidgets('a subscript replaces a superscript on the same text', (
    tester,
  ) async {
    final editorState = await edit(tester, 'H2O');
    await select(tester, editorState, 1, 2);

    await press(tester, 'Superscript');
    expect(runs()[1], {superscriptKey: true});

    await press(tester, 'Subscript');
    expect(runs()[1], {subscriptKey: true});
  });

  testWidgets('centres the selected line', (tester) async {
    final editorState = await edit(tester, 'Water is H2O');
    await select(tester, editorState, 0, 5);

    await press(tester, 'Center');

    final document = latest.editorJson['document']! as Map<String, Object?>;
    final first = (document['children']! as List).first as Map;
    expect((first['data']! as Map)['align'], 'center');
  });

  testWidgets('read-only text shows a subscript raised by the font, '
      'smaller', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: editorTestDelegates,
        home: Scaffold(
          body: ListView(
            children: [
              RichContentView(
                content: RichContent({
                  'document': {
                    'type': 'page',
                    'children': [
                      {
                        'type': 'paragraph',
                        'data': {
                          'delta': [
                            {'insert': 'H'},
                            {
                              'insert': '2',
                              'attributes': {subscriptKey: true},
                            },
                            {'insert': 'O'},
                          ],
                        },
                      },
                    ],
                  },
                }),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    final spans = <TextSpan>[];
    for (final text in tester.widgetList<RichText>(find.byType(RichText))) {
      text.text.visitChildren((span) {
        if (span is TextSpan && span.text == '2') {
          spans.add(span);
        }
        return true;
      });
    }
    expect(spans, isNotEmpty);
    expect(
      spans.first.style?.fontFeatures,
      contains(const FontFeature.subscripts()),
    );
  });
}
