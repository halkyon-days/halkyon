import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache, sha256Of;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';

const origin = PublishedRef(
  publication: 'publication-1',
  item: 'card-of-alice',
  version: 3,
);

final image = Uint8List.fromList(utf8.encode('an image'));
final imageHash = sha256.convert(image).toString();

void main() {
  late FakeFeedbackWriteGateway written;
  late FakeFeedbackServerGateway server;
  late CardRepository cards;
  late NoteRepository notes;
  late AssetRepository assets;
  late FeedbackRepository feedback;

  setUp(() {
    written = FakeFeedbackWriteGateway();
    server = FakeFeedbackServerGateway(files: {imageHash: image});
    cards = CardRepository(FakeCardGateway());
    notes = NoteRepository(FakeNoteGateway());
    assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    feedback = FeedbackRepository(
      written,
      server,
      cards,
      notes,
      LearningPathRepository(FakeLearningPathGateway()),
      assets,
      FakeFeedbackEnvelopes(),
    );
  });

  test('a report names what it is about, as of which release', () async {
    await feedback.report(
      origin,
      kind: FeedbackTargetKind.card,
      category: ReportCategory.typo,
      body: ' 猫 is misspelt. ',
    );

    final thread = written.threads.single;
    expect(thread.publicationId, 'publication-1');
    expect(thread.kind, FeedbackKind.report);
    expect(thread.json['target'], {
      'kind': 'card',
      'item': 'card-of-alice',
      'version': 3,
    });
    expect(thread.json['category'], 'typo');
    expect(thread.json['body'], '猫 is misspelt.');
  });

  test('a suggestion proposes the card as the learner has it, without what '
      'is theirs alone, and describes the files it names', () async {
    final asset = await assets.add(
      image,
      fileName: 'cat.png',
      mimeType: 'image/png',
      studysetId: null,
    );

    await feedback.suggestCard(
      CardContent(
        front: RichContent({
          'document': {
            'type': 'page',
            'children': [
              {
                'type': 'image',
                'data': {'url': 'asset:$asset'},
              },
            ],
          },
        }),
        back: RichContent.plain('a cat'),
        published: origin,
        report: CardReport(
          category: ReportCategory.typo,
          at: DateTime.utc(2026, 10, 9),
        ),
      ),
      body: 'A picture helps.',
    );

    final thread = written.threads.single;
    expect(thread.kind, FeedbackKind.suggestion);
    final proposed = thread.json['proposed']! as Map<String, Object?>;
    expect(proposed.containsKey('published'), isFalse);
    expect(proposed.containsKey('report'), isFalse);
    expect(thread.json['files'], [
      {
        'assetId': asset,
        'sha256': imageHash,
        'mimeType': 'image/png',
        'fileName': 'cat.png',
      },
    ]);
  });

  test("a suggestion takes along readable only files of the item's own "
      'tree: one of another private tree, named by a row the instance '
      'planted, is never uploaded', () async {
    final rows = FakeAssetGateway();
    final cache = MemoryFileCache();
    final sealedAssets = AssetRepository(
      rows,
      FakeFileServerGateway(),
      cache,
      FakeAssetSealing(
        keys: {'own-tree': 'k-own', 'other-tree': 'k-other'},
        itemKeys: {'card-1': 'k-own'},
      ),
    );
    final sealedFeedback = FeedbackRepository(
      written,
      server,
      cards,
      notes,
      LearningPathRepository(FakeLearningPathGateway()),
      sealedAssets,
      FakeFeedbackEnvelopes(),
    );
    final mine = await sealedAssets.add(
      image,
      fileName: 'cat.png',
      mimeType: 'image/png',
      studysetId: 'own-tree',
    );
    final secret = utf8.encode('a secret picture');
    final theirs = await sealedAssets.add(
      secret,
      fileName: 'secret.png',
      mimeType: 'image/png',
      studysetId: 'other-tree',
    );
    Map<String, Object?> imageBlock(String id) => {
      'type': 'image',
      'data': {'url': 'asset:$id'},
    };

    await sealedFeedback.suggestCard(
      CardContent(
        front: RichContent({
          'document': {
            'type': 'page',
            'children': [imageBlock(mine), imageBlock(theirs)],
          },
        }),
        back: RichContent.plain('a cat'),
        published: origin,
      ),
      body: 'Pictures help.',
      itemId: 'card-1',
    );

    final files = written.threads.single.json['files']! as List<Object?>;
    expect([for (final file in files) (file! as Map)['assetId']], [mine]);
    // A readable copy of the own file waits to upload; the other's never.
    final readable = {
      for (final row in rows.rows)
        if (row.keyId == null) row.sha256,
    };
    expect(readable, {imageHash});
    expect(readable, isNot(contains(sha256Of(secret))));
  });

  test("an accepted suggestion becomes the author's own card, its files "
      'theirs, and is recorded so', () async {
    final id = await cards.create(
      'japanese',
      CardContent(
        front: RichContent.plain('猫'),
        back: RichContent.plain('cat'),
        report: CardReport(
          category: ReportCategory.other,
          note: 'Mine.',
          at: DateTime.utc(2026, 10, 9),
        ),
      ),
    );
    const learnersAsset = '0192aaaa-0000-7000-8000-00000000abcd';

    await feedback.accept(
      FeedbackThread(
        threadId: 'thread-1',
        publicId: 'publication-1',
        studysetTitle: 'Japanese',
        location: 'halkyon.eu/@alice/japanese',
        kind: FeedbackKind.suggestion,
        writer: const PublicPerson(handle: 'bob'),
        target: FeedbackTarget(
          kind: FeedbackTargetKind.card,
          item: id,
          version: 3,
        ),
        createdAt: DateTime.utc(2026, 10, 9),
        proposed: {
          'schemaVersion': 9,
          'type': 'frontBack',
          'front': RichContent.plain('asset:$learnersAsset').toJson(),
          'back': RichContent.plain('a cat').toJson(),
        },
        files: [
          FeedbackFile(
            assetId: learnersAsset,
            sha256: imageHash,
            mimeType: 'image/png',
          ),
        ],
      ),
    );

    final card = (await cards.byId(id))!;
    expect(card.content.back.plainText, 'a cat');
    final front = card.content.front.plainText;
    expect(front, isNot(contains(learnersAsset)));
    expect(
      await assets.idOf(imageHash, studysetId: null),
      front.substring('asset:'.length),
    );
    expect(card.content.report?.note, 'Mine.');
    expect(written.decisions.single, (
      threadId: 'thread-1',
      decision: FeedbackDecision.accepted,
      space: null,
    ));
  });

  test('a suggestion on something gone is not taken, and nothing is '
      'recorded', () async {
    await expectLater(
      feedback.accept(
        FeedbackThread(
          threadId: 'thread-1',
          publicId: 'publication-1',
          studysetTitle: 'Japanese',
          location: 'halkyon.eu/@alice/japanese',
          kind: FeedbackKind.suggestion,
          writer: const PublicPerson(handle: 'bob'),
          target: const FeedbackTarget(
            kind: FeedbackTargetKind.note,
            item: 'gone',
            version: 3,
          ),
          createdAt: DateTime.utc(2026, 10, 9),
          proposed: {
            'schemaVersion': 3,
            'title': 'Particles',
            'body': RichContent.plain('は').toJson(),
          },
        ),
      ),
      throwsA(isA<SuggestionNotTaken>()),
    );
    expect(written.decisions, isEmpty);
    expect(await notes.notesOf('japanese'), isEmpty);
    expect(NoteContent.empty().published, isNull);
  });
}
