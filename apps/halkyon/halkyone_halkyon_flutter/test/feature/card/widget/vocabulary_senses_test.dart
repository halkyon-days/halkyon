import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_theme.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/vocabulary_senses.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // 家: "house; home", a noun, also a suffix; "one's house", a noun.
  const senses = [
    VocabularySense(glosses: ['house', 'home'], pos: ['n', 'n-suf']),
    VocabularySense(glosses: ["one's house"], pos: ['n']),
  ];

  Future<ThemeData> show(WidgetTester tester, Widget child) async {
    final theme = halkyonTheme(Brightness.light);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        localizationsDelegates: appLocalizationsDelegates,
        home: Scaffold(body: child),
      ),
    );
    return theme;
  }

  testWidgets("each sense's grammar notes follow its glosses, small, grey "
      'and slanted, their meaning on hover; several numbered', (
    tester,
  ) async {
    final theme = await show(
      tester,
      const VocabularySensesView(
        senses: senses,
        style: TextStyle(fontSize: 16),
      ),
    );

    expect(find.text('1.'), findsOneWidget);
    expect(
      find.textContaining('house; home', findRichText: true),
      findsOneWidget,
    );
    final tag = tester.widget<Text>(find.text('n,'));
    expect(tag.style?.fontStyle, FontStyle.italic);
    expect(tag.style?.fontSize, 16 * 0.85);
    expect(tag.style?.color, theme.colorScheme.onSurfaceVariant);
    expect(find.text('n-suf'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Tooltip && widget.message == 'noun, used as a suffix',
      ),
      findsOneWidget,
    );
  });

  testWidgets("in a list's row, one sense to a line, as Jisho lists them: "
      'glosses, then the notes slanted and grey', (tester) async {
    final theme = await show(
      tester,
      Builder(
        builder: (context) => Text.rich(
          vocabularySensesSpan(context, senses, style: const TextStyle()),
        ),
      ),
    );

    final text = tester.widget<RichText>(find.byType(RichText).last).text;
    expect(
      text.toPlainText(),
      "1. house; home n, n-suf\n2. one's house n",
    );
    final notes = <TextSpan>[];
    text.visitChildren((span) {
      if (span is TextSpan && (span.text ?? '').contains('n-suf')) {
        notes.add(span);
      }
      return true;
    });
    expect(notes.single.style?.fontStyle, FontStyle.italic);
    expect(notes.single.style?.color, theme.colorScheme.onSurfaceVariant);
  });

  testWidgets("a sense's notes run on after its glosses, never on a line "
      'of their own while they fit after the last word', (tester) async {
    tester.view.physicalSize = const Size(300, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await show(
      tester,
      const Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 240,
          child: VocabularySensesView(
            senses: [
              VocabularySense(
                glosses: ['fondness for alcohol', 'drinker'],
                pos: ['n'],
              ),
            ],
            style: TextStyle(fontSize: 16),
            centred: false,
          ),
        ),
      ),
    );

    final glosses = find.textContaining(
      'fondness for alcohol; drinker',
      findRichText: true,
    );
    final tag = tester.getRect(find.text('n'));
    final text = tester.getRect(glosses);
    // Two lines of glosses: the note on the second, after "drinker".
    expect(text.height, greaterThan(30));
    expect(tag.left, greaterThan(text.left + 20));
    expect(tag.bottom, closeTo(text.bottom, 6));
  });
}
