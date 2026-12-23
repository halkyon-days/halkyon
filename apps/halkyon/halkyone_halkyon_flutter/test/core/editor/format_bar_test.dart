import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/content_languages.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late RichContent latest;

  /// Edits [text], or [content], written in [language] where given.
  Future<EditorState> edit(
    WidgetTester tester,
    String text, {
    RichContent? content,
    String? language,
  }) async {
    latest = content ?? RichContent.plain(text);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: ContentLanguages(
          languages: (front: language, back: 'en'),
          child: Scaffold(
            body: ListView(
              children: [
                SizedBox(
                  height: 400,
                  child: HalkyonContentEditor(
                    initialContent: latest,
                    onChanged: (content) => latest = content,
                    formatBar: true,
                  ),
                ),
              ],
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

  testWidgets('text above is furigana in Japanese: it gives the selected '
      'text a reading, asked for, and takes it away again', (tester) async {
    final editorState = await edit(tester, '漢字を読む', language: 'ja');
    await select(tester, editorState, 0, 2);

    const furigana = 'Furigana (a reading above the text)';
    await tester.ensureVisible(find.byTooltip(furigana));
    // Furigana's own icon (the developer's, 17 Nov 2026).
    expect(
      find.descendant(
        of: find.byTooltip(furigana),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is HalkyonIcon && widget.icon == HalkyonIcons.furigana,
        ),
      ),
      findsOneWidget,
    );
    await press(tester, furigana);
    await tester.pumpAndSettle();
    expect(find.text('In kana, e.g. かんじ'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'かんじ');
    await tester.tap(find.text('Save'));
    await tester.pump(const Duration(seconds: 1));
    expect(runs(), [
      {rubyKey: 'かんじ'},
      null,
    ]);

    await select(tester, editorState, 0, 2);
    await press(tester, furigana);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'かんじ'), findsOneWidget);
    await tester.tap(find.text('Remove'));
    await tester.pump(const Duration(seconds: 1));
    expect(runs(), everyElement(isNull));
  });

  for (final (language, tooltip, icon) in [
    ('zh', 'Pinyin (above the characters)', HalkyonIcons.pinyin),
    ('zh-CN', 'Pinyin (above the characters)', HalkyonIcons.pinyin),
    ('zh-TW', 'Zhuyin (above the characters)', HalkyonIcons.zhuyin),
    ('zh-Hant-TW', 'Zhuyin (above the characters)', HalkyonIcons.zhuyin),
    ('ko', 'Hangul (a reading above the Hanja)', HalkyonIcons.hangul),
  ]) {
    testWidgets('in $language the button is named and drawn for its readings '
        "(the developer's, 17 Nov 2026)", (tester) async {
      final editorState = await edit(tester, '漢字', language: language);
      await select(tester, editorState, 0, 2);

      await tester.ensureVisible(find.byTooltip(tooltip));
      expect(
        find.descendant(
          of: find.byTooltip(tooltip),
          matching: find.byWidgetPredicate(
            (widget) => widget is HalkyonIcon && widget.icon == icon,
          ),
        ),
        findsOneWidget,
      );
    });
  }

  testWidgets('elsewhere it is text above; with the caret inside such text '
      'the button edits all of it', (tester) async {
    final editorState = await edit(
      tester,
      '',
      content: RichContent({
        'document': {
          'type': 'page',
          'children': [
            {
              'type': 'paragraph',
              'data': {
                'delta': [
                  {'insert': 'I '},
                  {
                    'insert': 'like',
                    'attributes': {rubyKey: 'mag'},
                  },
                  {
                    'insert': ' it',
                    'attributes': {rubyKey: 'mag', 'bold': true},
                  },
                ],
              },
            },
          ],
        },
      }),
    );
    await select(tester, editorState, 4, 4);

    const textAbove = 'Text above (a pronunciation, a translation)';
    await tester.ensureVisible(find.byTooltip(textAbove));
    expect(
      find.descendant(
        of: find.byTooltip(textAbove),
        matching: find.byIcon(LucideIcons.languages),
      ),
      findsOneWidget,
    );
    await press(tester, textAbove);
    await tester.pumpAndSettle();
    expect(find.text('e.g. a pronunciation or a translation'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'mag'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'mag es');
    await tester.tap(find.text('Save'));
    await tester.pump(const Duration(seconds: 1));
    expect(runs(), [
      null,
      {rubyKey: 'mag es'},
      {rubyKey: 'mag es', 'bold': true},
    ]);

    // A caret in text without any does nothing.
    await select(tester, editorState, 1, 1);
    await press(tester, textAbove);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });
}
