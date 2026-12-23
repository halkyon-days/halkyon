import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';

/// Suggestions and reports within a shared space (Halkyon's ADR 0044, D44,
/// D46 to D48): written in the person's own space, sealed for the space
/// with its studyset's key; decided on in the space; taken in as changes
/// and new cards and notes, naming the studyset's own files and those the
/// suggestion brought, kept in the studyset's discussion on the core
/// (Halkyon's ADR 0071, A43).
void main() {
  late FakeFeedbackWriteGateway written;
  late FakeFeedbackServerGateway server;
  late CardRepository cards;
  late NoteRepository notes;
  late AssetRepository assets;
  late FeedbackRepository feedback;

  /// "japanese" is shared in space-1, private under its key k-space;
  /// "readable" in space-2, readable; "mine" in no shared space.
  FeedbackRepository repositoryOn(AssetRepository assets) => FeedbackRepository(
    written,
    server,
    cards,
    notes,
    LearningPathRepository(FakeLearningPathGateway()),
    assets,
    FakeFeedbackEnvelopes(
      spaces: {'japanese': 'space-1', 'readable': 'space-2'},
      keys: {'japanese': 'k-space'},
    ),
  );

  setUp(() {
    written = FakeFeedbackWriteGateway();
    server = FakeFeedbackServerGateway();
    cards = CardRepository(FakeCardGateway());
    notes = NoteRepository(FakeNoteGateway());
    assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    feedback = repositoryOn(assets);
  });

  /// A suggestion within space-1 on "japanese", as the instance gathers it.
  FeedbackThread inSpace({
    required FeedbackTarget target,
    Map<String, Object?>? proposed,
    List<FeedbackFile> files = const [],
    PublicPerson writer = const PublicPerson(handle: 'carol'),
  }) => FeedbackThread(
    threadId: 'thread-1',
    publicId: 'space-1',
    studysetTitle: 'Japanese',
    location: '',
    kind: FeedbackKind.suggestion,
    writer: writer,
    target: target,
    createdAt: DateTime.utc(2026, 11, 11),
    proposed: proposed,
    files: files,
    space: 'space-1',
    studysetId: 'japanese',
  );

  test("a Viewer's change to a card goes in their own space, for the "
      "studyset's space, sealed with its key and naming the card", () async {
    await feedback.suggestCardInSpace(
      CardContent(
        front: RichContent.plain('猫'),
        back: RichContent.plain('cat'),
        report: CardReport(
          category: ReportCategory.typo,
          at: DateTime.utc(2026, 11, 11),
        ),
      ),
      studysetId: 'japanese',
      cardId: 'card-1',
      body: ' Another reading. ',
    );

    final thread = written.threads.single;
    expect(thread.space, 'space-1');
    expect(thread.publicationId, 'space-1');
    expect(thread.kind, FeedbackKind.suggestion);
    expect(thread.keyId, 'k-space');
    expect(thread.id, isNotNull);
    expect(thread.json['studyset'], 'japanese');
    expect(thread.json['target'], {
      'kind': 'card',
      'item': 'card-1',
      'version': 0,
    });
    expect(thread.json['body'], 'Another reading.');
    final proposed = thread.json['proposed']! as Map<String, Object?>;
    expect(proposed.containsKey('report'), isFalse);
  });

  test('a new card or note is proposed for the studyset it goes into; in a '
      'readable studyset, readable', () async {
    await feedback.suggestCardInSpace(
      CardContent(
        front: RichContent.plain('犬'),
        back: RichContent.plain('dog'),
      ),
      studysetId: 'readable',
      body: '',
    );
    await feedback.suggestNoteInSpace(
      NoteContent(title: 'Particles', body: RichContent.plain('は')),
      studysetId: 'readable',
      body: '',
    );

    expect(
      [for (final t in written.threads) t.json['target']],
      [
        {'kind': 'newCard', 'item': 'readable', 'version': 0},
        {'kind': 'newNote', 'item': 'readable', 'version': 0},
      ],
    );
    expect([for (final t in written.threads) t.keyId], [null, null]);
    expect([for (final t in written.threads) t.space], ['space-2', 'space-2']);
  });

  test('a report within a space asks for something to go, to its '
      'deciders', () async {
    await feedback.reportInSpace(
      studysetId: 'japanese',
      kind: FeedbackTargetKind.card,
      item: 'card-1',
      category: ReportCategory.other,
      body: 'A duplicate: delete it?',
    );

    final thread = written.threads.single;
    expect(thread.kind, FeedbackKind.report);
    expect(thread.space, 'space-1');
    expect(thread.json['category'], 'other');
  });

  test('nothing is suggested within a studyset in no shared space', () async {
    await expectLater(
      feedback.suggestCardInSpace(
        CardContent(
          front: RichContent.plain('猫'),
          back: RichContent.plain('cat'),
        ),
        studysetId: 'mine',
        body: '',
      ),
      throwsArgumentError,
    );
    expect(written.threads, isEmpty);
    expect(await feedback.threadsInSpaceOf('mine'), isEmpty);
  });

  test('a reply within a space is sealed as its thread; a decision goes in '
      'the space', () async {
    final thread = inSpace(
      target: const FeedbackTarget(
        kind: FeedbackTargetKind.card,
        item: 'card-1',
        version: 0,
      ),
    );

    await feedback.reply(thread, 'Which reading?');
    await feedback.decide(thread, FeedbackDecision.declined);

    expect(written.messages.single.keyId, 'k-space');
    expect(written.messages.single.json['body'], 'Which reading?');
    expect(written.decisions.single, (
      threadId: 'thread-1',
      decision: FeedbackDecision.declined,
      space: 'space-1',
    ));
  });

  test('accepted, a change becomes a revision of the shared card, and a '
      'new card and note go into their studyset', () async {
    final id = await cards.create(
      'japanese',
      CardContent(front: RichContent.plain('猫'), back: RichContent.plain('?')),
    );

    await feedback.accept(
      inSpace(
        target: FeedbackTarget(
          kind: FeedbackTargetKind.card,
          item: id,
          version: 0,
        ),
        proposed: {
          'schemaVersion': 9,
          'type': 'frontBack',
          'front': RichContent.plain('猫').toJson(),
          'back': RichContent.plain('cat').toJson(),
        },
      ),
    );
    await feedback.accept(
      inSpace(
        target: const FeedbackTarget(
          kind: FeedbackTargetKind.newCard,
          item: 'japanese',
          version: 0,
        ),
        proposed: {
          'schemaVersion': 9,
          'type': 'frontBack',
          'front': RichContent.plain('犬').toJson(),
          'back': RichContent.plain('dog').toJson(),
        },
      ),
    );
    await feedback.accept(
      inSpace(
        target: const FeedbackTarget(
          kind: FeedbackTargetKind.newNote,
          item: 'japanese',
          version: 0,
        ),
        proposed: {
          'schemaVersion': 3,
          'title': 'Particles',
          'body': RichContent.plain('は').toJson(),
        },
      ),
    );

    expect((await cards.byId(id))!.content.back.plainText, 'cat');
    final added = (await cards.cardsIn(['japanese'])).where(
      (card) => card.id != id,
    );
    expect(added.single.content.front.plainText, '犬');
    expect(
      (await cards.originsOf({added.single.id}))[added.single.id],
      suggestedCardOrigin,
    );
    expect((await notes.notesOf('japanese')).single.content.title, 'Particles');
    expect(
      [for (final d in written.decisions) (d.decision, d.space)],
      [
        (FeedbackDecision.accepted, 'space-1'),
        (FeedbackDecision.accepted, 'space-1'),
        (FeedbackDecision.accepted, 'space-1'),
      ],
    );
  });

  test("a new card an agent suggested is taken as a language model's "
      "(the developer's, 18 Nov 2026)", () async {
    await feedback.accept(
      inSpace(
        writer: const PublicPerson(handle: 'helper', agentOf: 'alice'),
        target: const FeedbackTarget(
          kind: FeedbackTargetKind.newCard,
          item: 'japanese',
          version: 0,
        ),
        proposed: {
          'schemaVersion': 9,
          'type': 'frontBack',
          'front': RichContent.plain('犬').toJson(),
          'back': RichContent.plain('dog').toJson(),
        },
      ),
    );

    final added = (await cards.cardsIn(['japanese'])).single;
    expect((await cards.originsOf({added.id}))[added.id], agentCardOrigin);
    expect(added.madeByAssistant, isTrue);
  });

  /// A document showing the file [assetId].
  Map<String, Object?> picture(String assetId) => {
    'document': {
      'type': 'page',
      'children': [
        {
          'type': 'image',
          'data': {'url': 'asset:$assetId'},
        },
      ],
    },
  };

  test("a Viewer's file of their own is kept in their own files, and goes "
      "along kept in the studyset's discussion; one the studyset holds is "
      'named alone (ADR 0071, A43)', () async {
    written.keepsFiles = true;
    assets = AssetRepository(
      FakeAssetGateway(spaces: {'readable': 'space-2'}),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    feedback = repositoryOn(assets);
    final held = await assets.add(
      Uint8List.fromList([1, 2, 3]),
      fileName: 'held.png',
      mimeType: 'image/png',
      studysetId: 'readable',
    );
    final bytes = Uint8List.fromList([4, 5, 6]);
    final sha = sha256.convert(bytes).toString();
    final own = await assets.addForSuggestion(
      bytes,
      fileName: 'cat.png',
      mimeType: 'image/png',
      studysetId: 'readable',
    );
    expect(
      await assets.idOf(sha, studysetId: 'readable'),
      isNull,
      reason: "not in the studyset's space, which a Viewer can't write in",
    );

    await feedback.suggestCardInSpace(
      CardContent(
        front: RichContent(picture(own)),
        back: RichContent(picture(held)),
      ),
      studysetId: 'readable',
      body: 'A picture',
    );

    expect(written.threads.single.json['files'], [
      {
        'assetId': own,
        'sha256': sha,
        'mimeType': 'image/png',
        'fileName': 'cat.png',
        'rootCid': 'cid-1',
        'fileKey': 'AQ==',
      },
    ]);
    expect(written.kept.keys, ['cid-1']);
    expect(written.kept['cid-1']!.space, 'space-2');
    expect(written.kept['cid-1']!.bytes, bytes);
  });

  test(
    "on the instance's sync, a suggestion brings no file of its own",
    () async {
      final own = await assets.addForSuggestion(
        Uint8List.fromList([4, 5, 6]),
        fileName: 'cat.png',
        mimeType: 'image/png',
        studysetId: 'readable',
      );

      await feedback.suggestCardInSpace(
        CardContent(
          front: RichContent(picture(own)),
          back: RichContent.plain('cat'),
        ),
        studysetId: 'readable',
        body: '',
      );

      expect(written.threads.single.json.containsKey('files'), isFalse);
      expect(written.kept, isEmpty);
    },
  );

  /// A new card for "japanese" showing the writer's file [bytes], kept in
  /// the discussion as their asset "theirs".
  Future<FeedbackThread> bringing(Uint8List bytes, {String? sha}) async {
    written.keepsFiles = true;
    final kept = (await written.keepFile('space-1', bytes))!;
    return inSpace(
      target: const FeedbackTarget(
        kind: FeedbackTargetKind.newCard,
        item: 'japanese',
        version: 0,
      ),
      proposed: {
        'schemaVersion': 9,
        'type': 'frontBack',
        'front': RichContent(picture('theirs')).toJson(),
        'back': RichContent.plain('cat').toJson(),
      },
      files: [
        FeedbackFile(
          assetId: 'theirs',
          sha256: sha ?? sha256.convert(bytes).toString(),
          mimeType: 'image/png',
          fileName: 'cat.png',
          rootCid: kept.rootCid,
          fileKey: kept.fileKey,
        ),
      ],
    );
  }

  test('accepted, a file the suggestion brought is taken from the '
      'discussion into the studyset, its content naming it there, and '
      'taken out of the discussion', () async {
    final bytes = Uint8List.fromList([4, 5, 6]);
    server = FakeFeedbackServerGateway(
      files: {sha256.convert(bytes).toString(): bytes},
    );
    feedback = repositoryOn(assets);

    await feedback.accept(await bringing(bytes));

    final card = (await cards.cardsIn(['japanese'])).single;
    final named = card.content.front.assetIds.single;
    expect(named, isNot('theirs'));
    expect((await assets.fileOf(named))!.bytes, bytes);
    expect(written.dropped, ['cid-1']);
    expect(
      [
        for (final d in written.decisions) d.decision,
      ],
      [FeedbackDecision.accepted],
    );
  });

  test("a file brought that isn't what it names is not taken, and stays in "
      'the discussion', () async {
    final bytes = Uint8List.fromList([4, 5, 6]);
    server = FakeFeedbackServerGateway(
      files: {
        sha256.convert(bytes).toString(): Uint8List.fromList([9]),
      },
    );
    feedback = repositoryOn(assets);

    await expectLater(
      feedback.accept(await bringing(bytes)),
      throwsA(isA<SuggestionNotTaken>()),
    );
    expect(await cards.cardsIn(['japanese']), isEmpty);
    expect(written.decisions, isEmpty);
    expect(written.dropped, isEmpty);
  });

  test('declined, the files a suggestion brought leave the discussion; '
      'closed or hidden, they stay', () async {
    final thread = await bringing(Uint8List.fromList([4, 5, 6]));

    await feedback.decide(thread, FeedbackDecision.closed);
    await feedback.decide(thread, FeedbackDecision.hidden);
    expect(written.dropped, isEmpty);
    await feedback.decide(thread, FeedbackDecision.declined);
    expect(written.dropped, ['cid-1']);
  });

  test("a suggestion naming a file of the owner's outside the studyset's "
      "space is not taken: the studyset's members couldn't read it", () async {
    assets = AssetRepository(
      FakeAssetGateway(spaces: {'japanese': 'space-1'}),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    feedback = repositoryOn(assets);
    final mine = await assets.add(
      Uint8List.fromList([1, 2, 3]),
      fileName: 'private.png',
      mimeType: 'image/png',
      studysetId: null,
    );

    await expectLater(
      feedback.accept(
        inSpace(
          target: const FeedbackTarget(
            kind: FeedbackTargetKind.newCard,
            item: 'japanese',
            version: 0,
          ),
          proposed: {
            'schemaVersion': 9,
            'type': 'frontBack',
            'front': RichContent(picture(mine)).toJson(),
            'back': RichContent.plain('?').toJson(),
          },
        ),
      ),
      throwsA(isA<SuggestionNotTaken>()),
    );
    expect(await cards.cardsIn(['japanese']), isEmpty);
  });

  test("a suggestion naming a file that isn't the studyset's, or bringing "
      "one that isn't kept in the discussion, is not taken", () async {
    final sealed = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(keys: {'japanese': 'k-space', 'other': 'k-other'}),
    );
    feedback = repositoryOn(sealed);
    final elsewhere = await sealed.add(
      Uint8List.fromList([1, 2, 3]),
      fileName: 'secret.png',
      mimeType: 'image/png',
      studysetId: 'other',
    );
    const target = FeedbackTarget(
      kind: FeedbackTargetKind.newCard,
      item: 'japanese',
      version: 0,
    );
    final naming = {
      'schemaVersion': 9,
      'type': 'frontBack',
      'front': RichContent({
        'document': {
          'type': 'page',
          'children': [
            {
              'type': 'image',
              'data': {'url': 'asset:$elsewhere'},
            },
          ],
        },
      }).toJson(),
      'back': RichContent.plain('dog').toJson(),
    };

    for (final thread in [
      inSpace(target: target, proposed: naming),
      inSpace(
        target: target,
        proposed: {...naming, 'front': RichContent.plain('犬').toJson()},
        files: const [
          FeedbackFile(assetId: 'a', sha256: 'b', mimeType: 'image/png'),
        ],
      ),
    ]) {
      await expectLater(
        feedback.accept(thread),
        throwsA(isA<SuggestionNotTaken>()),
      );
    }
    expect(await cards.cardsIn(['japanese']), isEmpty);
    expect(written.decisions, isEmpty);
  });
}
