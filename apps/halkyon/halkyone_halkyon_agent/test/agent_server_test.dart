import 'dart:async';
import 'dart:convert';

import 'package:dart_mcp/client.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_content/testing.dart';
import 'package:halkyone_halkyon_agent/src/agent_drafts.dart';
import 'package:halkyone_halkyon_agent/src/agent_library.dart';
import 'package:halkyone_halkyon_agent/src/agent_server.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_payload.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:stream_channel/stream_channel.dart';
import 'package:test/test.dart';

/// The agent as Claude Code meets it (Halkyon's ADR 0044, D51): an MCP
/// server whose tools read the studysets shared with it and suggest, each
/// read after a sync and each suggestion synced at once, a refusal told to
/// the model as the tool's error.
void main() {
  late FakeFeedbackWriteGateway written;
  late FakeStudysetGateway studysetGateway;
  late ServerConnection server;
  // whether the agent drafts, and what it was told when it started
  late List<String> syncs;
  Exception? syncFails;
  late String cardId;

  setUp(() async {
    studysetGateway = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
      )
      ..shared['japanese'] = (space: 'space-1', viewOnly: true);
    written = FakeFeedbackWriteGateway();
    final studysets = StudysetRepository(studysetGateway);
    final cards = CardRepository(FakeCardGateway());
    final notes = NoteRepository(FakeNoteGateway());
    final assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    final pdfGateway = FakePdfSourceGateway();
    final pdfs = PdfSourceRepository(pdfGateway, pdfGateway, assets);
    await pdfGateway.insert(
      studysetId: 'japanese',
      position: 'a0',
      payload: encodePdfSourcePayload(
        const PdfSourceContent(
          title: 'Serverpod docs',
          fileName: 'serverpod.pdf',
          assetId: 'a1',
          pageCount: 120,
        ),
      ),
    );
    addTearDown(pdfs.dispose);
    cardId = await cards.create(
      'japanese',
      CardContent(
        front: RichContent.plain('猫'),
        back: RichContent.plain('dog'),
      ),
    );
    syncs = [];
    syncFails = null;
    final paths = LearningPathRepository(FakeLearningPathGateway());
    final feedback = FeedbackRepository(
      written,
      FakeFeedbackServerGateway(),
      cards,
      notes,
      paths,
      assets,
      FakeFeedbackEnvelopes(spaces: {'japanese': 'space-1'}),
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

    final toServer = StreamController<String>();
    final toClient = StreamController<String>();
    final agent = AgentServer(
      StreamChannel<String>.withCloseGuarantee(
        toServer.stream,
        toClient.sink,
      ),
      library,
      sync: () async {
        syncs.add('sync');
        if (syncFails case final error?) {
          throw error;
        }
      },
      drafts: AgentDrafts(
        library: library,
        feedback: feedback,
        assets: assets,
        store: MemoryDraftStore(),
      ),
    );
    final client = MCPClient(Implementation(name: 'test', version: '0'));
    server = client.connectServer(
      StreamChannel<String>.withCloseGuarantee(toClient.stream, toServer.sink),
    );
    final initialized = await server.initialize(
      InitializeRequest(
        protocolVersion: ProtocolVersion.latestSupported,
        capabilities: client.capabilities,
        clientInfo: client.implementation,
      ),
    );
    expect(
      initialized.instructions,
      allOf(contains('suggest'), contains('draft')),
    );
    server.notifyInitialized(InitializedNotification());
    await agent.initialized;
    addTearDown(() async {
      await client.shutdown();
      await agent.shutdown();
      await studysets.dispose();
      await cards.dispose();
      await notes.dispose();
      await assets.dispose();
    });
  });

  Future<CallToolResult> call(String tool, Map<String, Object?> arguments) =>
      server.callTool(CallToolRequest(name: tool, arguments: arguments));

  Object? jsonOf(CallToolResult result) =>
      jsonDecode((result.content.single as TextContent).text);

  test('offers its tools, every one reading, suggesting, writing or '
      'drafting, none deleting', () async {
    expect(
      [for (final tool in (await server.listTools()).tools) tool.name],
      unorderedEquals([
        'list_studysets',
        'read_studyset',
        'search_cards',
        'suggest_card_change',
        'suggest_new_card',
        'suggest_note_change',
        'suggest_new_note',
        'report',
        'list_suggestions',
        'reply',
        'write_cards',
        'write_notes',
        'write_studyset',
        'write_topic',
        'write_path',
        'write_steps',
        'write_environment',
        'write_scenarios',
        'start_draft',
        'discard_draft',
        'draft_topic',
        'draft_card',
        'draft_note',
        'draft_path',
        'draft_step',
        'draft_file',
        'draft_remove',
        'draft_move',
        'show_draft',
        'submit_draft',
      ]),
    );
  });

  test('reads after a sync, as JSON', () async {
    final result = await call('read_studyset', {'studyset_id': 'japanese'});

    expect(result.isError, isNot(isTrue));
    expect(syncs, ['sync']);
    expect((jsonOf(result)! as Map)['cards'], [
      {'id': cardId, 'type': 'frontBack', 'front': '猫', 'back': 'dog'},
    ]);
  });

  test('a suggestion goes and is synced at once', () async {
    final result = await call('suggest_card_change', {
      'card_id': cardId,
      'back': 'cat',
      'message': '猫 is a cat.',
    });

    expect(result.isError, isNot(isTrue));
    expect(written.threads.single.json['body'], '猫 is a cat.');
    // Before, to find the card; after, to send it.
    expect(syncs, ['sync', 'sync']);
  });

  test('a refusal, or an argument missing, is an error the model reads, '
      'and nothing is written', () async {
    final refused = await call('read_studyset', {'studyset_id': 'diary'});
    expect(refused.isError, isTrue);
    expect(
      (refused.content.single as TextContent).text,
      contains('No studyset diary'),
    );

    final missing = await call('suggest_new_note', {'studyset_id': 'japanese'});
    expect(missing.isError, isTrue);
    expect(written.threads, isEmpty);
  });

  test('a sync that fails leaves what is held to read, and says so', () async {
    syncFails = Exception('offline');

    final result = await call('list_studysets', {});

    expect(result.isError, isNot(isTrue));
    final json = jsonOf(result)! as Map;
    expect(json['studysets'], hasLength(1));
    expect(json['warning'], contains('Not synced'));
  });

  test('writes what it is an editor of, synced at once, and nothing as a '
      'viewer', () async {
    final arguments = {
      'studyset_id': 'japanese',
      'cards': [
        {'front': '犬', 'back': 'dog'},
      ],
    };
    final refused = await call('write_cards', arguments);
    expect(refused.isError, isTrue);
    expect(
      (refused.content.single as TextContent).text,
      contains('You are a Viewer'),
    );

    studysetGateway.shared['japanese'] = (space: 'space-1', viewOnly: false);
    syncs.clear();
    final result = await call('write_cards', arguments);
    expect(result.isError, isNot(isTrue));
    expect(syncs, ['sync', 'sync']);
    final card = ((jsonOf(result)! as Map)['cards']! as List).single as Map;
    final read =
        jsonOf(await call('read_studyset', {'studyset_id': 'japanese'}))!
            as Map;
    expect((read['cards']! as List).last, {
      'id': card['id'],
      'type': 'frontBack',
      'front': '犬',
      'back': 'dog',
      'version': card['version'],
    });
  });

  test('writes nothing where it could not sync first', () async {
    studysetGateway.shared['japanese'] = (space: 'space-1', viewOnly: false);
    syncFails = Exception('offline');
    final refused = await call('write_notes', {
      'studyset_id': 'japanese',
      'notes': [
        {'title': 'a', 'body': 'b'},
      ],
    });
    expect(refused.isError, isTrue);
    expect(
      (refused.content.single as TextContent).text,
      contains('Nothing written'),
    );
    final read =
        jsonOf(await call('read_studyset', {'studyset_id': 'japanese'}))!
            as Map;
    expect(read['notes'], isEmpty);
  });

  test('a draft is built without syncing, on the agent alone, and syncs '
      'as it starts and as it is submitted, as one suggestion', () async {
    await call('start_draft', {'studyset_id': 'japanese'});
    syncs.clear();

    final topic =
        jsonOf(
              await call('draft_topic', {
                'studyset_id': 'japanese',
                'title': 'Serverpod',
                'introduction': '## Endpoints',
                'license_year': 2026,
              }),
            )!
            as Map;
    final card = await call('draft_card', {
      'studyset_id': 'japanese',
      'topic_id': topic['id'],
      'front': 'What is an endpoint?',
      'back': 'A class of methods the app calls.',
    });
    final step = await call('draft_step', {
      'studyset_id': 'japanese',
      'path_id':
          (jsonOf(
                await call('draft_path', {
                  'studyset_id': 'japanese',
                  'topic_id': topic['id'],
                  'title': 'First steps',
                }),
              )!
              as Map)['id'],
      'kind': 'singleChoice',
      'body': 'Which runs on the server?',
      'exercise': {
        'options': ['Endpoint', 'Widget'],
        'correct': 0,
      },
    });
    final shown =
        jsonOf(
              await call('show_draft', {'studyset_id': 'japanese'}),
            )!
            as Map;

    expect(card.isError, isNot(isTrue));
    expect(step.isError, isNot(isTrue));
    expect(syncs, isEmpty);
    expect((shown['summary']! as Map)['added'], {
      'studyset': 1,
      'card': 1,
      'path': 1,
      'step': 1,
    });

    final submitted =
        jsonOf(
              await call('submit_draft', {
                'studyset_id': 'japanese',
                'message': 'A topic on Serverpod.',
              }),
            )!
            as Map;

    expect(syncs, ['sync', 'sync']);
    expect(submitted['revised'], isFalse);
    final thread = written.threads.single;
    expect(thread.kind, FeedbackKind.draft);
    expect(thread.json['body'], 'A topic on Serverpod.');
  });

  test("a draft tool's refusal is the model's error", () async {
    final none = await call('draft_card', {
      'studyset_id': 'japanese',
      'front': 'x',
    });
    final year = await call('draft_topic', {
      'studyset_id': 'japanese',
      'title': 'x',
      'license_year': 'soon',
    });

    expect(none.isError, isTrue);
    expect((none.content.single as TextContent).text, contains('start_draft'));
    expect(year.isError, isTrue);
  });

  test("reads a studyset's files, and the draft of it that is open", () async {
    final before =
        jsonOf(
              await call('read_studyset', {'studyset_id': 'japanese'}),
            )!
            as Map;
    await call('start_draft', {'studyset_id': 'japanese'});
    await call('draft_card', {'studyset_id': 'japanese', 'front': 'New'});

    final after =
        jsonOf(
              await call('read_studyset', {'studyset_id': 'japanese'}),
            )!
            as Map;

    expect(before.containsKey('draft'), isFalse);
    expect((before['files']! as List).single, {
      'id': isNotEmpty,
      'title': 'Serverpod docs',
      'kind': 'pdf',
      'fileName': 'serverpod.pdf',
      'pages': 120,
    });
    expect(((after['draft']! as Map)['summary']! as Map)['added'], {
      'card': 1,
    });
  });
}
