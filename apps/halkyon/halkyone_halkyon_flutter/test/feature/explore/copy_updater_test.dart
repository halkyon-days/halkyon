import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/explore/data/release_copier.dart';
import 'package:halkyone_halkyon_core/feature/explore/model/published_release.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_payload.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_plan.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/copy_updater.dart';

/// The JSON a synced [payload] holds.
Map<String, Object?> json(ByteData payload) =>
    jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
        as Map<String, Object?>;

CardContent card(String front, String back) =>
    CardContent(front: RichContent.plain(front), back: RichContent.plain(back));

/// [json] with the keys of every map in it sorted, as the server writes a
/// release's files.
Map<String, Object?> sortedKeys(Map<String, Object?> json) => {
  for (final key in json.keys.toList()..sort()) key: _sorted(json[key]),
};

Object? _sorted(Object? json) => switch (json) {
  final Map<String, Object?> map => sortedKeys(map),
  final List<Object?> list => [for (final value in list) _sorted(value)],
  _ => json,
};

final book = Uint8List.fromList(utf8.encode('%PDF-1.7 a book'));
final bookHash = sha256.convert(book).toString();
const bookAsset = '0192aaaa-0000-7000-8000-000000000002';

/// Release [version] of a Japanese studyset, described as [description],
/// planning for [examPlans], with [cards] (by id: front, back and tags) in
/// it, a Kanji studyset in it holding [kanjiCards], a Grammar studyset
/// [withGrammar], and a PDF titled [bookTitle]; its files' keys sorted, as
/// the server writes them.
PublishedRelease japanese(
  int version, {
  String description = 'From N5 on.',
  List<ExamPlan> examPlans = const [],
  Map<String, (String, String, List<String>)> cards = const {},
  Map<String, (String, String, List<String>)> kanjiCards = const {},
  bool withKanji = true,
  bool withGrammar = false,
  String bookTitle = 'A book',
}) {
  Map<String, Object?> cardFile(
    String id,
    (String, String, List<String>) card,
    int position,
  ) => {
    'id': id,
    'position': 'a$position',
    'tags': card.$3,
    'payload': json(
      encodeCardPayload(
        CardContent(
          front: RichContent.plain(card.$1),
          back: RichContent.plain(card.$2),
        ),
      ),
    ),
  };
  final items = <String, Map<String, Object?>>{
    'studyset.json': {
      'id': 'japanese',
      'payload': json(
        encodeStudysetPayload(
          StudysetContent(
            title: 'Japanese',
            description: RichContent.plain(description),
            license: 'CC-BY-SA-4.0',
            examPlans: examPlans,
          ),
        ),
      ),
    },
    for (final (i, MapEntry(key: id, value: card)) in cards.entries.indexed)
      'cards/$id.json': cardFile(id, card, i),
    if (withKanji) ...{
      'kanji/studyset.json': {
        'id': 'kanji',
        'position': 'a1',
        'payload': json(
          encodeStudysetPayload(StudysetContent.titled('Kanji')),
        ),
      },
      for (final (i, MapEntry(key: id, value: card))
          in kanjiCards.entries.indexed)
        'kanji/cards/$id.json': cardFile(id, card, i),
    },
    if (withGrammar)
      'grammar/studyset.json': {
        'id': 'grammar',
        'position': 'a2',
        'payload': json(
          encodeStudysetPayload(StudysetContent.titled('Grammar')),
        ),
      },
    'pdfs/book.json': {
      'id': 'book',
      'position': 'a0',
      'payload': json(
        encodePdfSourcePayload(
          PdfSourceContent(
            title: bookTitle,
            fileName: 'book.pdf',
            assetId: bookAsset,
          ),
        ),
      ),
    },
    'files.json': {
      bookAsset: {
        'sha256': bookHash,
        'mimeType': 'application/pdf',
        'size': book.length,
        'payload': {'schemaVersion': 1, 'fileName': 'book.pdf'},
      },
    },
  };
  return PublishedRelease(
    publicId: 'publication-1',
    version: version,
    items: {
      for (final MapEntry(key: path, value: item) in items.entries)
        path: sortedKeys(item),
    },
  );
}

