import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// Content of one line of [runs], each a text and its marks.
RichContent line(List<(String, Map<String, Object?>)> runs) => RichContent({
  'document': {
    'type': 'page',
    'children': [
      {
        'type': 'paragraph',
        'data': {
          'delta': [
            for (final (text, marks) in runs)
              {'insert': text, if (marks.isNotEmpty) 'attributes': marks},
          ],
        },
      },
    ],
  },
});

/// The runs of [content]'s first line: each its text and its marks.
List<List<Object?>> runsOf(RichContent content) {
  final document = content.editorJson['document']! as Map<String, Object?>;
  final first = (document['children']! as List).first as Map;
  return [
    for (final op in (first['data']! as Map)['delta']! as List)
      run((op as Map)['insert']! as String, {
        ...?(op['attributes'] as Map<String, Object?>?),
      }),
  ];
}

/// A run of text with its marks, as [runsOf] gives it.
List<Object?> run(String text, [Map<String, Object?> marks = const {}]) => [
  text,
  marks,
];

void main() {
  /// What the system's clipboard holds, as the app's editors left it.
  String? systemClipboard;

  setUp(() {
    systemClipboard = null;
    EditorClipboard.clear();
  });

  /// Pumps an editor for each of [contents], one above the other, and gives
  /// back what each holds after every change, by index.
  Future<List<RichContent>> edit(
    WidgetTester tester,
    List<RichContent> contents,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => switch (call.method) {
        'Clipboard.setData' => () {
          systemClipboard = (call.arguments as Map)['text'] as String?;
          return null;
        }(),
        'Clipboard.getData' => {'text': systemClipboard},
        _ => null,
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final latest = [...contents];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: editorTestDelegates,
        home: Scaffold(
          body: Column(
            children: [
              for (final (index, content) in contents.indexed)
                SizedBox(
                  height: 200,
                  child: RichContentEditor(
                    initialContent: content,
                    onChanged: (content) => latest[index] = content,
                    formatBar: true,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    return latest;
  }

  EditorState editorAt(WidgetTester tester, int index) => tester
      .widget<AppFlowyEditor>(find.byType(AppFlowyEditor).at(index))
      .editorState;

  /// Focuses the editor [index] and selects [start] to [end] of its first
  /// line.
  Future<EditorState> select(
    WidgetTester tester,
    int index,
    int start,
    int end,
  ) async {
    await tester.tap(find.byType(AppFlowyEditor).at(index));
    await tester.pump(const Duration(seconds: 1));
    final editorState = editorAt(tester, index)
      ..selection = Selection.single(
        path: [0],
        startOffset: start,
        endOffset: end,
      );
    await tester.pump(const Duration(seconds: 1));
    return editorState;
  }

  Future<void> shortcut(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyDownEvent(shortcutModifier);
    await tester.sendKeyEvent(key);
    await tester.sendKeyUpEvent(shortcutModifier);
    await tester.pump(const Duration(seconds: 1));
  }

  group('links', () {
    testWidgets('the link button gives the selection the address typed, on '
        'the web without its scheme; Remove link takes it away', (
      tester,
    ) async {
      final latest = await edit(tester, [RichContent.plain('Tae Kim guide')]);

      await select(tester, 0, 0, 7);
      await tester.tap(find.byTooltip('Link'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'guidetojapanese.org');
      await tester.tap(find.text('Save'));
      await tester.pump(const Duration(seconds: 1));

      expect(runsOf(latest[0]), [
        run('Tae Kim', {'href': 'https://guidetojapanese.org'}),
        run(' guide'),
      ]);

      await select(tester, 0, 0, 7);
      await tester.tap(find.byTooltip('Link'));
      await tester.pumpAndSettle();
      expect(find.text('https://guidetojapanese.org'), findsOneWidget);
      await tester.tap(find.text('Remove link'));
      await tester.pump(const Duration(seconds: 1));

      // The same text, unmarked (the editor may leave it in two runs).
      expect(
        [for (final [text, _] in runsOf(latest[0])) text].join(),
        'Tae Kim guide',
      );
      expect(
        [for (final [_, marks] in runsOf(latest[0])) marks],
        everyElement(isEmpty),
      );
    });

    testWidgets('at a caret, asks for the text too and writes it linked', (
      tester,
    ) async {
      final latest = await edit(tester, [RichContent.plain('See: ')]);

      await select(tester, 0, 5, 5);
      await tester.tap(find.byTooltip('Link'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'the guide');
      await tester.enterText(
        find.byType(TextField).at(1),
        'mailto:tae@example.org',
      );
      await tester.tap(find.text('Save'));
      await tester.pump(const Duration(seconds: 1));

      expect(runsOf(latest[0]), [
        run('See: '),
        run('the guide', {'href': 'mailto:tae@example.org'}),
      ]);
    });

    testWidgets(
      'Ctrl+K asks for the link of the selection',
      (tester) async {
        await edit(tester, [RichContent.plain('Tae Kim guide')]);

        await select(tester, 0, 0, 7);
        await shortcut(tester, LogicalKeyboardKey.keyK);

        expect(find.widgetWithText(AlertDialog, 'Address'), findsOneWidget);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    test('an address without its scheme leads to the web; none is none', () {
      expect(linkAddress(' example.org/a '), 'https://example.org/a');
      expect(linkAddress('http://example.org'), 'http://example.org');
      expect(linkAddress('mailto:a@example.org'), 'mailto:a@example.org');
      expect(linkAddress('  '), isNull);
    });
  });

  group('copying and pasting', () {
    final formatted = line([
      ('学生', {rubyKey: 'がくせい'}),
      ('だ', {'bold': true}),
      ('。', {}),
    ]);

    testWidgets(
      'between the editors keeps every format, while the system clipboard '
      'holds what was copied',
      (tester) async {
        final latest = await edit(tester, [formatted, RichContent.empty()]);

        await select(tester, 0, 0, 4);
        await shortcut(tester, LogicalKeyboardKey.keyC);
        expect(systemClipboard, '学生だ。');

        await select(tester, 1, 0, 0);
        await shortcut(tester, LogicalKeyboardKey.keyV);

        expect(runsOf(latest[1]), runsOf(formatted));
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'pastes plain text once the system clipboard holds something else',
      (tester) async {
        final latest = await edit(tester, [formatted, RichContent.empty()]);

        await select(tester, 0, 0, 4);
        await shortcut(tester, LogicalKeyboardKey.keyC);
        // Copied in another app meanwhile.
        systemClipboard = 'from elsewhere';

        await select(tester, 1, 0, 0);
        await shortcut(tester, LogicalKeyboardKey.keyV);

        expect(runsOf(latest[1]), [run('from elsewhere')]);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'cutting takes the selection out, to paste with its formats',
      (tester) async {
        final latest = await edit(tester, [formatted, RichContent.empty()]);

        await select(tester, 0, 0, 3);
        await shortcut(tester, LogicalKeyboardKey.keyX);
        expect(runsOf(latest[0]), [run('。')]);

        await select(tester, 1, 0, 0);
        await shortcut(tester, LogicalKeyboardKey.keyV);
        expect(runsOf(latest[1]), [
          run('学生', {rubyKey: 'がくせい'}),
          run('だ', {'bold': true}),
        ]);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'on a phone, selected text shows a bar to copy it, with its formats',
      (tester) async {
        final latest = await edit(tester, [formatted, RichContent.empty()]);

        await select(tester, 0, 0, 4);
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Copy'), findsOneWidget);
        expect(find.text('Cut'), findsOneWidget);
        await tester.tap(find.text('Copy'));
        await tester.pump(const Duration(seconds: 1));
        expect(systemClipboard, '学生だ。');

        await select(tester, 1, 0, 0);
        await EditorClipboard.paste(editorAt(tester, 1));
        await tester.pump(const Duration(seconds: 1));
        expect(runsOf(latest[1]), runsOf(formatted));
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );
  });
}
