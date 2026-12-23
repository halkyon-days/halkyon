import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/work_progress_view.dart';
import 'package:material_ui/material_ui.dart';

enum _Stage() {
  content,
}

/// A step's count says what it counts (decided 17 Nov 2026: "16 of 8,804"
/// named nothing), its numbers formatted for the language.
void main() {
  Future<void> show(
    WidgetTester tester,
    Locale locale,
    WorkProgress<_Stage> progress,
  ) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        // The language alone, as the app's own delegates bring the rest.
        builder: (context) => Localizations.override(
          context: context,
          locale: locale,
          child: Scaffold(
            body: WorkProgressView(
              progress: progress,
              stageName: (_) => 'Writing',
            ),
          ),
        ),
      ),
    ),
  );

  final stages = WorkStages(_Stage.values);

  testWidgets('names the unit counted, singular and plural', (tester) async {
    await show(
      tester,
      const Locale('en'),
      stages.at(
        _Stage.content,
        done: 16,
        total: 8804,
        unit: WorkUnit.flashcards,
      ),
    );
    expect(find.text('16 of 8,804 flashcards'), findsOneWidget);

    await show(
      tester,
      const Locale('en'),
      stages.at(_Stage.content, done: 1, total: 1, unit: WorkUnit.studysets),
    );
    expect(find.text('1 of 1 studyset'), findsOneWidget);

    await show(
      tester,
      const Locale('de'),
      stages.at(
        _Stage.content,
        done: 16,
        total: 8804,
        unit: WorkUnit.flashcards,
      ),
    );
    expect(find.text('16 von 8.804 Karteikarten'), findsOneWidget);
  });

  testWidgets('without a unit, counts as before', (tester) async {
    await show(
      tester,
      const Locale('en'),
      stages.at(_Stage.content, done: 3, total: 1200),
    );
    expect(find.text('3 of 1,200'), findsOneWidget);
  });

  testWidgets("names what it is working on below the step (the developer's, "
      '21 Nov 2026), and nothing where it names nothing', (tester) async {
    await show(
      tester,
      const Locale('en'),
      stages.at(_Stage.content, done: 8, total: 73, item: 'Japanese'),
    );
    expect(find.text('Japanese'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Japanese')).dy,
      greaterThan(tester.getTopLeft(find.text('Step 1 of 1: Writing')).dy),
    );

    await show(
      tester,
      const Locale('en'),
      stages.at(_Stage.content, done: 8, total: 73),
    );
    expect(find.text('Japanese'), findsNothing);
  });
}