void main() {
  late StudysetRepository studysets;
  late CardRepository cards;
  late TagRepository tags;
  late PdfSourceRepository pdfs;
  late ReleaseCopier copier;
  late CopyUpdater updater;
  late List<String> downloaded;

  setUp(() {
    studysets = StudysetRepository(FakeStudysetGateway());
    cards = CardRepository(FakeCardGateway());
    final notes = NoteRepository(FakeNoteGateway());
    final paths = LearningPathRepository(FakeLearningPathGateway());
    tags = TagRepository(
      FakeTagGateway(),
      cardChanges: cards.changes,
      noteChanges: notes.changes,
      pathChanges: paths.changes,
    );
    final assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    pdfs = fakePdfSources(FakePdfSourceGateway(), assets);
    copier = ReleaseCopier(studysets, cards, notes, paths, pdfs, tags, assets);
    updater = CopyUpdater(studysets, cards, notes, paths, pdfs, tags, assets);
    downloaded = [];
  });

  Future<Uint8List> fileOf(String sha256) async {
    downloaded.add(sha256);
    return book;
  }

  Future<String> copyOf(PublishedRelease release) => copier.copy(
    release,
    location: 'halkyon.eu/@alice/japanese',
    fileOf: fileOf,
  );

  Future<Card> cardFrom(String rootId, String item) async {
    for (final studyset in await studysets.all()) {
      for (final card in await cards.cardsOf(studyset.id)) {
        if (card.content.published?.item == item) {
          return card;
        }
      }
    }
    throw StateError('No card from $item.');
  }

  test(
    'counts what a release would bring, from the one the copy took',
    () async {
      final v1 = japanese(
        1,
        cards: {
          'cat': ('猫', 'cat', []),
          'dog': ('犬', 'dog', []),
          'gone': ('去', 'gone', []),
        },
      );
      final root = await copyOf(v1);

      final update = await updater.plan(
        root,
        v1,
        japanese(
          2,
          cards: {
            'cat': ('猫', 'a cat', []),
            'dog': ('犬', 'dog', []),
            'new': ('新', 'new', []),
          },
        ),
      );

      expect(
        update,
        const CopyUpdate(version: 2, changed: 1, added: 1, withdrawn: 1),
      );
    },
  );

  test('what only the release changed comes in, what the learner changed '
      'stays, and a side both changed is a conflict to settle', () async {
    final v1 = japanese(
      1,
      cards: {
        'cat': ('猫', 'cat', []),
        'dog': ('犬', 'dog', []),
        'fish': ('魚', 'fish', []),
      },
    );
    final root = await copyOf(v1);
    // The learner writes the dog's front in kana, and the fish's back.
    final dog = await cardFrom(root, 'dog');
    await cards.save(
      dog,
      dog.content.withField(CardField.front, RichContent.plain('いぬ')),
    );
    final fish = await cardFrom(root, 'fish');
    await cards.save(
      fish,
      fish.content.withField(CardField.back, RichContent.plain('a fish')),
    );

    final toSettle = await updater.take(
      root,
      v1,
      japanese(
        2,
        cards: {
          'cat': ('猫', 'a cat', []),
          'dog': ('犬', 'a dog', []),
          'fish': ('魚', 'the fish', []),
        },
      ),
      fileOf: fileOf,
    );

    expect(toSettle, 1);
    final cat = await cardFrom(root, 'cat');
    expect(cat.content.back.plainText, 'a cat');
    expect(cat.content.published?.version, 2);
    final dogNow = await cardFrom(root, 'dog');
    expect(dogNow.content.front.plainText, 'いぬ');
    expect(dogNow.content.back.plainText, 'a dog');
    expect(dogNow.hasConflict, isFalse);
    expect((await cardFrom(root, 'fish')).conflicts.keys, [CardField.back]);
  });

  test('new items come in where they belong; what the author withdrew '
      'stays, marked; what the learner deleted stays deleted', () async {
    final v1 = japanese(
      1,
      cards: {'cat': ('猫', 'cat', []), 'gone': ('去', 'gone', [])},
      kanjiCards: {'one': ('一', 'one', [])},
    );
    final root = await copyOf(v1);
    final kanji = (await studysets.all()).singleWhere(
      (studyset) => studyset.parentId == root,
    );
    await cards.delete(await cardFrom(root, 'cat'));
    // The learner deleted Kanji: what comes new in it doesn't come.
    await cards.delete(await cardFrom(root, 'one'));
    await studysets.delete(kanji.id);

    await updater.take(
      root,
      v1,
      japanese(
        2,
        cards: {'cat': ('猫', 'a cat', []), 'new': ('新', 'new', [])},
        kanjiCards: {'one': ('一', 'one', []), 'two': ('二', 'two', [])},
      ),
      fileOf: fileOf,
    );

    final inRoot = await cards.cardsOf(root);
    expect(
      [for (final card in inRoot) card.content.published?.item],
      [
        'gone',
        'new',
      ],
    );
    final gone = inRoot.first;
    expect(gone.content.published?.withdrawn, isTrue);
    expect(gone.content.published?.version, 2);
    expect(gone.content.back.plainText, 'gone');
    expect(
      (await studysets.all()).where((studyset) => studyset.parentId == root),
      isEmpty,
    );
  });

  test('a new studyset comes with what is in it', () async {
    final v1 = japanese(1, withKanji: false);
    final root = await copyOf(v1);

    await updater.take(
      root,
      v1,
      japanese(2, kanjiCards: {'one': ('一', 'one', [])}),
      fileOf: fileOf,
    );

    final kanji = (await studysets.all()).singleWhere(
      (studyset) => studyset.parentId == root,
    );
    expect(kanji.content.title, 'Kanji');
    expect(kanji.content.published?.item, 'kanji');
    expect((await cards.cardsOf(kanji.id)).single.content.front.plainText, '一');
  });

  test("exam plans the release brings name the copy's studysets; the exam "
      'the learner prepares for stays theirs', () async {
    final v1 = japanese(1);
    final root = await copyOf(v1);
    final copy = (await studysets.all()).singleWhere((s) => s.id == root);
    final exam = ExamChoice(plan: 'auto:jlpt:1', date: DateTime(2026, 12, 6));
    await studysets.updateContent(root, copy.content.withExam(exam));

    await updater.take(
      root,
      v1,
      japanese(
        2,
        examPlans: const [
          ExamPlan(id: 'kanji-test', name: 'Kanji test', topics: ['kanji']),
        ],
      ),
      fileOf: fileOf,
    );

    final all = await studysets.all();
    final now = all.singleWhere((s) => s.id == root);
    final kanji = all.singleWhere((s) => s.parentId == root);
    expect(now.content.examPlans, [
      ExamPlan(id: 'kanji-test', name: 'Kanji test', topics: [kanji.id]),
    ]);
    expect(now.content.exam, exam);
  });

  test("the author's later changes to an exam plan come in, a topic new in "
      "the release named by the copy's studyset", () async {
    final v1 = japanese(
      1,
      examPlans: const [
        ExamPlan(
          id: 'kanji-test',
          name: 'Kanji test',
          topics: ['kanji'],
          tags: ['JLPT-N5'],
        ),
      ],
    );
    final root = await copyOf(v1);

    await updater.take(
      root,
      v1,
      japanese(
        2,
        withGrammar: true,
        examPlans: const [
          ExamPlan(
            id: 'kanji-test',
            name: 'Kanji and grammar test',
            topics: ['kanji', 'grammar'],
            tags: ['JLPT-N5'],
          ),
        ],
      ),
      fileOf: fileOf,
    );

    final all = await studysets.all();
    String titled(String title) =>
        all.singleWhere((s) => s.content.title == title).id;
    expect(all.singleWhere((s) => s.id == root).content.examPlans, [
      ExamPlan(
        id: 'kanji-test',
        name: 'Kanji and grammar test',
        topics: [titled('Kanji'), titled('Grammar')],
        tags: const ['JLPT-N5'],
      ),
    ]);
  });

  test("the learner's own change to an exam plan stays theirs", () async {
    const plan = ExamPlan(
      id: 'kanji-test',
      name: 'Kanji test',
      topics: ['kanji'],
      tags: ['JLPT-N5'],
    );
    final v1 = japanese(1, examPlans: const [plan]);
    final root = await copyOf(v1);
    final copy = (await studysets.all()).singleWhere((s) => s.id == root);
    final mine = ExamPlan(
      id: 'kanji-test',
      name: 'My kanji test',
      topics: copy.content.examPlans.single.topics,
      tags: const ['JLPT-N5'],
    );
    await studysets.updateContent(root, copy.content.withExamPlans([mine]));

    await updater.take(
      root,
      v1,
      japanese(
        2,
        description: 'From N5 to N3.',
        examPlans: const [
          ExamPlan(
            id: 'kanji-test',
            name: 'Kanji exam',
            topics: ['kanji'],
            tags: ['JLPT-N5'],
          ),
        ],
      ),
      fileOf: fileOf,
    );

    final now = (await studysets.all()).singleWhere((s) => s.id == root);
    expect(now.content.examPlans, [mine]);
    expect(now.content.description.plainText, 'From N5 to N3.');
  });

  test("a studyset's or PDF's fields the learner changed stay theirs; the "
      "copy says it holds the newer release; files it has aren't fetched "
      'again', () async {
    final v1 = japanese(1);
    final root = await copyOf(v1);
    final copy = (await studysets.all()).singleWhere((s) => s.id == root);
    await studysets.updateContent(
      root,
      copy.content.copyWith(title: 'My Japanese'),
    );
    final pdf = (await pdfs.sourcesOf(root)).single;
    await pdfs.setDeadline(
      pdf.id,
      const ReadingDeadline(
        targetPage: 10,
        due: (year: 2026, month: 11, day: 1),
      ),
    );
    downloaded.clear();

    await updater.take(
      root,
      v1,
      japanese(2, description: 'From N5 to N3.', bookTitle: 'The book'),
      fileOf: fileOf,
    );

    final now = (await studysets.all()).singleWhere((s) => s.id == root);
    expect(now.content.title, 'My Japanese');
    expect(now.content.description.plainText, 'From N5 to N3.');
    expect(now.content.published?.version, 2);
    expect(now.content.publishedAt, 'halkyon.eu/@alice/japanese');
    final book = (await pdfs.sourcesOf(root)).single;
    expect(book.content.title, 'The book');
    expect(book.content.deadline?.targetPage, 10);
    expect(downloaded, isEmpty);
  });

  test("the release's tags come and go; the learner's own stay", () async {
    final v1 = japanese(
      1,
      cards: {
        'cat': ('猫', 'cat', ['Noun', 'N5']),
      },
    );
    final root = await copyOf(v1);
    final cat = await cardFrom(root, 'cat');
    final mine = await tags.create('Animals');
    final tagging = await tags.read();
    await tags.setTagsOf(cat.id, {
      ...{for (final tag in tagging.of(cat.id)) tag.id},
      mine,
    });

    await updater.take(
      root,
      v1,
      japanese(
        2,
        cards: {
          'cat': ('猫', 'cat', ['Noun', 'JLPT-N5']),
        },
      ),
      fileOf: fileOf,
    );

    expect(
      [for (final tag in (await tags.read()).of(cat.id)) tag.name]..sort(),
      ['Animals', 'JLPT-N5', 'Noun'],
    );
  });

  test("what is tied to a page of a PDF stays tied to the copy's PDF when "
      'the release changes it, and what a release ties to a PDF it brings '
      'is tied to the one made of it', () async {
    PublishedRelease release(int version) {
      final base = japanese(version);
      Map<String, Object?> page(String id, String back, String pdf) =>
          sortedKeys({
            'id': id,
            'position': 'a5',
            'tags': const <String>[],
            'payload': json(
              encodeCardPayload(
                CardContent(
                  front: RichContent.plain(id),
                  back: RichContent.plain(back),
                  source: (pdfId: pdf, page: 3),
                ),
              ),
            ),
          });
      return PublishedRelease(
        publicId: base.publicId,
        version: version,
        items: {
          ...base.items,
          'cards/page.json': page(
            'page',
            version == 1 ? 'is' : 'is, politely',
            'book',
          ),
          if (version > 1) ...{
            'pdfs/workbook.json': sortedKeys({
              'id': 'workbook',
              'position': 'a1',
              'payload': json(
                encodePdfSourcePayload(
                  const PdfSourceContent(
                    title: 'Workbook',
                    fileName: 'workbook.pdf',
                    assetId: bookAsset,
                  ),
                ),
              ),
            }),
            'cards/drill.json': page('drill', 'a drill', 'workbook'),
          },
        },
      );
    }

    final v1 = release(1);
    final root = await copyOf(v1);
    await updater.take(root, v1, release(2), fileOf: fileOf);

    final copied = await pdfs.sourcesOf(root);
    String pdfTitled(String title) =>
        copied.singleWhere((pdf) => pdf.content.title == title).id;
    final page = await cardFrom(root, 'page');
    expect(page.content.back.plainText, 'is, politely');
    expect(page.content.source, (pdfId: pdfTitled('A book'), page: 3));
    expect(
      (await cardFrom(root, 'drill')).content.source,
      (pdfId: pdfTitled('Workbook'), page: 3),
    );
  });
}
