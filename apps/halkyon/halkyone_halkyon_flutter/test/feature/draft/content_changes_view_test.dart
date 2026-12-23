import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/content_changes_view.dart';
import 'package:material_ui/material_ui.dart';

/// What a suggestion changes in a note, shown (Halkyon's ADR 0065, D17):
/// marked in place as Google Docs' suggesting mode does, and only so.
void main() {
  final now = NoteContent(
    title: 'Endpoints',
    body: RichContent.plain('An endpoint is a class.'),
  );
  final proposed = NoteContent(
    title: 'Endpoints in Serverpod',
    body: RichContent.plain('An endpoint is a method.'),
  );

  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ChangesView(now: now, proposed: proposed),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  /// Every run of text shown, with its style.
  List<TextSpan> spans(WidgetTester tester) => [
    for (final rich in tester.widgetList<RichText>(find.byType(RichText)))
      ...() {
        final found = <TextSpan>[];
        rich.text.visitChildren((span) {
          if (span is TextSpan && span.text != null) {
            found.add(span);
          }
          return true;
        });
        return found;
      }(),
  ];

  bool struck(WidgetTester tester, String text) => spans(tester).any(
    (span) =>
        span.text == text &&
        span.style?.decoration == TextDecoration.lineThrough,
  );

  bool added(WidgetTester tester, String text) => spans(tester).any(
    (span) =>
        span.text == text && span.style?.decoration == TextDecoration.underline,
  );

  testWidgets('marks the words in place: removed struck, added highlighted, '
      'in the title and the text', (tester) async {
    await show(tester);

    expect(struck(tester, 'class'), isTrue);
    expect(added(tester, 'method'), isTrue);
    expect(added(tester, ' in Serverpod'), isTrue);
    // Marked in place alone: nothing to switch to.
    expect(find.text('Side by side'), findsNothing);
    expect(find.text('Now'), findsNothing);
  });
}
