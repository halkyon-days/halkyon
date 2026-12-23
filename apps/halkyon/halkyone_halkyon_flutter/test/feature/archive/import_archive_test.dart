import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/work_progress_view.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_dictionary_gateway.dart';
import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';
import 'archive_test.dart' show japanese, zip;

void main() {
  late FakeFilePicker files;
  late FakeStudysetGateway studysets;
  late FakeCardGateway cards;

  setUp(() {
    files = FakeFilePicker();
    studysets = FakeStudysetGateway();
    cards = FakeCardGateway();
  });

  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        cardGateway: cards,
        files: files,
        dictionaryGateway: FakeDictionaryGateway(
          words: [
            word('1078630', 'テーブル', glosses: ['table']),
          ],
        ),
      ),
      location: RoutePaths.library,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Library options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Halkyon archive'));
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
  }

  testWidgets("the Library's Import takes an archive: says what it holds, "
      'imports it once confirmed, and opens it', (tester) async {
    files.next = (name: 'japanese.zip', bytes: zip(japanese()));
    await show(tester);

    await choose(tester);
    expect(find.text('“Japanese” holds:'), findsOneWidget);
    expect(find.text('· 2 studysets'), findsOneWidget);
    expect(find.text('· 3 reviews'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();

    expect(find.byType(StudysetScreen), findsOneWidget);
    expect(
      find.textContaining('Imported: 2 flashcards and 2 reviews.'),
      findsOneWidget,
    );
    expect(find.textContaining("1 word isn't"), findsOneWidget);
    final repository = StudysetRepository(studysets);
    addTearDown(repository.dispose);
    expect((await repository.all()).length, 2);
  });

  testWidgets('an archive picked on a device is read from its path, left '
      "there (the developer's, 5 Dec 2026: a library read whole was killed)", (
    tester,
  ) async {
    final folder = Directory.systemTemp.createTempSync('import_path');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/japanese.zip')
      ..writeAsBytesSync(zip(japanese()));
    var readWhole = 0;
    files.nextLarge = (
      name: 'japanese.zip',
      path: file.path,
      read: () {
        readWhole++;
        return file.readAsBytes();
      },
    );
    await show(tester);

    await choose(tester);
    expect(find.text('“Japanese” holds:'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();

    expect(find.byType(StudysetScreen), findsOneWidget);
    expect(readWhole, 0);
  });

  testWidgets('the same archive imported again adds nothing and says what '
      'was there (decided 5 Dec 2026)', (tester) async {
    files.next = (name: 'japanese.zip', bytes: zip(japanese()));
    await show(tester);
    await choose(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    // the first import's message gone, the second's shown
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();

    await choose(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining(
        "Imported: 0 flashcards and 0 reviews. 1 word isn't in this "
        "instance's dictionary and stayed out. 2 flashcards were there "
        'already and stayed as they are.',
      ),
      findsOneWidget,
    );
    final repository = StudysetRepository(studysets);
    addTearDown(repository.dispose);
    expect((await repository.all()).length, 2);
  });

  testWidgets('shows its steps under way, and Abort deletes what it wrote '
      '(decided 9 Nov 2026)', (tester) async {
    files.next = (name: 'japanese.zip', bytes: zip(japanese()));
    final hold = cards.holdWrites = Completer<void>();
    await show(tester);

    await choose(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pump();
    await tester.pump();

    expect(
      find.text('Step 2 of 3: Writing studysets, flashcards and notes'),
      findsOneWidget,
    );
    expect(find.text('0 of 2 flashcards'), findsOneWidget);
    expect(find.textContaining('%'), findsOneWidget);
    await tester.tap(find.byKey(WorkProgressView.abortKey));
    await tester.pump();
    expect(find.text('Aborting…'), findsOneWidget);
    hold.complete();
    await tester.pumpAndSettle();

    expect(
      find.text('Import aborted: nothing of it was kept.'),
      findsOneWidget,
    );
    expect(find.byType(StudysetScreen), findsNothing);
    final repository = StudysetRepository(studysets);
    addTearDown(repository.dispose);
    expect(await repository.withDeleted(), isEmpty);
  });

  /// A library's export (`LibraryExporter`) of [archives], each a
  /// studyset's archive's files.
  Uint8List library(List<Map<String, Object>> archives) => zip({
    'library.json': {
      'format': 1,
      'studysets': [for (var i = 1; i <= archives.length; i++) '00$i'],
    },
    for (final (i, files) in archives.indexed)
      for (final MapEntry(:key, :value) in files.entries)
        '00${i + 1}/$key': value,
  });

  testWidgets("the Library's Import takes a whole library: says how many "
      'studysets it holds, imports each, and stays in the library '
      '(ADR 0055, D11)', (tester) async {
    files.next = (
      name: 'library.zip',
      bytes: library([japanese(), japanese(id: 'japanese-2')]),
    );
    await show(tester);

    await choose(tester);
    expect(find.text('A library of 2 studysets, holding:'), findsOneWidget);
    expect(find.text('· 6 reviews'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();

    expect(find.byType(StudysetScreen), findsNothing);
    expect(
      find.textContaining(
        'Imported 2 studysets: 4 flashcards and 4 reviews.',
      ),
      findsOneWidget,
    );
    final repository = StudysetRepository(studysets);
    addTearDown(repository.dispose);
    expect((await repository.all()).length, 4);
  });

  testWidgets("a library's import aborted keeps the studysets imported "
      'before, and deletes the one under way', (tester) async {
    files.next = (
      name: 'library.zip',
      bytes: library([japanese(), japanese(id: 'japanese-2')]),
    );
    var hold = cards.holdWrites = Completer<void>();
    await show(tester);

    await choose(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Studyset 1 of 2: Japanese'), findsOneWidget);
    // The first goes on, a batch of flashcards at a time, until the second
    // holds at its first.
    final second = find.text('Studyset 2 of 2: Japanese');
    for (var i = 0; i < 10 && second.evaluate().isEmpty; i++) {
      final held = hold;
      hold = cards.holdWrites = Completer<void>();
      held.complete();
      await tester.pump();
      await tester.pump();
    }
    expect(second, findsOneWidget);
    await tester.tap(find.byKey(WorkProgressView.abortKey));
    await tester.pump();
    hold.complete();
    await tester.pumpAndSettle();

    expect(
      find.text('Import aborted: 1 studyset imported before was kept.'),
      findsOneWidget,
    );
    final repository = StudysetRepository(studysets);
    addTearDown(repository.dispose);
    expect((await repository.all()).length, 2);
  });

  testWidgets('a file that is no archive says so, and imports nothing', (
    tester,
  ) async {
    files.next = (name: 'notes.zip', bytes: zip({'notes.txt': {}}));
    await show(tester);

    await choose(tester);

    expect(find.text("This file isn't a Halkyon archive."), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Import'), findsNothing);
  });
}
