import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/explore/data/release_copier.dart';
import 'package:halkyone_halkyon_core/feature/explore/model/published_release.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_step_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_payload.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_payload.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_plan.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';

/// The JSON a synced [payload] holds.
Map<String, Object?> json(ByteData payload) =>
    jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
        as Map<String, Object?>;

/// An item's file as a release holds it.
Map<String, Object?> item(
  String id,
  ByteData payload, {
  String position = 'a0',
  List<String>? tags,
  String? kind,
}) => {
  'id': id,
  'position': position,
  'tags': ?tags,
  'kind': ?kind,
  'payload': json(payload),
};

const imageAsset = '0192aaaa-0000-7000-8000-000000000001';
const bookAsset = '0192aaaa-0000-7000-8000-000000000002';
final image = Uint8List.fromList(utf8.encode('an image'));
final book = Uint8List.fromList(utf8.encode('%PDF-1.7 a book'));

void main() {
  late StudysetRepository studysets;
  late CardRepository cards;
  late NoteRepository notes;
  late LearningPathRepository paths;
  late PdfSourceRepository pdfs;
  late TagRepository tags;
  late AssetRepository assets;
  late ReleaseCopier copier;
  late FakeTagGateway tagGateway;

  setUp(() {
    studysets = StudysetRepository(FakeStudysetGateway());
    cards = CardRepository(FakeCardGateway());
    notes = NoteRepository(FakeNoteGateway());
    paths = LearningPathRepository(FakeLearningPathGateway());
    tagGateway = FakeTagGateway();
    tags = TagRepository(
      tagGateway,
      cardChanges: cards.changes,
      noteChanges: notes.changes,
      pathChanges: paths.changes,
    );
    assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    pdfs = fakePdfSources(FakePdfSourceGateway(), assets);
    copier = ReleaseCopier(studysets, cards, notes, paths, pdfs, tags, assets);
  });

  CardContent card(String front, String back) => CardContent(
    front: RichContent.plain(front),
    back: RichContent.plain(back),
  );

  /// Release 3 of a Japanese studyset holding Kanji, as the instance gives
  /// it out: cards in both (the second out of order, tagged; one showing an
  /// image), a note, a path of two steps, and a PDF in Kanji.
  PublishedRelease japanese() => PublishedRelease(
    publicId: 'publication-1',
    version: 3,
    items: {
      'studyset.json': item(
        'japanese',
        encodeStudysetPayload(
          StudysetContent(
            title: 'Japanese',
            description: RichContent.plain('From N5 on.'),
            license: 'CC-BY-SA-4.0',
            licenseHolder: 'Alice',
          ),
        ),
      ),
      'kanji/studyset.json': item(
        'kanji',
        encodeStudysetPayload(StudysetContent.titled('Kanji')),
        position: 'a1',
      ),
      'cards/second.json': item(
        'second',
        encodeCardPayload(card('犬', 'dog')),
        position: 'a1',
        tags: ['JLPT-N5', 'Noun'],
      ),
      'cards/first.json': item(
        'first',
        encodeCardPayload(card('猫', 'cat')),
        tags: ['JLPT-N5'],
      ),
      'kanji/cards/pictured.json': item(
        'pictured',
        encodeCardPayload(
          CardContent(
            front: RichContent({
              'document': {
                'type': 'page',
                'children': [
                  {
                    'type': 'image',
                    'data': {'url': assetUrl(imageAsset)},
                  },
                ],
              },
            }),
            back: RichContent.plain('絵'),
          ),
        ),
      ),
      'notes/particles.json': item(
        'particles',
        encodeNotePayload(
          NoteContent(title: 'Particles', body: RichContent.plain('は')),
        ),
        tags: ['Grammar'],
      ),
      'paths/hiragana/path.json': item(
        'hiragana',
        encodeLearningPathPayload(LearningPathContent.titled('Hiragana')),
      ),
      'paths/hiragana/steps/two.json': item(
        'two',
        encodeStepPayload(
          StepContent.empty(StepKind.info).withField(StepField.title, 'い'),
        ),
        position: 'a1',
        kind: 'info',
      ),
      'paths/hiragana/steps/one.json': item(
        'one',
        encodeStepPayload(
          StepContent.empty(StepKind.info).withField(StepField.title, 'あ'),
        ),
        kind: 'info',
      ),
      'kanji/pdfs/book.json': item(
        'book',
        encodePdfSourcePayload(
          const PdfSourceContent(
            title: 'A book',
            fileName: 'book.pdf',
            assetId: bookAsset,
            pageCount: 12,
          ),
        ),
      ),
      'files.json': {
        imageAsset: {
          'sha256': 'image-hash',
          'mimeType': 'image/png',
          'size': image.length,
          'payload': {'schemaVersion': 1, 'fileName': 'cat.png'},
        },
        bookAsset: {
          'sha256': 'book-hash',
          'mimeType': 'application/pdf',
          'size': book.length,
          'payload': {'schemaVersion': 1, 'fileName': 'book.pdf'},
        },
      },
    },
    files: const ['image-hash', 'book-hash'],
  );

  Future<Uint8List> fileOf(String sha256) async =>
      sha256 == 'image-hash' ? image : book;

  test("a copy is the person's own studysets, each item knowing where it "
      'came from', () async {
    final progress = <double>[];

    final id = await copier.copy(
      japanese(),
      location: 'halkyon.eu/@alice/japanese',
      fileOf: fileOf,
      onProgress: progress.add,
    );

    final all = await studysets.all();
    final root = all.singleWhere((studyset) => studyset.id == id);
    expect(root.parentId, isNull);
    expect(root.content.title, 'Japanese');
    expect(root.content.license, 'CC-BY-SA-4.0');
    expect(
      root.content.published,
      const PublishedRef(
        publication: 'publication-1',
        item: 'japanese',
        version: 3,
      ),
    );
    expect(root.content.publishedAt, 'halkyon.eu/@alice/japanese');
    final kanji = all.singleWhere((studyset) => studyset.parentId == id);
    expect(kanji.content.published?.item, 'kanji');
    expect(kanji.content.publishedAt, isNull);
    expect(progress.last, 1);
  });

  test(
    "its exam plans come along, their topics the copy's own studysets",
    () async {
      final release = japanese();
      final withPlans = PublishedRelease(
        publicId: release.publicId,
        version: release.version,
        items: {
          ...release.items,
          'studyset.json': item(
            'japanese',
            encodeStudysetPayload(
              StudysetContent.titled('Japanese').withExamPlans(const [
                ExamPlan(
                  id: 'kanji-test',
                  name: 'Kanji test',
                  topics: ['kanji'],
                  tags: ['JLPT-N5'],
                ),
              ]),
            ),
          ),
        },
        files: release.files,
      );

      final id = await copier.copy(
        withPlans,
        location: 'halkyon.eu/@alice/japanese',
        fileOf: fileOf,
        onProgress: (_) {},
      );

      final all = await studysets.all();
      final root = all.singleWhere((studyset) => studyset.id == id);
      final kanji = all.singleWhere((studyset) => studyset.parentId == id);
      expect(root.content.examPlans, [
        ExamPlan(
          id: 'kanji-test',
          name: 'Kanji test',
          topics: [kanji.id],
          tags: const ['JLPT-N5'],
        ),
      ]);
      expect(root.content.exam, isNull);
    },
  );

  test("cards come in their order with their tags by name, the person's "
      'own tag of a name taken', () async {
    final noun = await tags.create('noun');

    final id = await copier.copy(
      japanese(),
      location: 'halkyon.eu/@alice/japanese',
      fileOf: fileOf,
    );

    final copied = await cards.cardsOf(id);
    expect(
      [for (final card in copied) card.content.front.plainText],
      [
        '猫',
        '犬',
      ],
    );
    expect(
      copied.first.content.published,
      const PublishedRef(
        publication: 'publication-1',
        item: 'first',
        version: 3,
      ),
    );
    final tagging = await tags.read();
    expect(
      [for (final tag in tagging.of(copied.last.id)) tag.name]..sort(),
      ['JLPT-N5', 'noun'],
    );
    expect(tagging.of(copied.last.id).map((tag) => tag.id), contains(noun));
  });

  test("a release's tags are written with one read of the tags for each "
      'studyset, not one for each tag: a language has dozens, and each read '
      "takes in every card's tags", () async {
    final release = PublishedRelease(
      publicId: 'publication-1',
      version: 1,
      items: {
        'studyset.json': item(
          'root',
          encodeStudysetPayload(StudysetContent.titled('Words')),
        ),
        for (var index = 0; index < 40; index++)
          'cards/card-$index.json': item(
            'card-$index',
            encodeCardPayload(card('$index', 'number $index')),
            position: 'a${index.toString().padLeft(2, '0')}',
            tags: ['Tag $index', 'Numbers'],
          ),
      },
    );
    final before = tagGateway.cardTagReads;

    final id = await copier.copy(
      release,
      location: 'halkyon.eu/@alice/words',
      fileOf: fileOf,
    );

    expect(tagGateway.cardTagReads - before, lessThanOrEqualTo(4));
    final tagging = await tags.read();
    final copied = await cards.cardsOf(id);
    expect(
      {
        for (final card in copied)
          for (final tag in tagging.of(card.id)) tag.name,
      },
      hasLength(41),
    );
  });

  test("the files its content names become the person's own", () async {
    final id = await copier.copy(
      japanese(),
      location: 'halkyon.eu/@alice/japanese',
      fileOf: fileOf,
    );

    final kanji = (await studysets.all()).singleWhere(
      (studyset) => studyset.parentId == id,
    );
    final pictured = (await cards.cardsOf(kanji.id)).single;
    final assetId = pictured.content.front.assetIds.single;
    expect(assetId, isNot(imageAsset));
    expect((await assets.fileOf(assetId))!.bytes, image);
    final pdf = (await pdfs.sourcesOf(kanji.id)).single;
    expect(pdf.content.title, 'A book');
    expect(pdf.content.pageCount, 12);
    expect(pdf.content.published?.item, 'book');
    expect((await assets.fileOf(pdf.content.assetId))!.bytes, book);
  });

  test('a Markdown file is copied as Markdown (decided 10 Nov 2026)', () async {
    final release = japanese();
    final id = await copier.copy(
      PublishedRelease(
        publicId: release.publicId,
        version: release.version,
        items: {
          ...release.items,
          'pdfs/grammar.json': item(
            'grammar',
            encodePdfSourcePayload(
              const PdfSourceContent(
                title: 'Grammar',
                fileName: 'grammar.md',
                assetId: bookAsset,
                kind: FileKind.markdown,
              ),
            ),
          ),
        },
        files: release.files,
      ),
      location: 'halkyon.eu/@alice/japanese',
      fileOf: fileOf,
    );

    final grammar = (await pdfs.sourcesOf(id)).single;
    expect(grammar.content.kind, FileKind.markdown);
    expect(grammar.content.published?.item, 'grammar');
  });

  test('a web source is copied with its title, address and key '
      "(Halkyon's ADR 0047, D8)", () async {
    final release = japanese();
    final id = await copier.copy(
      PublishedRelease(
        publicId: release.publicId,
        version: release.version,
        items: {
          ...release.items,
          'pdfs/go.json': item(
            'go',
            encodePdfSourcePayload(
              PdfSourceContent.web(
                title: 'Learning Go',
                address: 'https://example.org/go/',
                key: 'isbn:9781098139292',
              ),
            ),
          ),
        },
        files: release.files,
      ),
      location: 'halkyon.eu/@alice/japanese',
      fileOf: fileOf,
    );

    final go = (await pdfs.sourcesOf(id)).single;
    expect(go.content.kind, FileKind.web);
    expect(go.content.address, 'https://example.org/go/');
    expect(go.content.key, 'isbn:9781098139292');
    expect(go.content.published?.item, 'go');
  });

  test("a card or note tied to a page of the release's PDF is tied to the "
      'PDF made of it', () async {
    final release = japanese();
    final id = await copier.copy(
      PublishedRelease(
        publicId: release.publicId,
        version: release.version,
        items: {
          ...release.items,
          'kanji/cards/page.json': item(
            'page',
            encodeCardPayload(
              CardContent(
                front: RichContent.plain('本'),
                back: RichContent.plain('book'),
                source: (pdfId: 'book', page: 2),
              ),
            ),
            position: 'a5',
          ),
          'kanji/notes/reading.json': item(
            'reading',
            encodeNotePayload(
              NoteContent(
                body: RichContent.plain('Chapter 1'),
                source: (pdfId: 'book', page: 2),
              ),
            ),
          ),
        },
        files: release.files,
      ),
      location: 'halkyon.eu/@alice/japanese',
      fileOf: fileOf,
    );

    final kanji = (await studysets.all()).singleWhere(
      (studyset) => studyset.parentId == id,
    );
    final pdf = (await pdfs.sourcesOf(kanji.id)).single;
    final page = (await cards.cardsOf(
      kanji.id,
    )).singleWhere((card) => card.content.front.plainText == '本');
    expect(page.content.source, (pdfId: pdf.id, page: 2));
    expect(
      (await notes.notesOf(kanji.id)).single.content.source,
      (pdfId: pdf.id, page: 2),
    );
  });

  test('notes and learning paths, steps in their order', () async {
    final id = await copier.copy(
      japanese(),
      location: 'halkyon.eu/@alice/japanese',
      fileOf: fileOf,
    );

    final note = (await notes.notesOf(id)).single;
    expect(note.content.title, 'Particles');
    expect(note.content.published?.item, 'particles');
    expect(
      [
        for (final tag in (await tags.read()).ofNote(note.id)) tag.name,
      ],
      ['Grammar'],
    );
    final path = (await paths.pathsOf(id)).single;
    expect(path.content.published?.item, 'hiragana');
    expect(
      [
        for (final step in await paths.stepsOf(path.id)) step.content.title,
      ],
      ['あ', 'い'],
    );
  });

  test("a release this app can't read all of is not copied at all", () async {
    final newer = japanese();
    final items = {
      ...newer.items,
      'cards/future.json': {
        'id': 'future',
        'position': 'a2',
        'payload': {'schemaVersion': cardSchemaVersion + 1, 'type': 'hologram'},
      },
    };

    await expectLater(
      copier.copy(
        PublishedRelease(
          publicId: newer.publicId,
          version: newer.version,
          items: items,
          files: newer.files,
        ),
        location: 'halkyon.eu/@alice/japanese',
        fileOf: fileOf,
      ),
      throwsA(isA<ReleaseUnreadable>()),
    );
    expect(await studysets.all(), isEmpty);
  });
}
