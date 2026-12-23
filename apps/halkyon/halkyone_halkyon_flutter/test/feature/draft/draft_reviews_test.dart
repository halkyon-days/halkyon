import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/draft_payload.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/draft_reviews.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft_review.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_step_payload.dart';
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
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';

/// A draft reviewed and accepted (Halkyon's ADR 0065, D6, D7, D16): read
/// against the studyset as this device holds it; what is ticked written
/// through the repositories with ids of the studyset's own, its files
/// among the studyset's, sealed with its key; all or nothing; recorded
/// accepted with what was taken.
void main() {
  late FakeFeedbackWriteGateway written;
  late FakeFeedbackServerGateway server;
  late FakeAssetSealing sealing;
  late FakeAssetGateway assetRows;
  late StudysetRepository studysets;
  late CardRepository cards;
  late NoteRepository notes;
  late LearningPathRepository paths;
  late PdfSourceRepository pdfs;
  late AssetRepository assets;
  late DraftReviews reviews;
  late String changedCard;
  late String staleNote;
  late String oldNote;
  late Set<String> cardHeads;

  final image = Uint8List.fromList([1, 2, 3]);
  final pdf = Uint8List.fromList(utf8.encode('%PDF-1.7 serverpod'));

  Map<String, Object?> json(ByteData payload) =>
      jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
          as Map<String, Object?>;

  setUp(() async {
    written = FakeFeedbackWriteGateway();
    server = FakeFeedbackServerGateway();
    sealing = FakeAssetSealing(keys: {'japanese': 'k-space'});
    assetRows = FakeAssetGateway();
    final studysetGateway = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
      )
      ..receiveRemoteChange(
        'grammar',
        encodeStudysetPayload(StudysetContent.titled('Grammar')),
        parentId: 'japanese',
      )
      ..receiveRemoteChange(
        'other',
        encodeStudysetPayload(StudysetContent.titled('Elsewhere')),
      );
    studysets = StudysetRepository(studysetGateway);
    cards = CardRepository(FakeCardGateway());
    notes = NoteRepository(FakeNoteGateway());
    paths = LearningPathRepository(FakeLearningPathGateway());
    assets = AssetRepository(
      assetRows,
      FakeFileServerGateway(),
      MemoryFileCache(),
      sealing,
    );
    final pdfGateway = FakePdfSourceGateway();
    pdfs = PdfSourceRepository(pdfGateway, pdfGateway, assets);
    addTearDown(() async {
      await studysets.dispose();
      await cards.dispose();
      await notes.dispose();
      await paths.dispose();
      await pdfs.dispose();
      await assets.dispose();
    });
    final feedback = FeedbackRepository(
      written,
      server,
      cards,
      notes,
      paths,
      assets,
      FakeFeedbackEnvelopes(
        spaces: {'japanese': 'space-1'},
        keys: {'japanese': 'k-space'},
      ),
    );
    reviews = DraftReviews(
      feedback: feedback,
      studysets: studysets,
      cards: cards,
      notes: notes,
      paths: paths,
      pdfs: pdfs,
      assets: assets,
    );
    changedCard = await cards.create(
      'grammar',
      CardContent(
        front: RichContent.plain('は'),
        back: RichContent.plain('topic'),
      ),
    );
    cardHeads = (await cards.byId(changedCard))!.heads;
    staleNote = (await notes.create(
      'japanese',
      NoteContent(title: 'Particles', body: RichContent.empty()),
    )).noteId;
    oldNote = (await notes.create(
      'grammar',
      NoteContent(title: 'Old', body: RichContent.empty()),
    )).noteId;
  });

  DraftPack packOf({String imageId = 'a-img'}) => DraftPack(
    studysetId: 'japanese',
    items: {
      'n-topic/studyset.json': {
        'id': 'n-topic',
        'position': 'a0',
        'payload': json(
          encodeStudysetPayload(StudysetContent.titled('Serverpod')),
        ),
      },
      'n-topic/cards/n-card.json': {
        'id': 'n-card',
        'position': 'a0',
        'payload': json(
          encodeCardPayload(
            CardContent(
              front: RichContent.plain('What is an endpoint?'),
              back: RichMarkdown.read('![Diagram](asset:$imageId)'),
            ),
          ),
        ),
      },
      'n-topic/pdfs/n-pdf.json': {
        'id': 'n-pdf',
        'position': 'a0',
        'payload': json(
          encodePdfSourcePayload(
            const PdfSourceContent(
              title: 'Serverpod docs',
              fileName: 'serverpod.pdf',
              assetId: 'a-pdf',
            ),
          ),
        ),
      },
      'n-topic/paths/n-path/path.json': {
        'id': 'n-path',
        'position': 'a0',
        'payload': json(
          encodeLearningPathPayload(LearningPathContent.titled('First steps')),
        ),
      },
      'n-topic/paths/n-path/steps/n-step.json': {
        'id': 'n-step',
        'position': 'a0',
        'stepKind': 'info',
        'payload': json(
          encodeStepPayload(
            StepContent(
              title: 'Endpoints',
              body: RichContent.plain('Classes the app calls.'),
              rightFeedback: RichContent.empty(),
              wrongFeedback: RichContent.empty(),
            ),
          ),
        ),
      },
      'grammar/notes/n-note.json': {
        'id': 'n-note',
        'position': 'a0',
        'payload': json(
          encodeNotePayload(
            NoteContent(title: 'が', body: RichContent.empty()),
          ),
        ),
      },
      'files.json': {
        'a-img': {
          'sha256': sha256.convert(image).toString(),
          'mimeType': 'image/png',
          'byteSize': image.length,
          'payload': {'fileName': 'diagram.png'},
        },
        'a-pdf': {
          'sha256': sha256.convert(pdf).toString(),
          'mimeType': 'application/pdf',
          'byteSize': pdf.length,
          'payload': {'fileName': 'serverpod.pdf'},
        },
      },
    },
    changes: [
      DraftChange(
        kind: DraftItemKind.card,
        id: changedCard,
        basedOn: cardHeads,
        payload: json(
          encodeCardPayload(
            CardContent(
              front: RichContent.plain('は'),
              back: RichContent.plain('topic marker'),
            ),
          ),
        ),
      ),
      DraftChange(
        kind: DraftItemKind.note,
        id: staleNote,
        basedOn: const {'an-older-revision'},
        payload: json(
          encodeNotePayload(
            NoteContent(title: 'Particles!', body: RichContent.empty()),
          ),
        ),
      ),
    ],
    removals: [DraftRemoval(kind: DraftItemKind.note, id: oldNote)],
  );

  /// The draft [pack] as the instance gathers it for a decider, its pack
  /// and files served through its thread.
  FeedbackThread threadOf(
    DraftPack pack, {
    bool forMe = true,
    FeedbackStatus status = FeedbackStatus.open,
  }) {
    final bytes = encodeDraftPack(pack);
    const threadId = 'thread-1';
    server.draftFiles[(threadId, 'a-pack')] = sealing.sealFile(
      bytes,
      keyId: 'k-space',
      assetId: 'a-pack',
    );
    server.draftFiles[(threadId, 'a-img')] = sealing.sealFile(
      image,
      keyId: 'k-space',
      assetId: 'a-img',
    );
    server.draftFiles[(threadId, 'a-pdf')] = sealing.sealFile(
      pdf,
      keyId: 'k-space',
      assetId: 'a-pdf',
    );
    return FeedbackThread(
      threadId: threadId,
      publicId: 'space-1',
      studysetTitle: 'Japanese',
      location: '',
      kind: FeedbackKind.draft,
      writer: const PublicPerson(handle: 'helper', agentOf: 'alice'),
      target: const FeedbackTarget(
        kind: FeedbackTargetKind.studyset,
        item: 'japanese',
        version: 0,
      ),
      createdAt: DateTime.utc(2026, 11, 27),
      body: 'A topic on Serverpod.',
      space: 'space-1',
      studysetId: 'japanese',
      forMe: forMe,
      status: status,
      draft: DraftRef(
        pack: 'a-pack',
        sha256: sha256.convert(bytes).toString(),
        files: const ['a-img', 'a-pdf'],
      ),
    );
  }

  String body(int taken, int of) => 'Accepted $taken of $of.';

  test("reads the draft against the studyset's tree: its topics greyed, what "
      'it adds where, what it changes beside what there is, and what was '
      'edited since', () async {
    final review = await reviews.open(threadOf(packOf()));

    DraftEntry entry(DraftItemKind kind, String id) =>
        review[DraftKey(kind, id)]!;
    expect(entry(DraftItemKind.studyset, 'japanese').mark, DraftMark.existing);
    expect(entry(DraftItemKind.studyset, 'japanese').parent, isNull);
    expect(entry(DraftItemKind.studyset, 'grammar').mark, DraftMark.existing);
    expect(review[const DraftKey(DraftItemKind.studyset, 'other')], isNull);

    final topic = entry(DraftItemKind.studyset, 'n-topic');
    expect(topic.mark, DraftMark.added);
    expect(topic.title, 'Serverpod');
    expect(topic.parent, const DraftKey(DraftItemKind.studyset, 'japanese'));
    expect(entry(DraftItemKind.card, 'n-card').parent, topic.key);
    expect(
      entry(DraftItemKind.step, 'n-step').parent,
      const DraftKey(DraftItemKind.path, 'n-path'),
    );
    expect(
      entry(DraftItemKind.note, 'n-note').parent,
      const DraftKey(DraftItemKind.studyset, 'grammar'),
    );

    final card = entry(DraftItemKind.card, changedCard);
    expect(card.mark, DraftMark.changed);
    expect((card.current! as CardContent).back.plainText, 'topic');
    expect((card.proposed! as CardContent).back.plainText, 'topic marker');
    expect(card.changedSince, isFalse);

    expect(entry(DraftItemKind.note, staleNote).changedSince, isTrue);
    expect(entry(DraftItemKind.note, oldNote).mark, DraftMark.removed);
    expect(review.initiallyTicked, contains(card.key));
    expect(
      review.initiallyTicked,
      isNot(contains(DraftKey(DraftItemKind.note, staleNote))),
    );
  });

  test('accepting writes what is ticked with ids of the studyset, the files '
      'among its own sealed with its key; records it accepted with what was '
      'taken', () async {
    final thread = threadOf(packOf());
    final review = await reviews.open(thread);
    final progress = <DraftProgress>[];

    final taken = await reviews.accept(
      thread,
      review,
      review.initiallyTicked,
      body: body,
      onProgress: progress.add,
    );

    // Everything but the note edited since.
    expect(taken, 8);
    final topic = (await studysets.all()).singleWhere(
      (s) => s.content.title == 'Serverpod',
    );
    expect(topic.id, isNot('n-topic'));
    expect(topic.parentId, 'japanese');

    final card = (await cards.cardsOf(topic.id)).single;
    expect(card.content.front.plainText, 'What is an endpoint?');
    final imageId = card.content.back.assetIds.single;
    expect(imageId, isNot('a-img'));
    expect((await assetRows.byId(imageId))!.keyId, 'k-space');
    expect((await assets.plainOf(imageId))!.bytes, image);

    final source = (await pdfs.sourcesOf(topic.id)).single;
    expect(source.content.assetId, isNot('a-pdf'));
    expect((await assets.plainOf(source.content.assetId))!.bytes, pdf);

    final path = (await paths.pathsOf(topic.id)).single;
    expect((await paths.stepsOf(path.id)).single.content.title, 'Endpoints');
    expect(
      [for (final note in await notes.notesOf('grammar')) note.content.title],
      ['が'],
    );

    expect(
      (await cards.byId(changedCard))!.content.back.plainText,
      'topic marker',
    );
    // Unticked: edited since.
    expect((await notes.byId(staleNote))!.content.title, 'Particles');
    expect(await notes.byId(oldNote), isNull);

    expect(written.decisions.single.decision, FeedbackDecision.accepted);
    expect(written.decisions.single.space, 'space-1');
    final reply = written.messages.single;
    expect(reply.keyId, 'k-space');
    expect(reply.json['body'], 'Accepted 8 of 9.');
    expect(reply.json['taken'], contains('card:n-card'));
    expect(reply.json['taken'], isNot(contains('note:$staleNote')));
    expect(progress.last.done, progress.last.total);
  });

  test('an edit of what changed since is written beside that edit, so the '
      'newer is never lost unseen', () async {
    final thread = threadOf(packOf());
    final review = await reviews.open(thread);

    await reviews.accept(
      thread,
      review,
      {DraftKey(DraftItemKind.note, staleNote)},
      body: body,
    );

    final note = (await notes.byId(staleNote))!;
    expect(note.heads, hasLength(2));
  });

  test("a thread that isn't an open draft for this person is refused, and "
      'nothing is written', () async {
    for (final thread in [
      threadOf(packOf(), forMe: false),
      threadOf(packOf(), status: FeedbackStatus.closed),
    ]) {
      final review = await reviews.open(threadOf(packOf()));
      await expectLater(
        reviews.accept(thread, review, review.initiallyTicked, body: body),
        throwsA(isA<SuggestionNotTaken>()),
      );
    }
    expect(await cards.cardsOf('grammar'), hasLength(1));
    expect(written.decisions, isEmpty);
    expect(written.messages, isEmpty);
  });

  test("content naming a file outside the studyset's tree is refused before "
      'anything is written', () async {
    final elsewhere = await assets.add(
      image,
      fileName: 'x.png',
      mimeType: 'image/png',
      studysetId: 'other',
    );
    final thread = threadOf(packOf(imageId: elsewhere));
    final review = await reviews.open(thread);

    await expectLater(
      reviews.accept(thread, review, review.initiallyTicked, body: body),
      throwsA(isA<SuggestionNotTaken>()),
    );
    expect(
      (await studysets.all()).where((s) => s.content.title == 'Serverpod'),
      isEmpty,
    );
    expect(written.decisions, isEmpty);
  });

  test('a file that is not what the draft says it is is refused, and '
      'nothing stays', () async {
    final thread = threadOf(packOf());
    final review = await reviews.open(thread);
    server.draftFiles[(thread.threadId, 'a-pdf')] = sealing.sealFile(
      Uint8List.fromList([9, 9]),
      keyId: 'k-space',
      assetId: 'a-pdf',
    );
    final rowsBefore = (await assetRows.all()).length;

    await expectLater(
      reviews.accept(thread, review, review.initiallyTicked, body: body),
      throwsA(isA<SuggestionNotTaken>()),
    );
    expect((await assetRows.all()).length, rowsBefore);
  });

  test('cancelled, what was written is undone, the changes taken back; '
      'nothing is recorded', () async {
    final thread = threadOf(packOf());
    final review = await reviews.open(thread);
    final abort = AbortSignal();
    final rowsBefore = (await assetRows.all()).length;

    await expectLater(
      reviews.accept(
        thread,
        review,
        review.initiallyTicked,
        body: body,
        // Once the first change is written: 2 files, 6 items, 1 change.
        onProgress: (progress) {
          if (progress.done == 9) {
            abort.abort();
          }
        },
        abort: abort,
      ),
      throwsA(isA<WorkAborted>()),
    );

    expect(
      (await studysets.all()).where((s) => s.content.title == 'Serverpod'),
      isEmpty,
    );
    expect(await notes.notesOf('grammar'), hasLength(1));
    expect(
      (await cards.byId(changedCard))!.content.back.plainText,
      'topic',
    );
    expect(await notes.byId(oldNote), isNotNull);
    expect((await assetRows.all()).length, rowsBefore);
    expect(written.decisions, isEmpty);
    expect(written.messages, isEmpty);
  });
}
