import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/content_counts_line.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> show(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(home: Scaffold(body: child)),
  );

  String studysets(int count) => '$count studysets';
  String flashcards(int count) => '$count flashcards';
  String notes(int count) => '$count notes';

  testWidgets('joins the counts that are known and not zero', (tester) async {
    await show(
      tester,
      ContentCountsLine(
        counts: [
          (count: 3, label: studysets),
          (count: 0, label: notes),
          (count: null, label: notes),
          (count: 52, label: flashcards),
        ],
        placeholder: 'No content yet',
      ),
    );

    expect(find.text('3 studysets • 52 flashcards'), findsOneWidget);
  });

  testWidgets('shows the placeholder when nothing is counted', (tester) async {
    await show(
      tester,
      ContentCountsLine(
        counts: [
          (count: 0, label: studysets),
          (count: null, label: flashcards),
        ],
        placeholder: 'No content yet',
      ),
    );

    expect(find.text('No content yet'), findsOneWidget);
  });
}
