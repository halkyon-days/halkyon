import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/sync/archive_ids.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/explore/data/release_copier.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_step_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_importer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/studyset_deletions.dart';

import '../../support/fake_device_dictionaries.dart';
import '../../support/fake_dictionary_gateway.dart';
import '../../support/fake_path_answer_gateway.dart';
import '../../support/fake_review_gateway.dart';

/// The JSON a synced [payload] holds.
Map<String, Object?> json(ByteData payload) =>
    jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
        as Map<String, Object?>;

/// [files] (paths and their JSON or bytes) as a `.zip`.
Uint8List zip(Map<String, Object> files) {
  final archive = Archive();
  for (final MapEntry(key: path, value: content) in files.entries) {
    archive.add(
      ArchiveFile.bytes(
        path,
        content is Uint8List ? content : utf8.encode(jsonEncode(content)),
      ),
    );
  }
  return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
}

/// A Japanese studyset with Vocabulary inside: a card of its own, a word
/// named by its JMdict entry, one naming an entry the instance doesn't
/// hold, and reviews of the first two. [id] its top's, another for each
/// studyset of a library, as a library's are.
Map<String, Object> japanese({int format = 1, String id = 'japanese'}) => {
  'archive.json': {'format': format},
  'studyset.json': {
    'id': id,
    'position': 'a0',
    'payload': json(
      encodeStudysetPayload(
        StudysetContent(
          title: 'Japanese',
          description: RichContent.empty(),
          license: 'CC-BY-NC-SA-4.0',
        ),
      ),
    ),
  },
  'vocabulary/studyset.json': {
    'id': 'vocabulary',
    'position': 'a0',
    'payload': json(
      encodeStudysetPayload(StudysetContent.titled('Vocabulary')),
    ),
  },
  'cards/own.json': {
    'id': 'own',
    'position': 'a0',
    'tags': ['Kana'],
    'payload': json(
      encodeCardPayload(
        CardContent(
          front: RichContent.plain('あ'),
          back: RichContent.plain('a'),
        ),
      ),
    ),
  },
  'vocabulary/cards/table.json': {
    'id': 'table',
    'position': 'a0',
    'entry': {'source': 'jmdict', 'language': 'en', 'id': '1078630'},
  },
  'vocabulary/cards/gone.json': {
    'id': 'gone',
    'position': 'a1',
    'entry': {'source': 'jmdict', 'language': 'en', 'id': '404'},
  },
  'reviews.json': [
    {'card': 'own', 'rating': 3, 'reviewedAt': '2026-06-09T11:11:08Z'},
    {
      'card': 'table',
      'rating': 1,
      'reviewedAt': '2026-06-10T08:00:00Z',
      'durationMs': 4200,
    },
    {'card': 'gone', 'rating': 4, 'reviewedAt': '2026-06-11T08:00:00Z'},
  ],
};

