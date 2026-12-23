import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/environment_content.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/scenario_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/studyset_deletions.dart';

import '../../../support/eventually.dart';

void main() {
  late FakeStudysetGateway studysetGateway;
  late StudysetRepository studysets;
  late FakeCardGateway cardGateway;
  late CardRepository cards;
  late FakeNoteGateway noteGateway;
  late NoteRepository notes;
  late FakeLearningPathGateway pathGateway;
  late LearningPathRepository paths;
  late FakePdfSourceGateway pdfGateway;
  late AssetRepository assets;
  late PdfSourceRepository pdfs;
  late FakePracticeGateway practiceGateway;
  late PracticeRepository practice;
  late StudysetDeletions deletions;

  setUp(() {
    studysetGateway = FakeStudysetGateway();
    studysets = StudysetRepository(studysetGateway);
    cardGateway = FakeCardGateway();
    cards = CardRepository(cardGateway);
    noteGateway = FakeNoteGateway();
    notes = NoteRepository(noteGateway);
    pathGateway = FakeLearningPathGateway();
    paths = LearningPathRepository(pathGateway);
    pdfGateway = FakePdfSourceGateway();
    assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    pdfs = fakePdfSources(pdfGateway, assets);
    practiceGateway = FakePracticeGateway();
    practice = PracticeRepository(practiceGateway);
  });
  tearDown(() async {
    await deletions.dispose();
    await studysets.dispose();
    await cards.dispose();
    await notes.dispose();
    await paths.dispose();
    await pdfs.dispose();
    await practice.dispose();
    await assets.dispose();
  });

  void open() => deletions = StudysetDeletions(
    studysets,
    cards,
    notes,
    paths,
    pdfs,
    practice,
  );

  Future<String> card(String studysetId) => cards.create(
    studysetId,
    CardContent(front: RichContent.empty(), back: RichContent.empty()),
  );

  final deletedAt = DateTime.utc(2026, 10, 12, 9);

  /// Deletes the studyset [id] at [deletedAt].
  Future<void> deleteAt(String id) =>
      withClock(Clock.fixed(deletedAt), () => deletions.delete(id));

  /// Checks for expired deletions [after] the deletion.
  Future<void> checkAfter(Duration after) => withClock(
    Clock.fixed(deletedAt.add(after)),
    deletions.deleteExpired,
  );

  test('a deleted studyset waits 14 days, restorable, and is then deleted '
      'for good with its whole subtree, what is inside first, each with its '
      'cards, notes, paths, PDFs and practice blanked', () async {
    open();
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    final kana = await studysets.create(
      StudysetContent.titled('Kana'),
      parentId: japanese,
    );
    final kanaCard = await card(kana);
    final kanaNote = await notes.create(
      kana,
      NoteContent(body: RichContent.empty()),
    );
    final kanaPath = await paths.createPath(
      kana,
      LearningPathContent.titled('Hiragana'),
    );
    final kanaPdf = (await pdfs.import(
      kana,
      bytes: Uint8List.fromList(utf8.encode('%PDF-1.7 kana')),
      fileName: 'kana.pdf',
    ) as PdfImported).id;
    final kanaVm = await practice.createEnvironment(
      kana,
      const EnvironmentContent(title: 'Ubuntu'),
    );
    final kanaScenario = await practice.createScenario(
      kana,
      kanaVm.id,
      ScenarioContent(title: 'Type kana', task: RichContent.empty()),
    );

    await deleteAt(japanese);
    expect(await studysets.all(), isEmpty);
    await checkAfter(const Duration(days: 13, hours: 23));
    expect(studysetGateway.deleted, isEmpty);
    expect(cardGateway.deletions, isEmpty);

    await checkAfter(const Duration(days: 14));
    expect(studysetGateway.deleted, [kana, japanese]);
    expect(cardGateway.deletions, ['blank $kanaCard', 'delete $kanaCard']);
    expect(noteGateway.deletions, [
      'blank ${kanaNote.noteId}',
      'delete ${kanaNote.noteId}',
    ]);
    expect(pathGateway.deletions, [
      'blank path $kanaPath',
      'delete path $kanaPath',
    ]);
    expect(pdfGateway.deletions, ['blank $kanaPdf', 'delete $kanaPdf']);
    expect(practiceGateway.deletions, [
      'blank ${kanaScenario.id}',
      'delete ${kanaScenario.id}',
      'blank ${kanaVm.id}',
      'delete ${kanaVm.id}',
    ]);
    expect(await studysets.withDeleted(), isEmpty);
  });

  test('a studyset restored in time stays', () async {
    open();
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));

    await deleteAt(japanese);
    await deletions.restore(japanese);
    await checkAfter(const Duration(days: 30));

    expect(studysetGateway.deleted, isEmpty);
    expect(await studysets.all(), hasLength(1));
  });

  test('Delete now deletes for good at once', () async {
    open();
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    final greek = await studysets.create(StudysetContent.titled('Greek'));

    await deleteAt(japanese);
    await deletions.deleteForGood(japanese);

    expect(studysetGateway.deleted, [japanese]);
    expect([for (final s in await studysets.withDeleted()) s.id], [greek]);
  });

  test('Delete now takes the studyset off Recently deleted at once, while '
      'it is deleted in the background', () async {
    open();
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    await card(japanese);
    await deleteAt(japanese);
    final shown = <List<String>>[];
    final following = studysets.watchDeleted().listen(
      (deleted) => shown.add([for (final s in deleted) s.id]),
    );
    addTearDown(following.cancel);
    await eventually(() => shown.isNotEmpty && shown.last.contains(japanese));
    final hold = cardGateway.holdDeletes = Completer<void>();

    final deleting = deletions.deleteForGood(japanese);
    await pumpEventQueue();
    expect(shown.last, isEmpty, reason: 'at once');
    expect(studysetGateway.deleted, isEmpty, reason: 'not done yet');

    hold.complete();
    await deleting;
    await pumpEventQueue();
    expect(studysetGateway.deleted, [japanese]);
    expect(shown.last, isEmpty);
  });

  test('a studyset Delete now fails on shows in Recently deleted again, and '
      'the failure reaches the caller', () async {
    open();
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    await card(japanese);
    await deleteAt(japanese);
    final shown = <List<String>>[];
    final following = studysets.watchDeleted().listen(
      (deleted) => shown.add([for (final s in deleted) s.id]),
    );
    addTearDown(following.cancel);
    await eventually(() => shown.isNotEmpty && shown.last.contains(japanese));
    cardGateway.failDeletes = Exception('The disk is full');

    await expectLater(deletions.deleteForGood(japanese), throwsException);
    await pumpEventQueue();

    expect(
      shown,
      containsAllInOrder([
        <String>[],
        [japanese],
      ]),
    );
    expect(shown.last, [japanese]);
  });

  test('a studyset deleted inside one deleted later goes on its own '
      'clock, and with the other at the latest', () async {
    open();
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    final kana = await studysets.create(
      StudysetContent.titled('Kana'),
      parentId: japanese,
    );

    await deleteAt(kana);
    await withClock(
      Clock.fixed(deletedAt.add(const Duration(days: 3))),
      () => deletions.delete(japanese),
    );
    await checkAfter(const Duration(days: 14));
    expect(studysetGateway.deleted, isEmpty);
    await checkAfter(const Duration(days: 17));
    expect(studysetGateway.deleted, [kana, japanese]);
  });

  test('checks as it starts and whenever told to, as after a sync', () async {
    open();
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    await deleteAt(japanese);
    final syncs = StreamController<void>();
    addTearDown(syncs.close);

    var now = deletedAt.add(const Duration(days: 1));
    await withClock(Clock(() => now), () async {
      deletions.deleteExpiredOn(syncs.stream);
      await pumpEventQueue();
      expect(studysetGateway.deleted, isEmpty);

      now = deletedAt.add(const Duration(days: 15));
      syncs.add(null);
      await eventually(() => studysetGateway.deleted.isNotEmpty);
    });
    expect(studysetGateway.deleted, [japanese]);
  });
}
