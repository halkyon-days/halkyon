import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/work_progress_view.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/content_tab_cubit.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';
import '../data/anki_package_test.dart' show fixture;

void main() {
  late FakeCardGateway cardGateway;
  late FakeFilePicker files;
  late FakeFileServerGateway server;
  late FakeNoteGateway noteGateway;

  setUp(() {
    cardGateway = FakeCardGateway();
    files = FakeFilePicker();
    server = FakeFileServerGateway();
    noteGateway = FakeNoteGateway();
  });

  /// A note in the studyset, so that it opens on its notes.
  Future<void> withNote() async {
    final notes = NoteRepository(noteGateway);
    addTearDown(notes.dispose);
    await notes.create(
      'japanese',
      NoteContent(title: 'Particles', body: RichContent.empty()),
    );
  }

  /// Opens the studyset Japanese, in a window wide enough for Add material
  /// to be a button.
  Future<void> showStudyset(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: FakeStudysetGateway()
          ..receiveRemoteChange(
            'japanese',
            encodeStudysetPayload(StudysetContent.titled('Japanese')),
          ),
        cardGateway: cardGateway,
        noteGateway: noteGateway,
        files: files,
        assetServer: server,
      ),
      location: RoutePaths.studyset('japanese'),
    );
    // Lets the lists settle, and the screen choose its first tab.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  /// Chooses an Anki deck under Options › Import content.
  Future<void> chooseImport(WidgetTester tester) async {
    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('Options'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import content'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anki deck'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
  }

  /// Opens the studyset and starts importing [package].
  Future<void> startImport(WidgetTester tester, Uint8List package) async {
    files.next = (name: 'japanese.apkg', bytes: package);
    await showStudyset(tester);
    await chooseImport(tester);
  }

  testWidgets('imports a deck as chosen, and says what came over', (
    tester,
  ) async {
    await startImport(tester, fixture('anki_latest.apkg'));

    expect(files.asked, [
      ['apkg', 'colpkg'],
    ]);
    expect(find.text('How should subdecks be imported?'), findsOneWidget);
    expect(find.text('4 cards across 2 subdecks.'), findsOneWidget);
    expect(find.text('Import study progress'), findsOneWidget);
    expect(find.text('Include media (2 files)'), findsOneWidget);

    await tester.tap(find.text('Tag cards by subdeck'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();

    expect(find.text('Imported 4 cards, tagged by subdeck.'), findsOneWidget);
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    expect(await cards.cardsOf('japanese'), hasLength(4));
  });

  testWidgets('shows its steps under way, and Abort deletes what came '
      '(decided 9 Nov 2026)', (tester) async {
    final hold = cardGateway.holdWrites = Completer<void>();
    await startImport(tester, fixture('anki_latest.apkg'));

    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Step 2 of 4: Writing flashcards'), findsOneWidget);
    await tester.tap(find.byKey(WorkProgressView.abortKey));
    await tester.pump();
    expect(find.text('Aborting…'), findsOneWidget);
    hold.complete();
    await tester.pumpAndSettle();

    expect(
      find.text('Import aborted: nothing of it was kept.'),
      findsOneWidget,
    );
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    expect(await cards.cardsOf('japanese'), isEmpty);
  });

  testWidgets("the Library's Import makes a deck a studyset of its own, "
      'named after its top deck, its subdecks inside as chosen', (
    tester,
  ) async {
    final studysets = FakeStudysetGateway();
    files.next = (name: 'export.apkg', bytes: fixture('anki_latest.apkg'));
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        cardGateway: cardGateway,
        files: files,
        assetServer: server,
      ),
      location: RoutePaths.library,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Library options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anki deck'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Recreate as sub-studysets'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();

    final repository = StudysetRepository(studysets);
    addTearDown(repository.dispose);
    final all = await repository.all();
    final japanese = all.singleWhere((each) => each.parentId == null);
    expect(japanese.content.title, 'Japanese');
    expect(
      [
        for (final each in all)
          if (each.parentId == japanese.id) each.content.title,
      ],
      ['Animals'],
    );
    expect(find.text('Japanese'), findsOneWidget);
  });

  testWidgets("cancelling the Library's Import leaves no studyset behind", (
    tester,
  ) async {
    final studysets = FakeStudysetGateway();
    files.next = (name: 'export.apkg', bytes: fixture('anki_latest.apkg'));
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(studysetGateway: studysets, files: files),
      location: RoutePaths.library,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Library options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anki deck'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    final repository = StudysetRepository(studysets);
    addTearDown(repository.dispose);
    expect(await repository.all(), isEmpty);
  });

  testWidgets('shows the material after a deck came into this studyset, '
      'whatever part was open', (tester) async {
    files.next = (name: 'japanese.apkg', bytes: fixture('anki_latest.apkg'));
    await showStudyset(tester);
    await openPart(tester, 'Study plan');
    await chooseImport(tester);
    await tester.tap(find.text('Tag cards by subdeck'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();

    expect(shownPart(tester), StudysetPart.material);
  });

  testWidgets('leaves the part as it was when the subdecks became '
      'sub-studysets', (tester) async {
    await withNote();
    files.next = (name: 'japanese.apkg', bytes: fixture('anki_latest.apkg'));
    await showStudyset(tester);
    await openPart(tester, 'Study plan');
    await chooseImport(tester);
    await tester.tap(find.text('Recreate as sub-studysets'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();

    expect(shownPart(tester), StudysetPart.plan);
  });

  testWidgets('warns when the files may not fit in the room left', (
    tester,
  ) async {
    server.limitBytes = 100;

    await startImport(tester, fixture('anki_latest.apkg'));

    expect(find.textContaining('more than the'), findsOneWidget);

    await tester.tap(find.text('Include media (2 files)'));
    await tester.pump();

    expect(find.textContaining('more than the'), findsNothing);
  });

  testWidgets('says why a file is no deck it can import', (tester) async {
    await startImport(tester, Uint8List.fromList([1, 2, 3]));

    expect(
      find.textContaining("This isn't an Anki deck."),
      findsOneWidget,
    );
    expect(find.widgetWithText(FilledButton, 'Import'), findsNothing);
  });

  testWidgets('picking no file imports nothing', (tester) async {
    await showStudyset(tester);

    await chooseImport(tester);

    expect(files.asked, hasLength(1));
    expect(find.text('Import Anki deck'), findsNothing);
    expect(find.text('How should subdecks be imported?'), findsNothing);
  });
}
