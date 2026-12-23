import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/math_view.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('katexCompatible', () {
    test('turns numbered environments into the aligned ones it sets', () {
      expect(
        katexCompatible(r'\begin{align*} a &= b \end{align*}'),
        r'\begin{aligned} a &= b \end{aligned}',
      );
      expect(
        katexCompatible(r'\begin{gather} a \\ b \end{gather}'),
        r'\begin{gathered} a \\ b \end{gathered}',
      );
      expect(
        katexCompatible(r'\begin{equation} E = mc^2 \end{equation}'),
        ' E = mc^2 ',
      );
    });

    test('leaves out labels, tags and comments, but not a percent sign', () {
      expect(
        katexCompatible('a = b \\label{eq:1}\\tag{2}\\nonumber % why\nc'),
        'a = b \nc',
      );
      expect(katexCompatible(r'50\% off'), r'50\% off');
    });
  });

  group('editing', () {
    late RichContent latest;

    Future<EditorState> edit(WidgetTester tester, RichContent content) async {
      latest = content;
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: halkyonTheme(Brightness.light),
          localizationsDelegates: appLocalizationsDelegates,
          home: Scaffold(
            body: SizedBox(
              height: 600,
              child: HalkyonContentEditor(
                initialContent: content,
                onChanged: (content) => latest = content,
                formatBar: true,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byType(AppFlowyEditor));
      await tester.pump(const Duration(seconds: 1));
      return tester
          .widget<AppFlowyEditor>(find.byType(AppFlowyEditor))
          .editorState;
    }

    Future<void> insertFormula(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Insert'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Formula'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Formula'));
      await tester.pumpAndSettle();
    }

    testWidgets('a formula is written on its own screen, previewed as typed, '
        'and goes in once saved', (tester) async {
      final editorState = await edit(tester, RichContent.empty());

      await insertFormula(tester);
      expect(find.text('The formula shows here'), findsOneWidget);
      await tester.enterText(find.byType(TextField), r'\frac{a}{b}');
      await tester.pump();
      expect(find.byType(MathView), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final block = editorState.document.root.children.first;
      expect(block.type, mathBlockType);
      expect(block.attributes[mathFormulaKey], r'\frac{a}{b}');
      expect(find.byType(MathView), findsOneWidget);
      expect(latest.plainText, r'\frac{a}{b}');
    });

    testWidgets('a formula left unsaved is not inserted', (tester) async {
      final editorState = await edit(tester, RichContent.empty());

      await insertFormula(tester);
      await tester.enterText(find.byType(TextField), 'x');
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(editorState.document.root.children.single.type, 'paragraph');
    });

    testWidgets('the snippet buttons put LaTeX in at the caret, around what '
        'is selected', (tester) async {
      await edit(tester, RichContent.empty());
      await insertFormula(tester);
      await tester.enterText(find.byType(TextField), 'a');
      final field = tester.widget<TextField>(find.byType(TextField));
      field.controller!.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 1,
      );
      await tester.pump();

      await tester.tap(find.byTooltip(r'\frac{a}{b}'));
      await tester.pump();

      expect(field.controller!.text, r'\frac{a}{}');
      expect(field.controller!.selection.baseOffset, r'\frac{a}{'.length);
    });

    testWidgets('a tap on a formula in the editor opens it to change', (
      tester,
    ) async {
      final editorState = await edit(
        tester,
        Document(
          root: pageNode(
            children: [
              Node(type: mathBlockType, attributes: {mathFormulaKey: 'x^2'}),
            ],
          ),
        ).toRichContent(),
      );

      await tester.tap(find.byTooltip('Edit formula'));
      await tester.pumpAndSettle();
      expect(find.text('x^2'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'x^3');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(
        editorState.document.root.children.first.attributes[mathFormulaKey],
        'x^3',
      );
    });

    testWidgets('Σ makes the selected text a formula within its line, shown '
        'as its source while written', (tester) async {
      final editorState = await edit(tester, RichContent.plain('So x^2 grows'));
      editorState.selection = Selection.single(
        path: [0],
        startOffset: 3,
        endOffset: 6,
      );
      await tester.pump(const Duration(seconds: 1));

      await tester.tap(find.byTooltip('Formula in the line'));
      await tester.pump(const Duration(seconds: 1));

      final delta = editorState.document.root.children.first.delta!;
      expect(delta.toJson(), [
        {'insert': 'So '},
        {
          'insert': 'x^2',
          'attributes': {inlineMathKey: true},
        },
        {'insert': ' grows'},
      ]);
      expect(find.byType(Math), findsNothing);
    });

    testWidgets('Σ at the caret writes a formula on its own screen and puts '
        'it in the line', (tester) async {
      final editorState = await edit(tester, RichContent.plain('Area: '));
      editorState.selection = Selection.collapsed(
        Position(path: [0], offset: 6),
      );
      await tester.pump(const Duration(seconds: 1));

      await tester.tap(find.byTooltip('Formula in the line'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), r'\pi r^2');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final delta = editorState.document.root.children.first.delta!;
      expect(delta.toJson(), [
        {'insert': 'Area: '},
        {
          'insert': r'\pi r^2',
          'attributes': {inlineMathKey: true},
        },
      ]);
    });
  });

  group('shown read-only', () {
    Future<void> show(WidgetTester tester, RichContent content) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: halkyonTheme(Brightness.light),
          localizationsDelegates: appLocalizationsDelegates,
          home: Scaffold(body: HalkyonContentView(content: content)),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('formulas are set, on their own lines and within lines', (
      tester,
    ) async {
      await show(
        tester,
        Document(
          root: pageNode(
            children: [
              Node(type: mathBlockType, attributes: {mathFormulaKey: 'x^2'}),
              paragraphNode(
                delta: Delta()
                  ..insert('so ')
                  ..insert(r'\pi', attributes: {inlineMathKey: true}),
              ),
            ],
          ),
        ).toRichContent(),
      );

      expect(find.byType(Math), findsNWidgets(2));
    });

    testWidgets("a formula that can't be read shows as its source", (
      tester,
    ) async {
      await show(
        tester,
        Document(
          root: pageNode(
            children: [
              Node(
                type: mathBlockType,
                attributes: {mathFormulaKey: r'\frac{a'},
              ),
            ],
          ),
        ).toRichContent(),
      );

      expect(find.text(r'\frac{a'), findsOneWidget);
    });
  });
}
