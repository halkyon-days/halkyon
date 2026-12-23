import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_content/testing.dart';
import 'package:halkyone_halkyon_agent/src/agent_drafts.dart';
import 'package:halkyone_halkyon_agent/src/agent_library.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/draft_payload.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_step_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:test/test.dart';

/// The agent's drafts (Halkyon's ADR 0065, D5, D8, D9): built on its own
/// machine in as many calls as it needs, of the studyset shared with it and
/// its topics alone, then submitted whole, and revised in the same thread.
void main() {
  late FakeFeedbackWriteGateway written;
  late FakeFeedbackServerGateway server;
  late FakeAssetGateway assetRows;
  late AssetRepository assets;
  late CardRepository cards;
  late NoteRepository notes;
  late LearningPathRepository paths;
  late MemoryDraftStore store;
  late Map<String, Uint8List> localFiles;
  late AgentDrafts Function() build;
  late AgentDrafts drafts;
  late String cardId;
  late String noteId;
  late String diaryCard;
  late String pathId;
  var ids = 0;

  setUp(() async {
    ids = 0;
    final studysetGateway = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
      )
      ..receiveRemoteChange(
        'kanji',
        encodeStudysetPayload(StudysetContent.titled('Kanji')),
        parentId: 'japanese',
      )
      ..receiveRemoteChange(
        'diary',
        encodeStudysetPayload(StudysetContent.titled('Diary')),
      )
      ..shared['japanese'] = (space: 'space-1', viewOnly: true)
      ..shared['kanji'] = (space: 'space-1', viewOnly: true);
    written = FakeFeedbackWriteGateway();
    server = FakeFeedbackServerGateway();
    assetRows = FakeAssetGateway();
    final studysets = StudysetRepository(studysetGateway);
    cards = CardRepository(FakeCardGateway());
    notes = NoteRepository(FakeNoteGateway());
    paths = LearningPathRepository(FakeLearningPathGateway());
    assets = AssetRepository(
      assetRows,
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    final pdfGateway = FakePdfSourceGateway();
    final pdfs = PdfSourceRepository(pdfGateway, pdfGateway, assets);
    addTearDown(pdfs.dispose);
    addTearDown(() async {
      await studysets.dispose();
      await cards.dispose();
      await notes.dispose();
      await paths.dispose();
      await assets.dispose();
    });
    cardId = await cards.create(
      'japanese',
      CardContent(
        front: RichContent.plain('猫'),
        back: RichContent.plain('dog'),
      ),
    );
    diaryCard = await cards.create(
      'diary',
      CardContent(
        front: RichContent.plain('Secret'),
        back: RichContent.plain('Mine'),
      ),
    );
    noteId = (await notes.create(
      'kanji',
      NoteContent(title: 'Radicals', body: RichContent.plain('氵 is water.')),
    )).noteId;
    pathId = await paths.createPath(
      'japanese',
      LearningPathContent(title: 'Kana', description: RichContent.empty()),
    );
    final feedback = FeedbackRepository(
      written,
      server,
      cards,
      notes,
      paths,
      assets,
      FakeFeedbackEnvelopes(
        spaces: {'japanese': 'space-1', 'kanji': 'space-1'},
      ),
    );
    final practice = PracticeRepository(FakePracticeGateway());
    addTearDown(practice.dispose);
    final library = AgentLibrary(
      practice: practice,
      studysets: studysets,
      pdfs: pdfs,
      cards: cards,
      notes: notes,
      paths: paths,
      feedback: feedback,
    );
    store = MemoryDraftStore();
    localFiles = {};
    build = () => AgentDrafts(
      library: library,
      feedback: feedback,
      assets: assets,
      store: store,
      readFile: (path) async =>
          localFiles[path] ?? (throw AgentRefused('No file $path.')),
      newId: () => 'n${++ids}',
    );
    drafts = build();
  });

  test('a draft is only of a studyset shared with it, one at a time', () async {
    await expectLater(drafts.start('diary'), throwsA(isA<AgentRefused>()));

    await drafts.start('japanese');

    await expectLater(drafts.start('japanese'), throwsA(isA<AgentRefused>()));
    expect(
      (await drafts.show('japanese'))['summary'],
      const DraftSummary().toJson(),
    );
    await expectLater(
      drafts.card('kanji', front: 'x'),
      throwsA(isA<AgentRefused>()),
      reason: 'kanji has no draft of its own',
    );
    await drafts.discard('japanese');
    await expectLater(drafts.show('japanese'), throwsA(isA<AgentRefused>()));
  });

  test(
    'new topics, nested, with their introduction and bibliography, and '
    'new items in them and in a topic that exists, laid out as a release',
    () async {
      await drafts.start('japanese');
      final serverpod = await drafts.topic(
        'japanese',
        title: 'Serverpod',
        tagline: 'The backend',
        introduction: '# Why\n\nDart on the **server**.',
        bibliography: [
          {'title': 'Serverpod docs', 'url': 'https://docs.serverpod.dev'},
        ],
      );
      final migrations = await drafts.topic(
        'japanese',
        parentId: serverpod,
        title: 'Migrations',
      );
      final card = await drafts.card(
        'japanese',
        topicId: migrations,
        front: 'What does `create-migration` write?',
        back: 'A migration and its *SQL*.',
      );
      final note = await drafts.note(
        'japanese',
        topicId: 'kanji',
        title: 'Strokes',
        body: '- one\n- two',
      );

      final pack = await drafts.pack('japanese');
      expect(pack.studysetId, 'japanese');
      expect(
        pack.items.keys.toSet(),
        {
          '$serverpod/studyset.json',
          '$serverpod/$migrations/studyset.json',
          '$serverpod/$migrations/cards/$card.json',
          'kanji/notes/$note.json',
        },
      );
      final topic = decodeStudysetPayload(
        _bytes(pack.items['$serverpod/studyset.json']!['payload']),
      );
      expect(topic.title, 'Serverpod');
      expect(topic.secondaryTitle, 'The backend');
      expect(
        RichMarkdown.write(topic.description),
        '# Why\n\nDart on the **server**.',
      );
      expect(topic.bibliography.single.title, 'Serverpod docs');
      final cardContent = decodeCardPayload(
        _bytes(
          pack.items['$serverpod/$migrations/cards/$card.json']!['payload'],
        ),
      );
      expect(
        RichMarkdown.write(cardContent.back),
        'A migration and its *SQL*.',
      );
      expect(
        DraftSummary.of(pack).added,
        {
          DraftItemKind.studyset: 2,
          DraftItemKind.card: 1,
          DraftItemKind.note: 1,
        },
      );
      expect(
        (await drafts.show('japanese'))['summary'],
        DraftSummary.of(pack).toJson(),
      );
    },
  );

  test(
    'a change to an item that exists is based on its revisions and '
    'keeps what it does not change; changing it again replaces the change',
    () async {
      await drafts.start('japanese');
      final heads = (await cards.byId(cardId))!.heads;

      await drafts.card('japanese', cardId: cardId, back: 'cat');
      await drafts.card('japanese', cardId: cardId, hints: ['meow']);

      final change = (await drafts.pack('japanese')).changes.single;
      expect(change.kind, DraftItemKind.card);
      expect(change.id, cardId);
      expect(change.basedOn, heads);
      final content = decodeCardPayload(_bytes(change.payload));
      expect(content.front.plainText, '猫');
      expect(content.back.plainText, 'cat');
      expect([for (final hint in content.hints) hint.plainText], ['meow']);
    },
  );

  test("a new item is changed in place, and nothing outside the studyset's "
      'tree is touched', () async {
    await drafts.start('japanese');
    final note = await drafts.note('japanese', title: 'Draft', body: 'one');

    expect(
      await drafts.note('japanese', noteId: note, body: 'two'),
      note,
    );
    final pack = await drafts.pack('japanese');
    expect(pack.items, hasLength(1));
    expect(pack.changes, isEmpty);

    for (final call in [
      () => drafts.card('japanese', cardId: diaryCard, back: 'x'),
      () => drafts.card('japanese', topicId: 'diary', front: 'x'),
      () => drafts.remove('japanese', 'card', diaryCard),
      () => drafts.remove('japanese', 'card', 'nothing'),
      () => drafts.move('japanese', 'card', cardId, topicId: 'diary'),
      () => drafts.card('japanese', front: 'x', type: 'matching'),
      () => drafts.note('japanese', title: 'x', body: '<script>'),
    ]) {
      await expectLater(call(), throwsA(isA<AgentRefused>()));
    }
  });

  test('removing a new topic takes what is in it; removing an item that '
      'exists proposes its removal', () async {
    await drafts.start('japanese');
    final topic = await drafts.topic('japanese', title: 'Serverpod');
    await drafts.card('japanese', topicId: topic, front: 'Endpoint');
    await drafts.note('japanese', noteId: noteId, title: 'Radicals!');

    await drafts.remove('japanese', 'studyset', topic);
    await drafts.remove('japanese', 'note', noteId);

    final pack = await drafts.pack('japanese');
    expect(pack.items, isEmpty);
    expect(pack.changes, isEmpty, reason: "the note's change goes with it");
    expect(pack.removals, [DraftRemoval(kind: DraftItemKind.note, id: noteId)]);
  });

  test('a new item moves with what it holds; one that exists moves as a '
      'change', () async {
    await drafts.start('japanese');
    final topic = await drafts.topic('japanese', title: 'Serverpod');
    final path = await drafts.path('japanese', title: 'First steps');
    final step = await drafts.step(
      'japanese',
      pathId: path,
      kind: 'singleChoice',
      title: 'Which?',
      body: 'Pick one.',
      exercise: {
        'options': ['a', 'b'],
        'correct': 1,
      },
    );

    await drafts.move('japanese', 'path', path, topicId: topic);
    await drafts.move('japanese', 'card', cardId, topicId: 'kanji');
    await expectLater(
      drafts.move('japanese', 'note', noteId, topicId: 'japanese'),
      throwsA(isA<AgentRefused>()),
      reason: 'the app moves no note into another topic',
    );

    final pack = await drafts.pack('japanese');
    expect(pack.items.keys, contains('$topic/paths/$path/path.json'));
    final stepItem = pack.items['$topic/paths/$path/steps/$step.json']!;
    expect(stepItem['stepKind'], 'singleChoice');
    final move = pack.changes.single;
    expect(
      (move.kind, move.id, move.container),
      (
        DraftItemKind.card,
        cardId,
        'kanji',
      ),
    );
    expect(move.payload, isNull);
  });

  test('a step goes in a path that exists, under its own studyset, its '
      'exercise as read_studyset reads it', () async {
    await drafts.start('japanese');

    final step = await drafts.step(
      'japanese',
      pathId: pathId,
      kind: 'multipleChoice',
      body: 'Both.',
      exercise: {
        'options': ['a', 'b'],
        'correct': [0, 1],
      },
      rightFeedback: 'Yes.',
    );

    final item = (await drafts.pack('japanese'))
        .items['paths/$pathId/steps/$step.json']!;
    final content = decodeStepPayload(
      _bytes(item['payload']),
      StepKind.multipleChoice,
    );
    expect(content.exercise, isA<MultipleChoice>());
    expect(content.rightFeedback.plainText, 'Yes.');
    await expectLater(
      drafts.step(
        'japanese',
        pathId: pathId,
        kind: 'singleChoice',
        exercise: {'options': 'not a list'},
      ),
      throwsA(isA<AgentRefused>()),
    );
  });

  test("a file from the agent's machine goes in as the studyset's file once "
      'submitted; a PDF as a source, another named in Markdown', () async {
    await drafts.start('japanese');
    localFiles['/docs/serverpod.pdf'] = Uint8List.fromList(
      utf8.encode('%PDF-1.7 the docs'),
    );
    localFiles['/docs/diagram.png'] = Uint8List.fromList([137, 80, 78, 71]);
    final pdf = await drafts.file(
      'japanese',
      path: '/docs/serverpod.pdf',
      title: 'Serverpod docs',
    );
    final image = await drafts.file('japanese', path: '/docs/diagram.png');
    expect(pdf['markdown'], isNull);
    final markdown = image['markdown']! as String;
    await drafts.note('japanese', title: 'Diagram', body: markdown);

    await drafts.submit('japanese', message: 'Docs and a diagram.');

    final ref = DraftRef.fromJson(written.threads.single.json['draft'])!;
    expect(ref.files, hasLength(2));
    final packRow = (await assetRows.byId(ref.pack))!;
    expect(packRow.mimeType, draftMediaType);
    // The pack names the files by the asset rows they have now.
    final pack = decodeDraftPack((await assets.plainOf(ref.pack))!.bytes);
    final index = pack.items['files.json']!;
    expect(index.keys.toSet(), ref.files.toSet());
    final text = jsonEncode(pack.items);
    expect(text, isNot(contains(pdf['file']! as String)));
    expect(text, contains(pdf['id']! as String));
    for (final assetId in ref.files) {
      expect(await assetRows.byId(assetId), isNotNull);
    }
    expect(
      index.values.map((file) => (file! as Map)['mimeType']).toSet(),
      {'application/pdf', 'image/png'},
    );
  });

  test('submitting again revises the draft in its thread, and frees what '
      'the earlier version alone named (D8)', () async {
    await drafts.start('japanese');
    localFiles['/docs/a.pdf'] = Uint8List.fromList(utf8.encode('%PDF a'));
    await drafts.file('japanese', path: '/docs/a.pdf');
    await drafts.card('japanese', front: 'One');
    final first = await drafts.submit('japanese', message: 'First.');
    final firstRef = DraftRef.fromJson(written.threads.single.json['draft'])!;
    server.gathered = [
      FeedbackThread(
        threadId: first['thread']! as String,
        publicId: 'space-1',
        studysetTitle: 'Japanese',
        location: '',
        kind: FeedbackKind.draft,
        writer: const PublicPerson(handle: 'helper'),
        target: const FeedbackTarget(
          kind: FeedbackTargetKind.studyset,
          item: 'japanese',
          version: 0,
        ),
        createdAt: DateTime.utc(2026, 11, 27),
        space: 'space-1',
        studysetId: 'japanese',
        draft: firstRef,
        mine: true,
      ),
    ];

    await drafts.card('japanese', front: 'Two');
    final second = await drafts.submit('japanese', message: 'Added Two.');

    expect(second['thread'], first['thread']);
    expect(written.threads, hasLength(1));
    final reply = written.messages.single;
    final secondRef = DraftRef.fromJson(reply.json['draft'])!;
    expect(secondRef.summary.added[DraftItemKind.card], 2);
    // The unchanged file is the same row; the first pack is freed.
    expect(secondRef.files, firstRef.files);
    expect(await assetRows.byId(firstRef.pack), isNull);
    expect(await assetRows.byId(secondRef.pack), isNotNull);
  });

  test('a draft is kept between runs, as its store holds it', () async {
    await drafts.start('japanese');
    await drafts.card('japanese', front: 'Kept');

    expect(store.drafts.keys, ['japanese']);
    final again = build();
    expect(
      (await again.pack('japanese')).items.values.single['id'],
      isNotEmpty,
    );
  });
}

ByteData _bytes(Object? json) =>
    ByteData.sublistView(utf8.encode(jsonEncode(json)));
