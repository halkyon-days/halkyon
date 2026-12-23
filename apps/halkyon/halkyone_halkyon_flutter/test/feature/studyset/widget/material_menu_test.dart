import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

/// Every material tab ends its tools with a ⋮ menu, which ends with the
/// tab's About (the developer's, 19 Dec 2026).
void main() {
  late FakeStudysetGateway studysets;
  late FakeNoteGateway notes;

  setUp(() {
    studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'git',
        encodeStudysetPayload(StudysetContent.titled('Git')),
      );
    notes = FakeNoteGateway();
  });

  Future<void> showApp(WidgetTester tester, {double width = 1200}) async {
    tester.view.physicalSize = Size(width, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(studysetGateway: studysets, noteGateway: notes),
      location: RoutePaths.studyset('git'),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  final more = find.byTooltip('More').hitTestable();

  testWidgets('each tab, empty or not, has a menu explaining it', (
    tester,
  ) async {
    await showApp(tester);
    for (final (tab, about, heading) in [
      ('Paths', 'About paths', 'Step by step'),
      ('Flashcards', 'About flashcards', 'When they come back'),
      ('Notes', 'About notes', 'In your own words'),
      ('Files', 'About files', 'To read'),
    ]) {
      await tester.tap(find.text(tab).first);
      await tester.pumpAndSettle();
      await tester.tap(more.last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(about));
      await tester.pumpAndSettle();
      expect(find.text(heading), findsOneWidget, reason: tab);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('where room runs short, Reorder folds into the menu', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final repository = NoteRepository(notes);
      for (final title in ['First', 'Second']) {
        await repository.create(
          'git',
          NoteContent(title: title, body: RichContent.plain(title)),
        );
      }
      await repository.dispose();
    });
    await showApp(tester, width: 360);
    await tester.tap(find.text('Notes').first);
    await tester.pumpAndSettle();
    expect(find.text('Reorder').hitTestable(), findsNothing);

    await tester.tap(more.last);
    await tester.pumpAndSettle();
    expect(find.text('Reorder').hitTestable(), findsOneWidget);
    expect(find.text('About notes'), findsOneWidget);
  });
}
