import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/explore/data/release_copier.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_exporter.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_importer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/library_exporter.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/studyset_deletions.dart';

import '../../support/fake_device_dictionaries.dart';
import '../../support/fake_dictionary_gateway.dart';
import '../../support/fake_path_answer_gateway.dart';
import '../../support/fake_review_gateway.dart';

/// One person's repositories, on fake gateways of their own.
final class _Person() {
  final studysets = StudysetRepository(FakeStudysetGateway());
  final cards = CardRepository(FakeCardGateway());
  final notes = NoteRepository(FakeNoteGateway());
  final paths = LearningPathRepository(FakeLearningPathGateway());
  final progress = PathProgressRepository(FakePathAnswerGateway());
  final reviews = ReviewRepository(FakeReviewGateway());
  final assets = AssetRepository(
    FakeAssetGateway(),
    FakeFileServerGateway(),
    MemoryFileCache(),
    FakeAssetSealing(),
  );
  late final tags = TagRepository(
    FakeTagGateway(),
    cardChanges: cards.changes,
    noteChanges: notes.changes,
    pathChanges: paths.changes,
  );
  late final pdfs = fakePdfSources(FakePdfSourceGateway(), assets);

  LibraryExporter exporter({Set<String> missingFiles = const {}}) =>
      LibraryExporter(
        studysets,
        ArchiveExporter(
          studysets,
          cards,
          notes,
          paths,
          progress,
          pdfs,
          tags,
          reviews,
          (id) async =>
              missingFiles.contains(id) ? null : await assets.fileOf(id),
        ),
      );

  ArchiveImporter importer() => ArchiveImporter(
    ReleaseCopier(studysets, cards, notes, paths, pdfs, tags, assets),
    DictionaryRepository(FakeDictionaryGateway(), noDeviceDictionaries()),
    reviews,
    progress,
    studysets,
    pdfs,
    StudysetDeletions(
      studysets,
      cards,
      notes,
      paths,
      pdfs,
      PracticeRepository(FakePracticeGateway()),
    ),
    assets,
  );
}

CardContent _card(String front) =>
    CardContent(front: RichContent.plain(front), back: RichContent.plain('-'));

/// A library of three top-level studysets: Japanese with Grammar inside it
/// and a card in each, Korean archived with a card, and Old, deleted; and
/// Pictures, whose card shows the image returned as `image`.
Future<({String japanese, String korean, String image})> _library(
  _Person a,
) async {
  final japanese = await a.studysets.create(StudysetContent.titled('Japanese'));
  final grammar = await a.studysets.create(
    StudysetContent.titled('Grammar'),
    parentId: japanese,
  );
  await a.cards.create(japanese, _card('ひ'));
  await a.cards.create(grammar, _card('は'));
  final korean = await a.studysets.create(StudysetContent.titled('Korean'));
  await a.cards.create(korean, _card('가'));
  await a.studysets.archive(korean);
  final old = await a.studysets.create(StudysetContent.titled('Old'));
  await a.studysets.markDeleted(old);
  final pictures = await a.studysets.create(StudysetContent.titled('Pictures'));
  final image = await a.assets.add(
    Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 1]),
    fileName: 'cat.png',
    mimeType: 'image/png',
    studysetId: pictures,
  );
  await a.cards.create(
    pictures,
    CardContent(
      front: RichContent({
        'document': {
          'type': 'page',
          'children': [
            {
              'type': 'image',
              'data': {'url': assetUrl(image)},
            },
          ],
        },
      }),
      back: RichContent.plain('cat'),
    ),
  );
  return (japanese: japanese, korean: korean, image: image);
}