void main() {
  group('reading', () {
    test('an archive says what it holds', () {
      final archive = readArchive(zip(japanese()));

      expect(archive.studysets, 2);
      expect(archive.cards, 3);
      expect(archive.reviews, hasLength(3));
      expect(archive.reviews[1].durationMs, 4200);
      expect(archive.reviews[1].reviewedAt, DateTime.utc(2026, 6, 10, 8));
      expect(archive.reviews.first.mode, 'review');
    });

    test('refuses a file that is no zip, a zip without archive.json, a '
        'newer format and reviews it cannot read', () {
      Matcher refused(ArchiveProblem problem) => throwsA(
        isA<ArchiveUnreadable>().having((e) => e.problem, 'problem', problem),
      );

      expect(
        () => readArchive(Uint8List.fromList(utf8.encode('not a zip'))),
        refused(ArchiveProblem.notAnArchive),
      );
      expect(
        () => readArchive(zip({...japanese()}..remove('archive.json'))),
        refused(ArchiveProblem.notAnArchive),
      );
      expect(
        () => readArchive(zip(japanese(format: 2))),
        refused(ArchiveProblem.newerFormat),
      );
      expect(
        () => readArchive(
          zip({
            ...japanese(),
            'reviews.json': [
              {'card': 'own', 'rating': 7, 'reviewedAt': '2026-06-09'},
            ],
          }),
        ),
        refused(ArchiveProblem.unreadable),
      );
      for (final unreadable in <Map<String, Object>>[
        {
          'archive.json': {'format': 1, 'tags': 'Kana'},
        },
        {
          'pdfs/book.json': {
            'id': 'book',
            'readings': [
              {'readAt': 'yesterday', 'kind': 'reached', 'page': 3},
            ],
          },
        },
        {
          'paths/drill/steps/go.json': {
            'id': 'go',
            'answers': [
              {'answeredAt': '2026-06-09T10:00:00Z', 'outcome': 1},
            ],
          },
        },
      ]) {
        expect(
          () => readArchive(zip({...japanese(), ...unreadable})),
          refused(ArchiveProblem.unreadable),
          reason: '$unreadable',
        );
      }
    });

    test('reads the progress kept where v0.17.0 leaves it alone: tags in '
        'their colours, archived and starred studysets, answers to steps '
        'and pages read', () {
      final archive = readArchive(
        zip({
          ...japanese(),
          'archive.json': {
            'format': 1,
            'tags': [
              {'name': 'Kana', 'color': 'copper'},
              {'name': 'あかね噺 S1 E1', 'color': 'cobalt', 'origin': 'jellyfin'},
            ],
          },
          'vocabulary/studyset.json': {
            ...japanese()['vocabulary/studyset.json']! as Map<String, Object?>,
            'archived': true,
            'starred': true,
          },
          'pdfs/book.json': {
            'id': 'book',
            'readings': [
              {'readAt': '2026-06-09T10:00:00Z', 'kind': 'reached', 'page': 3},
            ],
          },
          'paths/drill/steps/go.json': {
            'id': 'go',
            'answers': [
              {'answeredAt': '2026-06-09T11:00:00Z', 'outcome': 'continued'},
            ],
          },
        }),
      );

      expect(archive.tags, [
        (name: 'Kana', colorName: 'copper', fromJellyfin: false),
        (name: 'あかね噺 S1 E1', colorName: 'cobalt', fromJellyfin: true),
      ]);
      expect(archive.archived, {'vocabulary'});
      expect(archive.starred, {'vocabulary'});
      expect(archive.readings, [
        (
          pdf: 'book',
          readAt: DateTime.utc(2026, 6, 9, 10),
          kind: 'reached',
          page: 3,
        ),
      ]);
      expect(archive.answers, [
        (
          step: 'go',
          answeredAt: DateTime.utc(2026, 6, 9, 11),
          outcome: 'continued',
          answer: null,
        ),
      ]);
    });
  });

  group('importing', () {
    late CardRepository cards;
    late StudysetRepository studysets;
    late TagRepository tags;
    late ReviewRepository reviews;
    late LearningPathRepository paths;
    late NoteRepository notes;
    late PdfSourceRepository pdfs;
    late AssetRepository assets;
    late FakeAssetGateway assetRows;
    late FakeReviewGateway reviewRows;
    late ArchiveImporter importer;

    setUp(() {
      studysets = StudysetRepository(FakeStudysetGateway());
      cards = CardRepository(FakeCardGateway());
      notes = NoteRepository(FakeNoteGateway());
      paths = LearningPathRepository(FakeLearningPathGateway());
      tags = TagRepository(
        FakeTagGateway(),
        cardChanges: cards.changes,
        noteChanges: notes.changes,
        pathChanges: paths.changes,
      );
      assetRows = FakeAssetGateway();
      assets = AssetRepository(
        assetRows,
        FakeFileServerGateway(),
        MemoryFileCache(),
        FakeAssetSealing(),
      );
      pdfs = fakePdfSources(FakePdfSourceGateway(), assets);
      reviewRows = FakeReviewGateway();
      reviews = ReviewRepository(reviewRows);
      importer = ArchiveImporter(
        ReleaseCopier(studysets, cards, notes, paths, pdfs, tags, assets),
        DictionaryRepository(
          FakeDictionaryGateway(
            words: [
              word(
                '1078630',
                'テーブル',
                glosses: ['table'],
                labels: ['common', 'jlpt:n5'],
                pos: ['n'],
                version: 'v1',
              ),
            ],
          ),
          noDeviceDictionaries(),
        ),
        reviews,
        PathProgressRepository(FakePathAnswerGateway()),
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
    });

    group('aborted (decided 9 Nov 2026)', () {
      final kept = Uint8List.fromList(utf8.encode('a picture the person has'));
      final brought = Uint8List.fromList(utf8.encode('a picture it brings'));
      String hashOf(Uint8List bytes) => sha256.convert(bytes).toString();

      /// [japanese] with both pictures among its files.
      Map<String, Object> withFiles() => {
        ...japanese(),
        'files.json': {
          'kept': {
            'sha256': hashOf(kept),
            'mimeType': 'image/png',
            'payload': {'schemaVersion': 1, 'fileName': 'kept.png'},
          },
          'brought': {
            'sha256': hashOf(brought),
            'mimeType': 'image/png',
            'payload': {'schemaVersion': 1, 'fileName': 'brought.png'},
          },
        },
        'files/${hashOf(kept)}': kept,
        'files/${hashOf(brought)}': brought,
      };

      test('goes through its steps in order, to the whole', () async {
        final seen = <WorkProgress<ArchiveImportStage>>[];
        await importer.import(
          readArchive(zip(withFiles())),
          onProgress: seen.add,
        );

        expect(
          {for (final progress in seen) progress.stage}.toList(),
          ArchiveImportStage.values,
        );
        expect(seen.every((progress) => progress.steps == 3), isTrue);
        for (final (i, progress) in seen.indexed.skip(1)) {
          expect(
            progress.fraction,
            greaterThanOrEqualTo(seen[i - 1].fraction),
            reason: '$progress after ${seen[i - 1]}',
          );
        }
        final files = seen.lastWhere(
          (progress) => progress.stage == ArchiveImportStage.files,
        );
        expect((files.done, files.total), (2, 2));
        expect(seen.last.percent, 100);
      });

      test(
        'deletes everything it wrote, not the file the person had',
        () async {
          final own = await studysets.create(StudysetContent.titled('Own'));
          final ownFile = await assets.add(
            kept,
            fileName: 'mine.png',
            mimeType: 'image/png',
            studysetId: own,
          );
          final abort = AbortSignal();

          await expectLater(
            importer.import(
              readArchive(zip(withFiles())),
              abort: abort,
              onProgress: (progress) {
                if (progress.stage == ArchiveImportStage.content &&
                    progress.done >= 2) {
                  abort.abort();
                }
              },
            ),
            throwsA(isA<WorkAborted>()),
          );

          expect([for (final s in await studysets.withDeleted()) s.id], [own]);
          expect(await cards.allCards(), isEmpty);
          expect([for (final row in await assetRows.all()) row.id], [ownFile]);
        },
      );

      test(
        'in its last step, deletes the cards its reviews were written for',
        () async {
          final abort = AbortSignal();

          await expectLater(
            importer.import(
              readArchive(zip(japanese())),
              abort: abort,
              onProgress: (progress) {
                // Once its first part, the reviews, is written.
                if (progress.stage == ArchiveImportStage.progress &&
                    progress.within > 0) {
                  abort.abort();
                }
              },
            ),
            throwsA(isA<WorkAborted>()),
          );

          // The reviews written go with their cards: the card gateway
          // deletes them with the card (ADR 0044, D26), which the fakes
          // don't.
          expect(await studysets.withDeleted(), isEmpty);
          expect(await cards.allCards(), isEmpty);
        },
      );

      test('failing midway, deletes everything it wrote, as aborted '
          '(11 Nov 2026)', () async {
        final own = await studysets.create(StudysetContent.titled('Own'));
        final ownFile = await assets.add(
          kept,
          fileName: 'mine.png',
          mimeType: 'image/png',
          studysetId: own,
        );
        reviewRows.failWrites = Exception('the disk is full');

        await expectLater(
          importer.import(readArchive(zip(withFiles()))),
          throwsA(isA<Exception>()),
        );

        expect([for (final s in await studysets.withDeleted()) s.id], [own]);
        expect(await cards.allCards(), isEmpty);
        expect([for (final row in await assetRows.all()) row.id], [ownFile]);
      });

      test('asked once all of it is written, it is done', () async {
        final abort = AbortSignal();

        final imported = await importer.import(
          readArchive(zip(japanese())),
          abort: abort,
          onProgress: (progress) {
            if (progress.percent == 100) {
              abort.abort();
            }
          },
        );

        expect(
          [for (final s in await studysets.all()) s.id],
          contains(imported.studysetId),
        );
      });
    });

    test('an archive this app cannot read all of writes nothing, not even '
        'the tags it lists', () async {
      final archive = readArchive(
        zip({
          ...japanese(),
          'archive.json': {
            'format': 1,
            'tags': [
              {'name': 'Kana', 'color': 'copper'},
            ],
          },
          'cards/future.json': {
            'id': 'future',
            'position': 'a9',
            'tags': ['Kana'],
            'payload': {'schemaVersion': cardSchemaVersion + 1},
          },
        }),
      );

      await expectLater(
        importer.import(archive),
        throwsA(isA<ReleaseUnreadable>()),
      );
      expect((await tags.read()).all, isEmpty);
      expect(await studysets.all(), isEmpty);
    });

    test('content naming a studyset of the archive, as a study button '
        'does, names it as it is in the library', () async {
      final archive = {
        ...japanese(),
        'paths/drill/path.json': {
          'id': 'drill',
          'position': 'a0',
          'payload': json(
            encodeLearningPathPayload(LearningPathContent.titled('Drill')),
          ),
        },
        'paths/drill/steps/go.json': {
          'id': 'go',
          'position': 'a0',
          'kind': StepKind.info.value,
          'payload': json(
            encodeStepPayload(
              StepContent.empty(StepKind.info).withField(
                StepField.body,
                RichContent({
                  'document': {
                    'type': 'page',
                    'children': [
                      {
                        'type': studyButtonBlockType,
                        'data': {studyButtonStudysetKey: 'vocabulary'},
                      },
                    ],
                  },
                }),
              ),
            ),
          ),
        },
      };

      await importer.import(readArchive(zip(archive)));

      final vocabulary = (await studysets.all()).singleWhere(
        (s) => s.content.title == 'Vocabulary',
      );
      final path = (await paths.pathsOf(
        (await studysets.all()).singleWhere((s) => s.parentId == null).id,
      )).single;
      final step = (await paths.stepsOf(path.id)).single;
      expect(
        jsonEncode(step.content.body.toJson()),
        contains('"$studyButtonStudysetKey":"${vocabulary.id}"'),
      );
    });

    group('again (decided 5 Dec 2026)', () {
      /// [japanese] without the word for "table" and its review, as an
      /// import cut off before them left it.
      Map<String, Object> cutOff() => {
        for (final MapEntry(:key, :value) in japanese().entries)
          if (key != 'vocabulary/cards/table.json')
            key: key == 'reviews.json'
                ? [
                    for (final review in value as List<Object?>)
                      if ((review! as Map)['card'] != 'table') review,
                  ]
                : value,
      };

      test('the same archive adds nothing, and says what was there', () async {
        final first = await importer.import(readArchive(zip(japanese())));
        final ids = {for (final card in await cards.allCards()) card.id};
        final second = await importer.import(readArchive(zip(japanese())));

        expect(second.studysetId, first.studysetId);
        expect((second.cards, second.reviews, second.cardsThere), (0, 0, 2));
        expect(
          [for (final s in await studysets.all()) s.content.title],
          ['Japanese', 'Vocabulary'],
        );
        expect({for (final card in await cards.allCards()) card.id}, ids);
        expect(await reviews.all(), hasLength(2));
      });

      test('after an import cut off, adds what it lacks, its progress too, '
          'and leaves what is there as it is', () async {
        final first = await importer.import(readArchive(zip(cutOff())));
        expect(first.cards, 1);
        final own = (await cards.cardsOf(first.studysetId)).single;
        await cards.save(
          own,
          CardContent(
            front: RichContent.plain('あ'),
            back: RichContent.plain('a, as in father'),
          ),
        );

        final second = await importer.import(readArchive(zip(japanese())));

        expect(second.studysetId, first.studysetId);
        expect((second.cards, second.reviews, second.cardsThere), (1, 1, 1));
        expect(
          (await cards.cardsOf(first.studysetId)).single.content.back,
          RichContent.plain('a, as in father'),
        );
        final vocabulary = (await studysets.all()).singleWhere(
          (s) => s.content.title == 'Vocabulary',
        );
        final word = (await cards.cardsOf(vocabulary.id)).single;
        expect(word.content.entry, (source: 'jmdict', id: '1078630'));
        expect(
          {for (final review in await reviews.all()) review.cardId},
          {own.id, word.id},
        );
        expect(await reviews.all(), hasLength(2));
      });

      test('a card moved to another studyset since stays there, passed '
          'over', () async {
        final first = await importer.import(readArchive(zip(japanese())));
        final own = (await cards.cardsOf(first.studysetId)).single;
        final other = await studysets.create(
          StudysetContent(title: 'Kana', description: RichContent.plain('')),
        );
        await cards.moveTo(other, [own.id]);

        final second = await importer.import(readArchive(zip(japanese())));

        expect((second.cards, second.cardsThere), (0, 2));
        expect(await cards.cardsOf(first.studysetId), isEmpty);
        expect((await cards.cardsOf(other)).single.id, own.id);
      });

      test(
        'its ids are UUIDs v7, the same whichever library it goes into',
        () async {
          final archive = {
            ...japanese(),
            'studyset.json': {
              ...japanese()['studyset.json']! as Map<String, Object?>,
              'id': '019a6f4c-1d2e-7a3b-8c4d-5e6f7a8b9c0d',
            },
          };
          final imported = await importer.import(readArchive(zip(archive)));

          final top = archiveTopId('019a6f4c-1d2e-7a3b-8c4d-5e6f7a8b9c0d', 0);
          expect(imported.studysetId, top);
          expect(
            (await cards.cardsOf(top)).single.id,
            archiveItemId(top, 'own'),
          );
        },
      );

      test('once its studyset is in Recently deleted, imports it afresh '
          'beside it', () async {
        final first = await importer.import(readArchive(zip(japanese())));
        await studysets.markDeleted(first.studysetId);

        final second = await importer.import(readArchive(zip(japanese())));

        expect(second.studysetId, isNot(first.studysetId));
        expect((second.cards, second.cardsThere), (2, 0));
        expect(
          [for (final s in await studysets.all()) s.content.title],
          ['Japanese', 'Vocabulary'],
        );
        expect(await reviews.all(), hasLength(4));
      });

      test('failing when its studyset was there, keeps what it wrote: '
          'importing again goes on', () async {
        final first = await importer.import(readArchive(zip(cutOff())));
        reviewRows.failWrites = Exception('the disk is full');

        await expectLater(
          importer.import(readArchive(zip(japanese()))),
          throwsA(isA<Exception>()),
        );

        expect(
          [for (final s in await studysets.all()) s.id],
          contains(first.studysetId),
        );
        expect(await cards.allCards(), hasLength(2));
      });
    });

    test("brings the studysets and cards in as the person's own, a word "
        'from the dictionary as adding it makes it, the reviews onto the '
        'cards they were of; an entry the instance lacks is left out and '
        'counted', () async {
      final imported = await importer.import(readArchive(zip(japanese())));

      expect(imported.cards, 2);
      expect(imported.reviews, 2);
      expect(imported.missingEntries, 1);
      final all = await studysets.all();
      expect(all.map((s) => s.content.title), ['Japanese', 'Vocabulary']);
      expect(all.every((s) => s.content.published == null), isTrue);

      final vocabulary = all.singleWhere(
        (s) => s.content.title == 'Vocabulary',
      );
      final word = (await cards.cardsOf(vocabulary.id)).single;
      expect(word.content.entry, (source: 'jmdict', id: '1078630'));
      expect(word.content.entryVersion, 'v1');
      final own = (await cards.cardsOf(imported.studysetId)).single;
      expect(own.content.published, isNull);

      final tagging = await tags.read();
      expect(
        {for (final tag in tagging.of(word.id)) tag.name},
        containsAll(['JLPT-N5']),
      );
      expect({for (final tag in tagging.of(own.id)) tag.name}, {'Kana'});

      final logged = await reviews.all();
      expect(
        {for (final review in logged) review.cardId: review.rating},
        {own.id: Rating.good, word.id: Rating.again},
      );
      expect(
        (await cards.allCards()).every((card) => card.imported),
        isTrue,
        reason: 'counted as imported, not written',
      );
    });
  });
}
