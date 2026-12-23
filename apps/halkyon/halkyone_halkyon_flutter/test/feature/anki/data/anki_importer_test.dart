import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_importer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/file_anki_collection_opener.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/studyset_deletions.dart';

import '../../../support/fake_review_gateway.dart';
import 'anki_package_test.dart' show fixture;

void main() {
  late Directory temp;
  late AnkiPackage package;
  late StudysetRepository studysets;
  late CardRepository cards;
  late TagRepository tags;
  late ReviewRepository reviews;
  late FakeAssetGateway assetRows;
  late AssetRepository assets;
  late AnkiImporter importer;
  late String japanese;

  setUp(() async {
    temp = Directory.systemTemp.createTempSync('anki');
    package = readAnkiPackage(
      fixture('anki_latest.apkg'),
      open: FileAnkiCollectionOpener(temp),
    );
    studysets = StudysetRepository(FakeStudysetGateway());
    cards = CardRepository(FakeCardGateway());
    tags = TagRepository(FakeTagGateway(), cardChanges: cards.changes);
    reviews = ReviewRepository(FakeReviewGateway());
    assetRows = FakeAssetGateway();
    assets = AssetRepository(
      assetRows,
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    importer = AnkiImporter(
      studysets,
      cards,
      tags,
      reviews,
      assets,
      StudysetDeletions(
        studysets,
        cards,
        NoteRepository(FakeNoteGateway()),
        LearningPathRepository(FakeLearningPathGateway()),
        fakePdfSources(FakePdfSourceGateway(), assets),
        PracticeRepository(FakePracticeGateway()),
      ),
    );
    japanese = await studysets.create(StudysetContent.titled('Japanese'));
  });
  tearDown(() async {
    temp.deleteSync(recursive: true);
    await studysets.dispose();
    await tags.dispose();
    await cards.dispose();
    await reviews.dispose();
    await assets.dispose();
  });

  Future<AnkiImportResult> import({
    AnkiImportMode mode = AnkiImportMode.flatten,
    bool keepProgress = true,
    bool includeMedia = true,
  }) => importer.import(
    package,
    studysetId: japanese,
    mode: mode,
    keepProgress: keepProgress,
    includeMedia: includeMedia,
  );

  /// The cards of [studysetId] as `front | back`, in order.
  Future<List<String>> sides(String studysetId) async => [
    for (final card in await cards.cardsOf(studysetId))
      '${card.content.front.plainText} | ${card.content.back.plainText}',
  ];

  Future<Map<String, String>> childrenOf(String id) async => {
    for (final studyset in await studysets.all())
      if (studyset.parentId == id) studyset.content.title: studyset.id,
  };

  test('makes a card of every note, cloze notes with their deletions hidden '
      'on the front', () async {
    final result = await import();

    expect(await sides(japanese), [
      '猫 | cat\na pet',
      '犬 | dog',
      '[…] is the capital of [country] | Tokyo is the capital of Japan\nextra',
      'one\ntwo | <tag> & more',
    ]);
    expect(result.cards, 4);
    expect(result.skippedNotes, 0);
    expect(await childrenOf(japanese), isEmpty);
  });

  test('marks every card as imported', () async {
    await import();

    expect(
      [for (final stamp in await cards.allCards()) stamp.imported],
      everyElement(isTrue),
    );
  });

  test('adds the files the notes show, and shows them on the cards', () async {
    final result = await import();

    expect(result.files, 2);
    expect(result.skippedFiles, 0);
    expect(
      {for (final row in assetRows.rows) row.mimeType},
      {'image/png', 'audio/mpeg'},
    );
    final [cat, dog, ...] = await cards.cardsOf(japanese);
    expect(cat.content.back.hasImages, isTrue);
    expect(dog.content.front.hasSounds, isTrue);
    expect(
      {...cat.content.back.assetIds, ...dog.content.front.assetIds},
      {for (final row in assetRows.rows) row.id},
    );
  });

  test('without its files, the cards go without them', () async {
    final result = await import(includeMedia: false);

    expect(result.files, 0);
    expect(assetRows.rows, isEmpty);
    final [cat, dog, ...] = await cards.cardsOf(japanese);
    expect(cat.content.back.hasImages, isFalse);
    expect(dog.content.front.hasSounds, isFalse);
  });

  test('brings the review history over, each card its own and a reversed '
      "card's to the reverse schedule", () async {
    final result = await import();

    final [cat, dog, ...] = await cards.cardsOf(japanese);
    List<(Rating, StudyMode)> of(Card card, List<Review> all) => [
      for (final review in all)
        if (review.cardId == card.id) (review.rating, review.mode),
    ];
    final all = await reviews.all();
    // The manual reschedule is no answer.
    expect(of(cat, all), [(Rating.easy, StudyMode.review)]);
    expect(of(dog, all), [
      (Rating.again, StudyMode.review),
      (Rating.good, StudyMode.review),
      (Rating.easy, StudyMode.reverse),
    ]);
    expect(result.reviews, 4);
    final schedules = await reviews.schedulesOf([dog.id]);
    expect(schedules[dog.id]?.due, isNotNull);
  });

  test('without the progress, every card starts new', () async {
    final result = await import(keepProgress: false);

    expect(result.reviews, 0);
    expect(await reviews.all(), isEmpty);
  });

  test("keeps the notes' tags", () async {
    await import();

    final tagging = await tags.read();
    final [cat, dog, cloze, _] = await cards.cardsOf(japanese);
    Set<String> namesOf(Card card) => {
      for (final tag in tagging.of(card.id)) tag.name,
    };
    expect(namesOf(cat), {'animal', 'JLPT::N5'});
    expect(namesOf(dog), {'animal'});
    expect(namesOf(cloze), isEmpty);
  });

  test('a studyset made for an import that failed goes if nothing came '
      'into it, and stays if something did', () async {
    final empty = await importer.newStudysetFor(package, fallbackTitle: 'x');
    await importer.discardIfEmpty(empty);
    expect(
      (await studysets.all()).map((studyset) => studyset.id),
      isNot(contains(empty)),
    );

    await import();
    await importer.discardIfEmpty(japanese);
    expect(
      (await studysets.all()).map((studyset) => studyset.id),
      contains(japanese),
    );
  });

  for (final name in ['anki_furigana.apkg', 'anki_furigana_legacy.apkg']) {
    test("a field the note type shows with Anki's furigana gets readings; "
        'the same text in another field stays as written ($name)', () async {
      final furigana = readAnkiPackage(
        fixture(name),
        open: FileAnkiCollectionOpener(temp),
      );
      expect(furigana.collection.notes.single.furiganaFields, {1});

      await importer.import(
        furigana,
        studysetId: japanese,
        mode: AnkiImportMode.flatten,
        keepProgress: false,
        includeMedia: false,
      );

      final card = (await cards.cardsOf(japanese)).single;
      expect(card.content.front.plainText.trim(), '日本語[にほんご]');
      final document =
          card.content.back.editorJson['document']! as Map<String, Object?>;
      final readings = [
        for (final block in document['children']! as List<Object?>)
          if (block case {'data': {'delta': final List<Object?> delta}})
            for (final op in delta)
              if (op case {
                'insert': final String text,
                'attributes': {'ruby': final String ruby},
              })
                (text, ruby),
      ];
      expect(readings, [('日本語', 'にほんご'), ('勉強', 'べんきょう')]);
    });
  }

  test('makes a studyset of each deck below the top one', () async {
    await import(mode: AnkiImportMode.subStudysets);

    final children = await childrenOf(japanese);
    expect(children.keys, ['Animals']);
    expect(await sides(japanese), hasLength(2));
    expect(await sides(children['Animals']!), [
      '犬 | dog',
      'one\ntwo | <tag> & more',
    ]);
  });

  test('or tags each card with the decks it came from', () async {
    await import(mode: AnkiImportMode.tagBySubdeck);

    expect(await childrenOf(japanese), isEmpty);
    final tagging = await tags.read();
    final [cat, dog, _, list] = await cards.cardsOf(japanese);
    Set<String> namesOf(Card card) => {
      for (final tag in tagging.of(card.id)) tag.name,
    };
    expect(namesOf(cat), {'animal', 'JLPT::N5'});
    expect(namesOf(dog), {'animal', 'Animals'});
    expect(namesOf(list), {'Animals'});
  });

  test('tells how far it got, step by step (decided 9 Nov 2026)', () async {
    final progress = <WorkProgress<AnkiImportStage>>[];

    await importer.import(
      package,
      studysetId: japanese,
      mode: AnkiImportMode.flatten,
      keepProgress: true,
      includeMedia: true,
      onProgress: progress.add,
    );

    expect(
      {for (final each in progress) each.stage}.toList(),
      AnkiImportStage.values,
    );
    expect(progress.last.percent, 100);
    final fractions = [for (final each in progress) each.fraction];
    expect(fractions, orderedEquals([...fractions]..sort()));
  });

  group('aborted (decided 9 Nov 2026)', () {
    /// Imports as [import] does, aborting once [when] holds.
    Future<void> abortedImport(
      bool Function(WorkProgress<AnkiImportStage> progress) when, {
      required String studysetId,
      AnkiImportMode mode = AnkiImportMode.flatten,
      bool madeForIt = false,
    }) async {
      final abort = AbortSignal();
      await expectLater(
        importer.import(
          package,
          studysetId: studysetId,
          mode: mode,
          keepProgress: true,
          includeMedia: true,
          abort: abort,
          madeForIt: madeForIt,
          onProgress: (progress) {
            if (when(progress)) {
              abort.abort();
            }
          },
        ),
        throwsA(isA<WorkAborted>()),
      );
    }

    test('deletes the cards, the studysets made for decks and the files it '
        'added, keeping what the studyset held before', () async {
      final own = await cards.create(
        japanese,
        CardContent(
          front: RichContent.plain('mine'),
          back: RichContent.plain('mine'),
        ),
      );

      await abortedImport(
        (progress) =>
            progress.stage == AnkiImportStage.cards && progress.done > 0,
        studysetId: japanese,
        mode: AnkiImportMode.subStudysets,
      );

      expect(
        [for (final s in await studysets.withDeleted()) s.id],
        [
          japanese,
        ],
      );
      expect([for (final card in await cards.allCards()) card.id], [own]);
      expect(await assetRows.all(), isEmpty);
    });

    test('in its last step too', () async {
      await abortedImport(
        (progress) => progress.stage == AnkiImportStage.tags,
        studysetId: japanese,
      );

      expect(await cards.allCards(), isEmpty);
    });

    test('a studyset made for it goes for good with it', () async {
      final made = await importer.newStudysetFor(
        package,
        fallbackTitle: 'x',
      );

      await abortedImport(
        (progress) => progress.stage == AnkiImportStage.files,
        studysetId: made,
        madeForIt: true,
      );

      expect(
        [for (final s in await studysets.withDeleted()) s.id],
        [
          japanese,
        ],
      );
      expect(await cards.allCards(), isEmpty);
    });
  });
}