void main() {
  test('every top-level studyset, archived ones too, goes into one zip, a '
      'folder each laid out as its own archive, which reads back as one '
      "archive each in the library's order and imports whole elsewhere "
      '(ADR 0055, D11)', () async {
    final a = _Person();
    await _library(a);

    final exported = await a.exporter().export(withProgress: true);
    expect(exported.exported, 3);
    expect(exported.leftOut, isEmpty);
    final library = jsonDecode(
      utf8.decode(
        exported.files.firstWhere((f) => f.path == 'library.json').bytes,
      ),
    );
    expect(library, {
      'format': 1,
      'studysets': ['001', '002', '003'],
    });

    final archives = readArchives(zipExport(exported.files));
    expect(
      [for (final archive in archives) archiveTitle(archive)],
      ['Japanese', 'Korean', 'Pictures'],
      reason: 'Old waits in Recently deleted, and stays there',
    );
    expect(archives.first.studysets, 2, reason: 'Grammar inside Japanese');

    final b = _Person();
    for (final archive in archives) {
      await b.importer().import(archive);
    }
    final made = await b.studysets.all();
    expect(
      topLevel(made).map((s) => s.content.title).toSet(),
      {'Japanese', 'Korean', 'Pictures'},
    );
    expect(
      made.firstWhere((s) => s.content.title == 'Korean').archivedAt,
      isNotNull,
    );
    expect(await b.cards.allCards(), hasLength(4));
  });

  test('a studyset whose files this device cannot have now is left out, '
      'named with how many; the rest is exported (ADR 0055, D11)', () async {
    final a = _Person();
    final made = await _library(a);

    final exported = await a
        .exporter(missingFiles: {made.image})
        .export(withProgress: false);
    expect(exported.exported, 2);
    expect(exported.leftOut, [(title: 'Pictures', missingFiles: 1)]);
    expect(
      [
        for (final archive in readArchives(zipExport(exported.files)))
          archiveTitle(archive),
      ],
      ['Japanese', 'Korean'],
    );
  });

  test("a single studyset's archive still reads as one archive", () async {
    final a = _Person();
    final made = await _library(a);
    final files = await ArchiveExporter(
      a.studysets,
      a.cards,
      a.notes,
      a.paths,
      a.progress,
      a.pdfs,
      a.tags,
      a.reviews,
      a.assets.fileOf,
    ).export(made.korean, withProgress: true);

    final archives = readArchives(zipExport(files));
    expect(archives, hasLength(1));
    expect(archiveTitle(archives.single), 'Korean');
  });

  test('a library from a newer app is refused whole', () {
    final zip = zipExport([
      (
        path: 'library.json',
        bytes: utf8.encode(
          jsonEncode({
            'format': 2,
            'studysets': ['001'],
          }),
        ),
      ),
    ]);
    expect(
      () => readArchives(zip),
      throwsA(
        isA<ArchiveUnreadable>().having(
          (e) => e.problem,
          'problem',
          ArchiveProblem.newerFormat,
        ),
      ),
    );
  });

  test('tells how far it got, naming each studyset as it starts on it '
      "(the developer's, 21 Nov 2026), and none once done", () async {
    final a = _Person();
    await _library(a);
    final seen = <(int, int, String?)>[];

    await a.exporter().export(
      withProgress: true,
      onProgress: (done, total, {exporting}) =>
          seen.add((done, total, exporting)),
    );

    expect(
      [for (final (done, total, _) in seen) (done, total)],
      [
        (0, 3),
        (1, 3),
        (2, 3),
        (3, 3),
      ],
    );
    expect(
      [for (final (_, _, exporting) in seen.take(3)) exporting],
      unorderedEquals(['Japanese', 'Korean', 'Pictures']),
    );
    expect(seen.last.$3, isNull);
  });

  test('stops once aborted, between studysets', () async {
    final a = _Person();
    await _library(a);
    final seen = <(int, int)>[];
    final abort = AbortSignal();

    await expectLater(
      a.exporter().export(
        withProgress: true,
        onProgress: (done, total, {exporting}) {
          seen.add((done, total));
          if (done == 1) {
            abort.abort();
          }
        },
        abort: abort,
      ),
      throwsA(isA<WorkAborted>()),
    );
    expect(seen, [(0, 3), (1, 3)]);
  });
}
