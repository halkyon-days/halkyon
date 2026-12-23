import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

/// Notes narrow by tag, and their ⋮ menu manages tags (the developer's, 19
/// Dec 2026).
void main() {
  late FakeStudysetGateway studysets;
  late FakeNoteGateway notes;
  late FakeTagGateway tagGateway;

  setUp(() {
    studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'git',
        encodeStudysetPayload(StudysetContent.titled('Git')),
      );
    notes = FakeNoteGateway();
    tagGateway = FakeTagGateway();
  });

  /// Three notes, two of them tagged.
  Future<void> stored(WidgetTester tester) => tester.runAsync(() async {
    final repository = NoteRepository(notes);
    final tags = TagRepository(tagGateway);
    final merging = await tags.create('merging');
    for (final (title, tagged) in [
      ('Rebase', true),
      ('Cherry-pick', true),
      ('Stash', false),
    ]) {
      final (:noteId, revisionId: _) = await repository.create(
        'git',
        NoteContent(title: title, body: RichContent.plain(title)),
      );
      if (tagged) {
        await tags.setTagsOfNote(noteId, {merging});
      }
    }
    await repository.dispose();
    await tags.dispose();
  });

  Future<void> showNotes(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        noteGateway: notes,
        tagGateway: tagGateway,
      ),
      location: RoutePaths.studyset('git'),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Notes').first);
    await tester.pumpAndSettle();
  }

  testWidgets('a tag narrows the notes, a chip saying so, which a tap '
      'takes off; Reorder waits meanwhile', (tester) async {
    await stored(tester);
    await showNotes(tester);
    expect(find.text('Stash'), findsOneWidget);

    await tester.tap(find.byTooltip('Filter').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('merging'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    expect(find.text('Rebase'), findsOneWidget);
    expect(find.text('Stash'), findsNothing);
    expect(find.widgetWithText(InputChip, 'merging'), findsOneWidget);
    expect(find.text('Reorder').hitTestable(), findsNothing);

    await tester.tap(find.widgetWithText(InputChip, 'merging'));
    await tester.pumpAndSettle();
    expect(find.text('Stash'), findsOneWidget);
    expect(find.byType(InputChip), findsNothing);
  });

  testWidgets("Manage tags in the notes' menu counts the notes with a tag", (
    tester,
  ) async {
    await stored(tester);
    await showNotes(tester);

    await tester.tap(find.byTooltip('More').hitTestable().last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage tags'));
    await tester.pumpAndSettle();
    expect(find.text('merging (2)'), findsOneWidget);
  });

  testWidgets("paths narrow by progress too, in the filters' second part", (
    tester,
  ) async {
    final pathGateway = FakeLearningPathGateway();
    await tester.runAsync(() async {
      final paths = LearningPathRepository(pathGateway);
      await paths.createPath('git', LearningPathContent.titled('Branching'));
      await paths.createPath('git', LearningPathContent.titled('Remotes'));
    });
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(studysetGateway: studysets, pathGateway: pathGateway),
      location: RoutePaths.studyset('git'),
    );
    await tester.pump(const Duration(seconds: 1));
    // opened on the study plan, while a path is unfinished
    await tester.tap(find.text('Material'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paths').first);
    await tester.pumpAndSettle();
    expect(find.text('Branching'), findsOneWidget);

    await tester.tap(find.byTooltip('Filter').hitTestable());
    await tester.pumpAndSettle();
    // the sheet's, over the studyset's part of that name
    await tester.tap(find.text('Progress').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Progress •'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    // none finished yet
    expect(find.text('Branching'), findsNothing);
    expect(find.text('No paths match the filters.'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'Done'), findsOneWidget);
  });
}
