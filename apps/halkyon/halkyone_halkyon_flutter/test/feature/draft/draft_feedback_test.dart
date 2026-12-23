import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/draft_payload.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';

/// A draft within a shared space (Halkyon's ADR 0065, D4, D15): its pack a
/// file of the studyset sealed with its key, written in the person's own
/// space; its thread names the pack and its files and summarises it; the
/// deciders fetch the pack through the thread and open it.
void main() {
  late FakeFeedbackWriteGateway written;
  late FakeFeedbackServerGateway server;
  late FakeAssetSealing sealing;
  late FakeAssetGateway assetRows;
  late FeedbackRepository feedback;

  setUp(() {
    written = FakeFeedbackWriteGateway();
    server = FakeFeedbackServerGateway();
    sealing = FakeAssetSealing(keys: {'japanese': 'k-space'});
    assetRows = FakeAssetGateway();
    feedback = FeedbackRepository(
      written,
      server,
      CardRepository(FakeCardGateway()),
      NoteRepository(FakeNoteGateway()),
      LearningPathRepository(FakeLearningPathGateway()),
      AssetRepository(
        assetRows,
        FakeFileServerGateway(),
        MemoryFileCache(),
        sealing,
      ),
      FakeFeedbackEnvelopes(
        spaces: {'japanese': 'space-1', 'readable': 'space-2'},
        keys: {'japanese': 'k-space'},
      ),
    );
  });

  DraftPack packFor(String studysetId) => DraftPack(
    studysetId: studysetId,
    items: {
      't1/studyset.json': {
        'id': 't1',
        'position': 'a0',
        'payload': {'title': 'Serverpod'},
      },
      'files.json': {
        'a1': {
          'sha256': 'b' * 64,
          'mimeType': 'application/pdf',
          'byteSize': 1200,
          'payload': {'fileName': 'serverpod.pdf'},
        },
      },
    },
  );

  /// The draft [written] holds, as the instance gathers it for a decider.
  FeedbackThread gathered({required String studysetId, required String space}) {
    final thread = written.threads.single;
    return FeedbackThread(
      threadId: thread.id!,
      publicId: space,
      studysetTitle: 'Japanese',
      location: '',
      kind: FeedbackKind.draft,
      writer: const PublicPerson(handle: 'helper', agentOf: 'alice'),
      target: FeedbackTarget(
        kind: FeedbackTargetKind.studyset,
        item: studysetId,
        version: 0,
      ),
      createdAt: DateTime.utc(2026, 11, 26),
      body: thread.json['body']! as String,
      space: space,
      studysetId: studysetId,
      draft: DraftRef.fromJson(thread.json['draft']),
    );
  }

  test("a draft goes in the person's own space for the studyset's space, "
      'sealed with its key; its thread names its pack and files and '
      'summarises it', () async {
    final pack = packFor('japanese');

    await feedback.submitDraftInSpace(pack, body: ' A topic on Serverpod. ');

    final thread = written.threads.single;
    expect(thread.kind, FeedbackKind.draft);
    expect(thread.space, 'space-1');
    expect(thread.publicationId, 'space-1');
    expect(thread.keyId, 'k-space');
    expect(thread.json['studyset'], 'japanese');
    expect(thread.json['target'], {
      'kind': 'studyset',
      'item': 'japanese',
      'version': 0,
    });
    expect(thread.json['body'], 'A topic on Serverpod.');
    final draft = DraftRef.fromJson(thread.json['draft'])!;
    expect(draft.files, ['a1']);
    expect(draft.summary, DraftSummary.of(pack));
    expect(draft.sha256, sha256.convert(encodeDraftPack(pack)).toString());
    // The pack is a file of the studyset, sealed with its key.
    final row = (await assetRows.byId(draft.pack))!;
    expect(row.keyId, 'k-space');
  });

  test('a draft of a studyset in no shared space is refused', () async {
    await expectLater(
      feedback.submitDraftInSpace(packFor('mine'), body: 'Why'),
      throwsArgumentError,
    );
    expect(written.threads, isEmpty);
  });

  test('a decider fetches the pack through its thread and opens it with '
      "the studyset's key", () async {
    final pack = packFor('japanese');
    await feedback.submitDraftInSpace(pack, body: 'Why');
    final thread = gathered(studysetId: 'japanese', space: 'space-1');
    final ref = thread.draft!;
    server.draftFiles[(thread.threadId, ref.pack)] = sealing.sealFile(
      encodeDraftPack(pack),
      keyId: 'k-space',
      assetId: ref.pack,
    );

    expect(await feedback.draftPackOf(thread), pack);
  });

  test('a pack that opens for no other row, or a readable one that is not '
      'the file its thread names, is refused', () async {
    final pack = packFor('japanese');
    await feedback.submitDraftInSpace(pack, body: 'Why');
    final sealed = gathered(studysetId: 'japanese', space: 'space-1');
    // Sealed for another row: the instance handing another file out as it.
    server.draftFiles[(sealed.threadId, sealed.draft!.pack)] = sealing.sealFile(
      encodeDraftPack(pack),
      keyId: 'k-space',
      assetId: 'other',
    );

    await expectLater(feedback.draftPackOf(sealed), throwsFormatException);

    written.threads.clear();
    await feedback.submitDraftInSpace(packFor('readable'), body: 'Why');
    final readable = gathered(studysetId: 'readable', space: 'space-2');
    server.draftFiles[(readable.threadId, readable.draft!.pack)] =
        encodeDraftPack(const DraftPack(studysetId: 'readable'));

    await expectLater(feedback.draftPackOf(readable), throwsFormatException);
  });

  test("a readable studyset's pack opens as it was written", () async {
    final pack = packFor('readable');
    await feedback.submitDraftInSpace(pack, body: 'Why');
    final thread = gathered(studysetId: 'readable', space: 'space-2');
    server.draftFiles[(thread.threadId, thread.draft!.pack)] = encodeDraftPack(
      pack,
    );

    expect(await feedback.draftPackOf(thread), pack);
    expect(
      utf8.decode(server.draftFiles.values.single),
      contains('Serverpod'),
    );
  });

  test(
    'a pack of another studyset than its thread is about is refused',
    () async {
      final pack = packFor('readable');
      await feedback.submitDraftInSpace(pack, body: 'Why');
      final thread = gathered(studysetId: 'readable', space: 'space-2');
      final other = encodeDraftPack(const DraftPack(studysetId: 'japanese'));
      server.draftFiles[(thread.threadId, thread.draft!.pack)] = other;
      final forged = FeedbackThread(
        threadId: thread.threadId,
        publicId: thread.publicId,
        studysetTitle: thread.studysetTitle,
        location: '',
        kind: FeedbackKind.draft,
        writer: thread.writer,
        target: thread.target,
        createdAt: thread.createdAt,
        space: thread.space,
        studysetId: thread.studysetId,
        draft: DraftRef(
          pack: thread.draft!.pack,
          sha256: sha256.convert(other).toString(),
        ),
      );

      await expectLater(feedback.draftPackOf(forged), throwsFormatException);
    },
  );

  test('a thread that is no draft has no pack', () async {
    final thread = FeedbackThread(
      threadId: 'thread-1',
      publicId: 'space-1',
      studysetTitle: '',
      location: '',
      kind: FeedbackKind.suggestion,
      writer: const PublicPerson(handle: 'carol'),
      target: const FeedbackTarget(
        kind: FeedbackTargetKind.studyset,
        item: 'japanese',
        version: 0,
      ),
      createdAt: DateTime.utc(2026, 11, 26),
      space: 'space-1',
      studysetId: 'japanese',
    );

    await expectLater(feedback.draftPackOf(thread), throwsArgumentError);
  });

  FeedbackMessage revision(
    String id,
    DraftRef draft, {
    String by = 'helper',
    bool fromAuthor = false,
  }) => FeedbackMessage(
    id: id,
    by: PublicPerson(handle: by),
    fromAuthor: fromAuthor,
    body: 'Revised.',
    createdAt: DateTime.utc(2026, 11, 27),
    draft: draft,
  );

  FeedbackThread withMessages(
    FeedbackThread thread,
    List<FeedbackMessage> messages, {
    bool mine = false,
  }) => FeedbackThread(
    threadId: thread.threadId,
    publicId: thread.publicId,
    studysetTitle: thread.studysetTitle,
    location: '',
    kind: FeedbackKind.draft,
    writer: thread.writer,
    target: thread.target,
    createdAt: thread.createdAt,
    space: thread.space,
    studysetId: thread.studysetId,
    draft: thread.draft,
    messages: messages,
    mine: mine,
  );

  test('submitting returns its thread; a revision is a reply in it naming '
      'the new pack, sealed as the thread is (D8)', () async {
    final (threadId: id, draft: _) = await feedback.submitDraftInSpace(
      packFor('japanese'),
      body: 'Why',
    );
    final thread = withMessages(
      gathered(studysetId: 'japanese', space: 'space-1'),
      const [],
      mine: true,
    );
    expect(thread.threadId, id);
    final revised = DraftPack(
      studysetId: 'japanese',
      items: {
        ...packFor('japanese').items,
        'cards/c1.json': {
          'id': 'c1',
          'position': 'a0',
          'payload': {'front': 'Endpoint'},
        },
      },
    );

    await feedback.reviseDraftInSpace(thread, revised, body: ' Added a card. ');

    final reply = written.messages.single;
    expect(reply.threadId, id);
    expect(reply.keyId, 'k-space');
    expect(reply.json['body'], 'Added a card.');
    final ref = DraftRef.fromJson(reply.json['draft'])!;
    expect(ref.summary, DraftSummary.of(revised));
    expect(ref.pack, isNot(thread.draft!.pack));
  });

  test("a draft is as its writer's latest revision says; a reply by anyone "
      'else naming a pack changes nothing', () async {
    await feedback.submitDraftInSpace(packFor('japanese'), body: 'Why');
    final first = gathered(studysetId: 'japanese', space: 'space-1');
    const second = DraftRef(pack: 'p2', sha256: 's2');
    const third = DraftRef(pack: 'p3', sha256: 's3');

    expect(first.currentDraft, first.draft);
    expect(
      withMessages(first, [
        revision('m1', second),
        revision('m2', third),
      ]).currentDraft,
      third,
    );
    expect(
      withMessages(first, [
        revision('m1', second),
        revision('m2', third, by: 'alice', fromAuthor: true),
        revision('m3', third, by: 'carol'),
      ]).currentDraft,
      second,
    );
  });

  test('a decider opens the latest revision', () async {
    await feedback.submitDraftInSpace(packFor('japanese'), body: 'Why');
    final first = gathered(studysetId: 'japanese', space: 'space-1');
    const revisedPack = DraftPack(studysetId: 'japanese');
    final bytes = encodeDraftPack(revisedPack);
    final ref = DraftRef(pack: 'p2', sha256: sha256.convert(bytes).toString());
    server.draftFiles[(first.threadId, 'p2')] = sealing.sealFile(
      bytes,
      keyId: 'k-space',
      assetId: 'p2',
    );

    expect(
      await feedback.draftPackOf(withMessages(first, [revision('m1', ref)])),
      revisedPack,
    );
  });

  test("someone else's draft, or a pack of another studyset, is not "
      'revised', () async {
    await feedback.submitDraftInSpace(packFor('japanese'), body: 'Why');
    final thread = gathered(studysetId: 'japanese', space: 'space-1');

    await expectLater(
      feedback.reviseDraftInSpace(
        thread,
        packFor('japanese'),
        body: 'Mine now',
      ),
      throwsArgumentError,
    );
    await expectLater(
      feedback.reviseDraftInSpace(
        withMessages(thread, const [], mine: true),
        packFor('readable'),
        body: 'Elsewhere',
      ),
      throwsArgumentError,
    );
    expect(written.messages, isEmpty);
  });

  test("a draft's reference reads back from its thread's payload", () {
    const ref = DraftRef(
      pack: 'a0',
      sha256: 'c0',
      files: ['a1'],
      summary: DraftSummary(
        added: {DraftItemKind.card: 3},
        topics: ['Serverpod'],
        files: 1,
        bytes: 9,
      ),
    );

    expect(DraftRef.fromJson(jsonDecode(jsonEncode(ref.toJson()))), ref);
    expect(DraftRef.fromJson({'pack': 'a0'}), isNull);
    expect(
      DraftRef.fromJson({
        'pack': 'a0',
        'sha256': 'c0',
        'files': [1],
      }),
      isNull,
    );
  });
}
