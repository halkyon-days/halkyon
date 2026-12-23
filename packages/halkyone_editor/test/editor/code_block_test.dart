import 'dart:async';
import 'dart:ui' as ui;

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// Content of code, and the paragraphs after it.
RichContent codeThen(
  String code, {
  String? language,
  List<String> paragraphs = const [],
}) => RichContent({
  'document': {
    'type': 'page',
    'children': [
      {
        'type': codeBlockType,
        'data': {
          codeLanguageKey: ?language,
          'delta': [
            {'insert': code},
          ],
        },
      },
      for (final text in paragraphs)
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

/// The top-level blocks of [content]: each its type, language and text.
List<(Object?, Object?, String)> blocksOf(RichContent content) {
  final document = content.editorJson['document']! as Map<String, Object?>;
  return [
    for (final block
        in (document['children']! as List).cast<Map<String, Object?>>())
      (
        block['type'],
        (block['data'] as Map?)?[codeLanguageKey],
        [
          for (final op in ((block['data'] as Map?)?['delta'] as List?) ?? [])
            (op as Map)['insert'],
        ].join(),
      ),
  ];
}

/// Code blocks: inserted, written on a screen of their own, shown and copied
/// (Halkyon's ADR 0062).
void main() {
  late RichContent latest;
  String? clipboard;

  setUp(() {
    clipboard = null;
    EditorClipboard.clear();
  });

  void holdClipboard(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => switch (call.method) {
        'Clipboard.setData' => () {
          clipboard = (call.arguments as Map)['text'] as String?;
          return null;
        }(),
        'Clipboard.getData' => {'text': clipboard},
        _ => null,
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  Future<EditorState> edit(
    WidgetTester tester,
    RichContent content, {
    Widget Function(Widget editor) around = _itself,
  }) async {
    holdClipboard(tester);
    latest = content;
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
                initialContent: content,
                onChanged: (content) => latest = content,
                formatBar: true,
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

  /// Taps into the editor, where no block is.
  Future<void> focus(WidgetTester tester) async {
    await tester.tapAt(
      tester.getBottomLeft(find.byType(AppFlowyEditor)) + const Offset(300, -9),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> chooseCode(WidgetTester tester) async {
    await focus(tester);
    await tester.tap(find.byTooltip('Insert'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Code block'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Code block'));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> show(WidgetTester tester, Widget child) async {
    holdClipboard(tester);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: editorTestDelegates,
        home: Scaffold(
          body: ListView(children: [child]),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  group('inserting', () {
    testWidgets('opens its screen and puts the code in once saved, with its '
        'language', (tester) async {
      await edit(tester, RichContent.empty());

      await chooseCode(tester);
      await tester.enterText(find.byType(TextField), 'main() {\n}\n\n');
      await tester.tap(find.text('Plain text'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Dart'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dart'));
      await tester.pumpAndSettle();
      // The sheet stays until closed, its choice made.
      if (find.text('Save').hitTestable().evaluate().isEmpty) {
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
      }
      await save(tester);

      // The blank lines at its end are left out.
      expect(blocksOf(latest).first, (codeBlockType, 'dart', 'main() {\n}'));
    });

    testWidgets('puts nothing in when left, asked first once something is '
        'written', (tester) async {
      await edit(tester, RichContent.plain('Water'));

      await chooseCode(tester);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      await chooseCode(tester);
      await tester.enterText(find.byType(TextField), 'main');
      await tester.pump();
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      expect(find.text('Discard the changes?'), findsOneWidget);
      await tester.tap(find.text('Keep writing'));
      await tester.pumpAndSettle();
      expect(find.text('main'), findsOneWidget);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));

      expect(blocksOf(latest), [('paragraph', null, 'Water')]);
    });

    testWidgets('puts nothing in when saved blank', (tester) async {
      await edit(tester, RichContent.plain('Water'));

      await chooseCode(tester);
      await tester.enterText(find.byType(TextField), '  \n ');
      await save(tester);

      expect(blocksOf(latest), [('paragraph', null, 'Water')]);
    });

    testWidgets('by three backticks and Enter, with the language behind '
        'them, in place of that line', (tester) async {
      final editorState = await edit(tester, RichContent.plain('```py'));
      await focus(tester);
      editorState.selection = Selection.collapsed(
        Position(path: const [0], offset: 5),
      );
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      if (find.byType(CloseButton).evaluate().isEmpty) {
        // Enter comes as text from a keyboard on screen.
        await editorState.insertNewLineOrFence(tester);
      }
      expect(find.text('Python'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'print(1)');
      await save(tester);

      expect(blocksOf(latest).first, (codeBlockType, 'python', 'print(1)'));
      expect(latest.plainText, isNot(contains('```')));
    });

    testWidgets('the line of backticks stays when the screen is left', (
      tester,
    ) async {
      final editorState = await edit(tester, RichContent.plain('```'));
      await focus(tester);
      editorState.selection = Selection.collapsed(
        Position(path: const [0], offset: 3),
      );
      await tester.pump();

      await editorState.insertNewLineOrFence(tester);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));

      expect(blocksOf(latest), [('paragraph', null, '```')]);
    });

    testWidgets('backticks within a line, or of a heading, open nothing', (
      tester,
    ) async {
      final editorState = await edit(tester, RichContent.plain('a ```'));
      await focus(tester);
      editorState.selection = Selection.collapsed(
        Position(path: const [0], offset: 5),
      );
      await tester.pump();

      await editorState.insertNewLineOrFence(tester);

      expect(find.byType(CloseButton), findsNothing);
    });
  });

  group("the language of new code blocks where they're written (Halkyon's "
      "ADR 0062, D10, the developer's, 3 Dec 2026)", () {
    late List<String?> chosen;
    setUp(() => chosen = []);
    Widget Function(Widget) inGo({String? language = 'go'}) =>
        (editor) => CodeDefaults(
          language: language,
          onChosen: chosen.add,
          child: editor,
        );

    Future<void> choose(WidgetTester tester, String name) async {
      await tester.tap(find.byIcon(LucideIcons.chevronDown));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(name).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(name).last);
      await tester.pumpAndSettle();
      if (find.text('Save').hitTestable().evaluate().isEmpty) {
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
      }
    }

    testWidgets('a new block starts in it', (tester) async {
      await edit(tester, RichContent.empty(), around: inGo());

      await chooseCode(tester);
      expect(find.text('Go'), findsOneWidget);
      expect(find.textContaining('for new code blocks'), findsNothing);
      await tester.enterText(find.byType(TextField), 'func main() {}');
      await save(tester);

      expect(blocksOf(latest).first, (codeBlockType, 'go', 'func main() {}'));
      expect(chosen, isEmpty);
    });

    for (final (fence, language) in [('```', 'go'), ('```sh', 'bash')]) {
      testWidgets(
        '$fence and Enter start in ${language == 'go' ? 'it' : 'the '
                  'language behind them'}',
        (tester) async {
          final editorState = await edit(
            tester,
            RichContent.plain(fence),
            around: inGo(),
          );
          await focus(tester);
          editorState.selection = Selection.collapsed(
            Position(path: const [0], offset: fence.length),
          );
          await tester.pump();
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();
          if (find.byType(CloseButton).evaluate().isEmpty) {
            await editorState.insertNewLineOrFence(tester);
          }
          await tester.enterText(find.byType(TextField), 'ls');
          await save(tester);

          expect(blocksOf(latest).first, (codeBlockType, language, 'ls'));
        },
      );
    }

    testWidgets('another language chosen offers to take its place, which '
        'is kept once taken', (tester) async {
      await edit(tester, RichContent.empty(), around: inGo());

      await chooseCode(tester);
      await choose(tester, 'Bash');
      await tester.tap(find.text('Use Bash for new code blocks here'));
      await tester.pumpAndSettle();

      expect(chosen, ['bash']);
      expect(find.textContaining('for new code blocks'), findsNothing);
    });

    testWidgets('with none chosen yet, a block starts in plain text and '
        'offers the language it is given', (tester) async {
      await edit(tester, RichContent.empty(), around: inGo(language: null));

      await chooseCode(tester);
      expect(find.text('Plain text'), findsOneWidget);
      expect(find.textContaining('for new code blocks'), findsNothing);
      await choose(tester, 'Go');

      expect(
        find.text('Use Go for new code blocks here'),
        findsOneWidget,
      );
    });

    testWidgets('where none can be kept, nothing is offered', (tester) async {
      await edit(tester, RichContent.empty());

      await chooseCode(tester);
      await choose(tester, 'Go');

      expect(find.textContaining('for new code blocks'), findsNothing);
    });
  });

  group("Ctrl+S lays the code out in its language, then saves (Halkyon's ADR "
      "0062, D11, the developer's, 3 Dec 2026)", () {
    // A formatter of the test's own: upper case, refusing a `!`.
    Future<String> shout(String code) async => code.contains('!')
        ? throw const CodeFormatException('1:3: not here')
        : code.toUpperCase();
    Widget formatting(Widget editor) =>
        CodeFormatters(byLanguage: {'go': shout}, child: editor);

    Future<void> open(
      WidgetTester tester,
      String code,
      String? language,
    ) async {
      await edit(
        tester,
        codeThen(code, language: language, paragraphs: ['after']),
        around: formatting,
      );
      await tester.tap(find.text(code, findRichText: true));
      await tester.pumpAndSettle();
    }

    Future<void> ctrlS(WidgetTester tester) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('in a language it can lay out', (tester) async {
      await open(tester, 'x := 1', 'go');
      await tester.enterText(find.byType(TextField), 'y := 2');

      await ctrlS(tester);

      expect(find.byType(TextField), findsNothing);
      expect(blocksOf(latest).first, (codeBlockType, 'go', 'Y := 2'));
    });

    testWidgets('in another, saves it as it is', (tester) async {
      await open(tester, 'x = 1', 'python');
      await tester.enterText(find.byType(TextField), 'y = 2');

      await ctrlS(tester);

      expect(blocksOf(latest).first, (codeBlockType, 'python', 'y = 2'));
    });

    testWidgets("code that doesn't parse stays, saying where; Save keeps it "
        'as it is', (tester) async {
      await open(tester, 'x := 1', 'go');
      await tester.enterText(find.byType(TextField), 'x := !');

      await ctrlS(tester);

      expect(find.byType(TextField), findsOneWidget);
      expect(find.textContaining('1:3: not here'), findsOneWidget);
      await save(tester);
      expect(blocksOf(latest).first, (codeBlockType, 'go', 'x := !'));
    });

    testWidgets('Format lays it out without saving, for keyboards without '
        'Ctrl', (tester) async {
      await open(tester, 'x := 1', 'go');

      await tester.tap(find.byTooltip('Format (Ctrl+S saves too)'));
      await tester.pumpAndSettle();

      expect(find.text('X := 1', findRichText: true), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('Format shows only for a language it can lay out', (
      tester,
    ) async {
      await open(tester, 'x = 1', 'python');

      expect(find.byTooltip('Format (Ctrl+S saves too)'), findsNothing);
    });
  });

  group('its screen', () {
    Future<TextField> open(WidgetTester tester, String code) async {
      await edit(tester, codeThen(code, paragraphs: ['after']));
      await tester.tap(find.text(code, findRichText: true));
      await tester.pumpAndSettle();
      return tester.widget<TextField>(find.byType(TextField));
    }

    testWidgets("is opened by a tap on the block, and saves what's changed", (
      tester,
    ) async {
      await open(tester, 'one');
      await tester.enterText(find.byType(TextField), 'two');
      await save(tester);

      expect(blocksOf(latest), [
        (codeBlockType, null, 'two'),
        ('paragraph', null, 'after'),
      ]);
    });

    testWidgets('keeps out what keyboards do to words, and is set in the '
        'monospaced font', (tester) async {
      final field = await open(tester, 'one');

      expect(field.autocorrect, isFalse);
      expect(field.enableSuggestions, isFalse);
      expect(field.smartDashesType, SmartDashesType.disabled);
      expect(field.smartQuotesType, SmartQuotesType.disabled);
      expect(field.textCapitalization, TextCapitalization.none);
      expect(field.style?.fontFamily, appMonoFontFamily);
    });

    testWidgets('a new line starts as far in as the one before', (
      tester,
    ) async {
      final field = await open(tester, '  one');
      final controller = field.controller!
        ..selection = const TextSelection.collapsed(offset: 5);
      await tester.pump();
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '  one\n',
          selection: TextSelection.collapsed(offset: 6),
        ),
      );
      await tester.pump();

      expect(controller.text, '  one\n  ');
      expect(controller.selection.baseOffset, 8);
    });

    testWidgets('Tab moves the line or the lines chosen further in, Shift '
        'and Tab back out; Escape leaves the field', (tester) async {
      final field = await open(tester, 'one\ntwo');
      final controller = field.controller!
        ..selection = const TextSelection(baseOffset: 1, extentOffset: 5);
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(controller.text, '  one\n  two');

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
      expect(controller.text, 'one\ntwo');

      controller.selection = const TextSelection.collapsed(offset: 3);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(controller.text, 'one  \ntwo');

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(field.focusNode!.hasFocus, isFalse);
    });

    testWidgets('its buttons move lines in and out, for keyboards without '
        'Tab', (tester) async {
      final field = await open(tester, 'one\ntwo');
      field.controller!.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 7,
      );
      await tester.pump();

      await tester.tap(find.byTooltip('Indent'));
      await tester.pump();
      expect(field.controller!.text, '  one\n  two');
      await tester.tap(find.byTooltip('Outdent'));
      await tester.pump();
      expect(field.controller!.text, 'one\ntwo');
    });

    Future<TextEditingController> write(
      WidgetTester tester,
      String code, {
      String? language,
      List<String> paragraphs = const ['after'],
    }) async {
      await edit(
        tester,
        codeThen(code, language: language, paragraphs: paragraphs),
      );
      // By its first line: a long one's middle is out of view.
      await tester.tapAt(
        tester.getTopLeft(find.text(code, findRichText: true)) +
            const Offset(4, 8),
      );
      await tester.pumpAndSettle();
      return tester.widget<TextField>(find.byType(TextField)).controller!;
    }

    Future<void> key(
      WidgetTester tester,
      TextEditingController controller,
      String typed,
    ) async {
      final value = controller.value;
      tester.testTextInput.updateEditingValue(
        value
            .replaced(value.selection, typed)
            .copyWith(
              selection: TextSelection.collapsed(
                offset: value.selection.start + typed.length,
              ),
            ),
      );
      await tester.pump();
    }

    testWidgets('opens at the beginning of the code, not scrolled to its '
        'end', (tester) async {
      final controller = await write(tester, 'a\n${'x' * 400}');

      expect(controller.selection, const TextSelection.collapsed(offset: 0));
      expect(
        tester
            .renderObject<RenderBox>(find.byType(EditableText))
            .localToGlobal(Offset.zero)
            .dx,
        greaterThanOrEqualTo(0),
      );
    });

    testWidgets('closes brackets and quotes, types over them, and indents '
        'what they hold', (tester) async {
      final controller = await write(tester, 'f', language: 'dart');
      controller.selection = const TextSelection.collapsed(offset: 1);
      await tester.pump();

      await key(tester, controller, '(');
      expect(controller.text, 'f()');
      await key(tester, controller, ')');
      expect(controller.text, 'f()');
      expect(controller.selection.baseOffset, 3);
      await key(tester, controller, ' ');
      await key(tester, controller, '{');
      await key(tester, controller, '\n');
      expect(controller.text, 'f() {\n  \n}');
      expect(controller.selection.baseOffset, 8);
    });

    testWidgets('a bracket put in is left behind once the caret is elsewhere', (
      tester,
    ) async {
      final controller = await write(tester, 'f\ng', language: 'dart');
      controller.selection = const TextSelection.collapsed(offset: 1);
      await tester.pump();
      await key(tester, controller, '(');
      controller
        ..selection = const TextSelection.collapsed(offset: 0)
        ..selection = const TextSelection.collapsed(offset: 2);
      await tester.pump();

      await key(tester, controller, ')');

      expect(controller.text, 'f())\ng');
    });

    testWidgets('colours the code, anew once typing pauses', (tester) async {
      final controller = await write(tester, 'final a = 1;', language: 'dart');
      TextStyle? styleOf(String text) {
        TextStyle? found;
        tester
            .state<EditableTextState>(find.byType(EditableText))
            .renderEditable
            .text!
            .visitChildren((span) {
              if (span is TextSpan && span.text == text) {
                found = span.style;
              }
              return true;
            });
        return found;
      }

      final keyword = styleOf('final')?.color;
      expect(keyword, isNotNull);
      expect(styleOf('1')?.color, isNot(keyword));

      controller.value = const TextEditingValue(
        text: 'final a = 1; return',
        selection: TextSelection.collapsed(offset: 19),
      );
      await tester.pump();
      expect(styleOf('final')?.color, keyword);
      expect(styleOf('return'), isNull);
      await tester.pump(const Duration(milliseconds: 300));
      expect(styleOf('return')?.color, keyword);
    });

    testWidgets('numbers its lines beside them, also scrolled and with '
        'characters of other fonts', (tester) async {
      final controller = await write(
        tester,
        '漢字 = 1;\n${'a;\n' * 80}b',
        language: 'dart',
      );
      final numbers = find.text(
        [for (var line = 1; line <= 82; line++) '$line'].join('\n'),
      );
      expect(numbers, findsOneWidget);
      for (final offset in [3, 200]) {
        controller.selection = TextSelection.collapsed(offset: offset);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        final editable = tester.state<EditableTextState>(
          find.byType(EditableText),
        );
        final caret = editable.renderEditable.localToGlobal(
          editable.renderEditable
              .getLocalRectForCaret(TextPosition(offset: offset))
              .center,
        );
        final line = '\n'
            .allMatches(controller.text.substring(0, offset))
            .length;
        final height = tester.getSize(numbers).height / 82;
        expect(
          caret.dy,
          closeTo(tester.getTopLeft(numbers).dy + (line + 0.5) * height, 1.5),
          reason: 'line $line',
        );
        // The line of the caret is marked.
        final mark = tester.getRect(find.byKey(const ValueKey('code line')));
        expect(mark.center.dy, closeTo(caret.dy, 1.5));
      }
    });

    testWidgets('Ctrl and / comments lines out, Alt and an arrow moves '
        'them', (tester) async {
      final controller = await write(tester, 'a\nb', language: 'python');
      controller.selection = const TextSelection.collapsed(offset: 2);
      await tester.pump();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.slash);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
      expect(controller.text, 'a\n# b');

      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(controller.text, '# b\na');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pump();
      expect(controller.text, 'a\n# b');
    });

    testWidgets('on a phone a row of keys types what its keyboard hides', (
      tester,
    ) async {
      final controller = await write(tester, 'f', language: 'dart');
      controller.selection = const TextSelection.collapsed(offset: 1);
      await tester.pump();

      await tester.tap(find.widgetWithText(TextButton, '{'));
      await tester.pump();
      await tester.tap(find.widgetWithText(TextButton, '='));
      await tester.pump();

      expect(controller.text, 'f{=}');
      expect(
        tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
        isTrue,
      );
      for (final key in ['}', '[', ']', '(', ')', ';', '<', '>']) {
        expect(find.widgetWithText(TextButton, key), findsOneWidget);
      }
    });

    testWidgets(
      'a computer, whose keyboard has them, has no such row',
      (tester) async {
        await write(tester, 'f', language: 'dart');

        expect(find.widgetWithText(TextButton, '{'), findsNothing);
      },
      variant: TargetPlatformVariant.desktop(),
    );

    testWidgets('fits a narrow phone at twice the text size', (tester) async {
      await write(tester, 'final a = 1;', language: 'dart');
      tester.view.physicalSize = const Size(320, 500);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('keeps a language it does not list', (tester) async {
      await edit(tester, codeThen('+.', language: 'brainfuck'));
      await tester.tap(find.text('+.', findRichText: true));
      await tester.pumpAndSettle();
      expect(find.text('brainfuck'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '+-.');
      await save(tester);

      expect(blocksOf(latest).first, (codeBlockType, 'brainfuck', '+-.'));
    });
  });

  group('in the editor', () {
    testWidgets('Backspace at the start of the line below joins nothing to '
        'it', (tester) async {
      final editorState = await edit(
        tester,
        codeThen('one', paragraphs: ['after']),
      );
      await focus(tester);
      editorState.selection = Selection.collapsed(
        Position(path: const [1]),
      );
      await tester.pump();

      backspaceCommand.execute(editorState);
      await tester.pump(const Duration(seconds: 1));

      expect(blocksOf(latest), [
        (codeBlockType, null, 'one'),
        ('paragraph', null, 'after'),
      ]);
    });

    testWidgets('is copied with the text around it, for other apps too', (
      tester,
    ) async {
      final editorState = await edit(
        tester,
        codeThen('one\ntwo', paragraphs: ['after']),
      );
      editorState.selection = Selection(
        start: Position(path: const [0]),
        end: Position(path: const [1], offset: 5),
      );

      expect(EditorClipboard.copy(editorState), isTrue);
      expect(clipboard, 'one\ntwo\nafter');

      editorState.selection = Selection.single(
        path: const [0],
        startOffset: 0,
        endOffset: 1,
      );
      expect(EditorClipboard.copy(editorState), isTrue);
      expect(clipboard, 'one\ntwo');
      editorState.selection = Selection.collapsed(
        Position(path: const [1], offset: 5),
      );
      await EditorClipboard.paste(editorState);
      await tester.pump(const Duration(seconds: 1));
      expect(
        blocksOf(latest).last,
        (codeBlockType, null, 'one\ntwo'),
      );
    });

    testWidgets('the format bar marks code within a line', (tester) async {
      final editorState = await edit(tester, RichContent.plain('run main'));
      await focus(tester);
      editorState.selection = Selection.single(
        path: const [0],
        startOffset: 4,
        endOffset: 8,
      );
      await tester.pump(const Duration(seconds: 1));

      await tester.ensureVisible(find.byTooltip('Code'));
      await tester.pump();
      await tester.tap(find.byTooltip('Code'));
      await tester.pump(const Duration(seconds: 1));

      final document = latest.editorJson['document']! as Map<String, Object?>;
      final line = (document['children']! as List).first as Map;
      expect((line['data'] as Map)['delta'], [
        {'insert': 'run '},
        {
          'insert': 'main',
          'attributes': {'code': true},
        },
      ]);
    });
  });

  group('its box', () {
    final page = GlobalKey();
    const ground = Color(0xff123456);

    /// The colour of the page at [at].
    Future<Color> colourAt(WidgetTester tester, Offset at) async {
      final boundary =
          page.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      return (await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = (await image.toByteData(
          format: ui.ImageByteFormat.rawStraightRgba,
        ))!;
        final pixel = (at.dy.round() * image.width + at.dx.round()) * 4;
        image.dispose();
        return Color.fromARGB(
          bytes.getUint8(pixel + 3),
          bytes.getUint8(pixel),
          bytes.getUint8(pixel + 1),
          bytes.getUint8(pixel + 2),
        );
      }))!;
    }

    Future<void> showOnPage(WidgetTester tester, Widget child) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepaintBoundary(
          key: page,
          child: MaterialApp(
            localizationsDelegates: editorTestDelegates,
            home: Scaffold(
              backgroundColor: ground,
              body: Padding(
                padding: const EdgeInsets.only(top: 200, bottom: 200),
                child: child,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('stays within the editor as it scrolls', (tester) async {
      await showOnPage(
        tester,
        RichContentEditor(
          initialContent: codeThen('line\n' * 40, paragraphs: ['after']),
          onChanged: (_) {},
        ),
      );
      // Below the editor, where the box is longer than it.
      expect(await colourAt(tester, const Offset(600, 410)), ground);
      expect(await colourAt(tester, const Offset(600, 390)), isNot(ground));

      await tester.dragFrom(const Offset(600, 300), const Offset(0, -200));
      await tester.pump(const Duration(seconds: 1));

      expect(await colourAt(tester, const Offset(600, 190)), ground);
      expect(await colourAt(tester, const Offset(600, 210)), isNot(ground));
    });

    testWidgets('fades with a preview it is shown in', (tester) async {
      await showOnPage(
        tester,
        ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) => const LinearGradient(
            colors: [Color(0x00000000), Color(0x00000000)],
          ).createShader(bounds),
          child: RichContentView(content: codeThen('line\nline')),
        ),
      );

      expect(await colourAt(tester, const Offset(600, 220)), ground);
    });

    testWidgets('shows that it is selected', (tester) async {
      await showOnPage(
        tester,
        RichContentEditor(
          initialContent: codeThen('line\nline', paragraphs: ['after']),
          onChanged: (_) {},
        ),
      );
      final before = await colourAt(tester, const Offset(600, 230));

      final editorState = tester
          .widget<AppFlowyEditor>(find.byType(AppFlowyEditor))
          .editorState;
      // It completes with the next frame.
      unawaited(
        editorState.updateSelectionWithReason(
          Selection.single(path: const [0], startOffset: 0, endOffset: 1),
          customSelectionType: SelectionType.block,
        ),
      );
      // Its rectangle is measured after one frame, and shown in the next.
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(await colourAt(tester, const Offset(600, 230)), isNot(before));
    });
  });

  group('shown', () {
    testWidgets('keeps its lines whole, scrolls sideways within its box and '
        'says its language', (tester) async {
      final long = 'x' * 400;
      await show(
        tester,
        RichContentView(content: codeThen('$long\ny', language: 'cpp')),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('C++'), findsOneWidget);
      final text = find.text('$long\ny');
      final before = tester.getTopLeft(text).dx;
      expect(tester.getSize(text).width, greaterThan(800));
      await tester.dragFrom(
        tester.getTopLeft(text) + const Offset(200, 10),
        const Offset(-100, 0),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getTopLeft(text).dx, lessThan(before));
    });

    testWidgets('has the colours of its language, and no line numbers', (
      tester,
    ) async {
      await show(
        tester,
        RichContentView(content: codeThen('final a = 1;', language: 'dart')),
      );

      final text = tester.widget<Text>(find.text('final a = 1;'));
      final pieces = (text.textSpan! as TextSpan).children!.cast<TextSpan>();
      expect(pieces.first.text, 'final');
      expect(pieces.first.style?.color, isNotNull);
      expect(find.text('1'), findsNothing);
    });

    testWidgets('Copy copies the code alone', (tester) async {
      await show(
        tester,
        RichContentView(content: codeThen('a\n  b', paragraphs: ['after'])),
      );

      await tester.tap(find.byTooltip('Copy code'));
      await tester.pump();

      expect(clipboard, 'a\n  b');
      expect(find.text('Copied'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('a tap on it goes to what surrounds it', (tester) async {
      var tapped = false;
      await show(
        tester,
        InkWell(
          onTap: () => tapped = true,
          child: RichContentView(content: codeThen('one')),
        ),
      );

      await tester.tap(find.text('one'));
      await tester.pump(const Duration(seconds: 1));

      expect(tapped, isTrue);
    });

    testWidgets('is read in its own font, whatever typeface is chosen for '
        'reading, and says what it is', (tester) async {
      final semantics = tester.ensureSemantics();
      await show(
        tester,
        ReadingLookScope(
          look: const ReadingLook(
            typeface: ReadingTypeface.openDyslexic,
            widerSpacing: true,
          ),
          child: RichContentView(content: codeThen('one', language: 'dart')),
        ),
      );

      final style = tester.widget<Text>(find.text('one')).style!;
      expect(style.fontFamily, appMonoFontFamily);
      expect(style.letterSpacing ?? 0, 0);
      expect(style.wordSpacing ?? 0, 0);
      expect(
        find.bySemanticsLabel(RegExp('^Code, Dart')),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('within a list that asks for its height, at twice the text '
        'size, nothing overflows', (tester) async {
      await show(
        tester,
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 600),
            textScaler: TextScaler.linear(2),
          ),
          child: SizedBox(
            width: 320,
            child: RichContentView(
              content: codeThen('final x = 1;\n' * 5, language: 'javascript'),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });
}

extension on EditorState {
  /// Enter as the editor takes it, from any keyboard.
  Future<void> insertNewLineOrFence(WidgetTester tester) async {
    final editor = tester.widget<AppFlowyEditor>(find.byType(AppFlowyEditor));
    for (final event in editor.characterShortcutEvents) {
      if (event.character == '\n' && await event.handler(this)) {
        break;
      }
    }
    await tester.pumpAndSettle();
  }
}

Widget _itself(Widget editor) => editor;
