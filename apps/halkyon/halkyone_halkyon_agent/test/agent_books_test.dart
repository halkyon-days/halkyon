@TestOn('posix')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dart_mcp/client.dart';
import 'package:halkyone_content/testing.dart';
import 'package:halkyone_halkyon_agent/src/agent_books.dart';
import 'package:halkyone_halkyon_agent/src/agent_drafts.dart';
import 'package:halkyone_halkyon_agent/src/agent_home.dart';
import 'package:halkyone_halkyon_agent/src/agent_library.dart';
import 'package:halkyone_halkyon_agent/src/agent_server.dart';
import 'package:halkyone_halkyon_agent/src/agent_writer.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:stream_channel/stream_channel.dart';
import 'package:test/test.dart';

/// The agent's books on Jellyfin (Halkyon's ADR 0048, as amended on 20 Dec
/// 2026), over Jellyfin's API as it answers: books alone, added only where
/// the agent is an Editor, saved where its user alone reads them.
void main() {
  final account = JellyfinAccount(
    server: JellyfinServer(
      address: Uri.parse('https://jellyfin.example'),
      id: 'server',
      name: 'Home',
      version: '12.2.0',
    ),
    userId: 'user',
    userName: 'claude',
    token: 'secret-token',
  );
  final pdf = utf8.encode('%PDF-1.7 a book');
  late AgentHome home;
  late PdfSourceRepository pdfs;
  late AgentLibrary library;
  late AssetRepository assets;
  late AgentBooks books;
  late List<http.Request> asked;
  late int downloadStatus;
  late int listStatus;
  late int uploads;

  Map<String, Object?> item(
    String id,
    String name,
    String path, {
    int? size,
    String author = 'Ada Writer',
  }) => {
    'Id': id,
    'Name': name,
    'Type': 'Book',
    'Path': path,
    'People': [
      {'Name': author, 'Type': 'Author'},
    ],
    'MediaSources': [
      {'Size': size ?? pdf.length},
    ],
  };

  setUp(() async {
    asked = [];
    downloadStatus = 200;
    listStatus = 200;
    uploads = 0;
    final client = MockClient((request) async {
      asked.add(request);
      if (request.url.path == '/Items') {
        return http.Response(
          jsonEncode({
            'Items': [
              item('b1', 'Linux Basics', '/books/linux.pdf'),
              item('b2', 'Go in Depth', '/books/go.epub', author: 'Bo Gopher'),
              item('b3', 'Huge', '/books/huge.pdf', size: 1 << 40),
              item('b4', 'Not a PDF', '/books/fake.pdf', size: 4),
            ],
          }),
          listStatus,
        );
      }
      if (downloadStatus != 200) {
        return http.Response('', downloadStatus);
      }
      return http.Response.bytes(
        request.url.path.contains('b4') ? utf8.encode('nope') : pdf,
        200,
      );
    });
    final root = await Directory.systemTemp.createTemp('agent_books');
    home = await AgentHome.open(root, Uri.parse('https://halkyon.example'));
    final studysetGateway = FakeStudysetGateway()
      ..receiveRemoteChange(
        'ubuntu',
        encodeStudysetPayload(StudysetContent.titled('Ubuntu')),
      )
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
      )
      ..receiveRemoteChange(
        'diary',
        encodeStudysetPayload(StudysetContent.titled('Diary')),
      )
      ..shared['ubuntu'] = (space: 'space-1', viewOnly: false)
      ..shared['japanese'] = (space: 'space-2', viewOnly: true);
    final studysets = StudysetRepository(studysetGateway);
    final cards = CardRepository(FakeCardGateway());
    final notes = NoteRepository(FakeNoteGateway());
    final paths = LearningPathRepository(FakeLearningPathGateway());
    final practice = PracticeRepository(FakePracticeGateway());
    assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    final pdfGateway = FakePdfSourceGateway();
    pdfs = PdfSourceRepository(pdfGateway, pdfGateway, assets);
    addTearDown(() async {
      await pdfs.dispose();
      await studysets.dispose();
      await cards.dispose();
      await notes.dispose();
      await paths.dispose();
      await practice.dispose();
      await assets.dispose();
      await root.delete(recursive: true);
    });
    library = AgentLibrary(
      studysets: studysets,
      pdfs: pdfs,
      cards: cards,
      notes: notes,
      paths: paths,
      practice: practice,
      feedback: FeedbackRepository(
        FakeFeedbackWriteGateway(),
        FakeFeedbackServerGateway(),
        cards,
        notes,
        paths,
        assets,
        FakeFeedbackEnvelopes(),
      ),
    );
    books = AgentBooks(
      jellyfin: HttpJellyfinGateway(
        client,
        device: (id: 'device', name: 'Agent', version: '0'),
      ),
      account: account,
      writer: AgentWriter(library),
      pdfs: pdfs,
      folder: home.books,
      upload: () async {
        uploads++;
        return true;
      },
    );
  });

  Matcher refused(String why) => throwsA(
    isA<AgentRefused>().having((r) => r.message, 'message', contains(why)),
  );

  Iterable<http.Request> downloads() =>
      asked.where((request) => request.url.path.endsWith('/Download'));

  group('refuses', () {
    test('adding where it is a Viewer, or nothing is shared with it, before '
        'Jellyfin is asked', () async {
      await expectLater(books.add('japanese', 'b1'), refused('Viewer'));
      await expectLater(books.add('diary', 'b1'), refused('No studyset'));
      expect(asked, isEmpty);
      expect(await pdfs.sourcesOf('japanese'), isEmpty);
    });

    test("what isn't a book there, such as a film's id or a path, never "
        'asking for it', () async {
      for (final id in ['film-1', '../b1', 'b1/../../Users', '']) {
        await expectLater(books.save(id), refused('No book'), reason: id);
        await expectLater(books.add('ubuntu', id), refused('No book'));
      }
      expect(downloads(), isEmpty);
    });

    test('adding a format Halkyon opens not, one too large, and one that '
        "isn't what its name says", () async {
      await expectLater(books.add('ubuntu', 'b2'), refused('not epub'));
      await expectLater(books.add('ubuntu', 'b3'), refused('100 MB'));
      expect(downloads(), isEmpty);
      await expectLater(books.add('ubuntu', 'b4'), refused('notPdf'));
      expect(await pdfs.sourcesOf('ubuntu'), isEmpty);
    });

    test('saying why where its user may not download, or its sign-in '
        'ended; nothing is left behind', () async {
      downloadStatus = 403;
      await expectLater(books.save('b1'), refused('Allow media downloads'));
      expect((await home.books()).listSync(), isEmpty);
      listStatus = 401;
      await expectLater(books.search(''), refused('halkyon-agent jellyfin'));
    });
  });

  test('finds books by title and author, saying which can be added', () async {
    expect(await books.search('gopher DEPTH'), {
      'found': 1,
      'books': [
        {
          'id': 'b2',
          'title': 'Go in Depth',
          'authors': ['Bo Gopher'],
          'format': 'epub',
          'size': pdf.length,
          'addable': false,
        },
      ],
    });
    expect((await books.search(''))['found'], 4);
    expect((await books.search('cooking'))['found'], 0);
    expect(asked.every((request) => request.method == 'GET'), isTrue);
  });

  test(
    'saves a book of any format where its user alone reads it, once',
    () async {
      final saved = await books.save('b2');
      final file = File(saved['path']! as String);
      expect(await file.readAsBytes(), pdf);
      expect(p.extension(file.path), '.epub');
      expect(p.isWithin(home.folder.path, file.path), isTrue);
      expect(FileStat.statSync(file.parent.path).mode & 0x1ff, 0x1c0);
      await books.save('b2');
      expect(downloads(), hasLength(1));
    },
  );

  test('adds a PDF to a studyset it is an Editor of and sends it; again, it '
      'is there already', () async {
    final added = await books.add('ubuntu', 'b1');
    expect((added['added'], added['uploaded']), (true, true));
    final source = (await pdfs.sourcesOf('ubuntu')).single;
    expect((source.id, source.content.title), (added['id'], 'Linux Basics'));
    final again = await books.add('ubuntu', 'b1');
    expect((again['added'], again['id']), (false, added['id']));
    expect(await pdfs.sourcesOf('ubuntu'), hasLength(1));
    expect(uploads, 2);
  });

  test('serves them as tools, told of as it starts; a refusal is the '
      "model's error", () async {
    final toServer = StreamController<String>();
    final toClient = StreamController<String>();
    final agent = AgentServer(
      StreamChannel<String>.withCloseGuarantee(toServer.stream, toClient.sink),
      library,
      sync: () async {},
      drafts: AgentDrafts(
        library: library,
        feedback: library.feedback,
        assets: assets,
        store: MemoryDraftStore(),
      ),
      books: books,
    );
    final client = MCPClient(Implementation(name: 'test', version: '0'));
    addTearDown(() async {
      await client.shutdown();
      await agent.shutdown();
    });
    final server = client.connectServer(
      StreamChannel<String>.withCloseGuarantee(toClient.stream, toServer.sink),
    );
    final initialized = await server.initialize(
      InitializeRequest(
        protocolVersion: ProtocolVersion.latestSupported,
        capabilities: client.capabilities,
        clientInfo: client.implementation,
      ),
    );
    server.notifyInitialized(InitializedNotification());
    expect(initialized.instructions, contains('Jellyfin'));
    expect(
      [for (final tool in (await server.listTools()).tools) tool.name],
      containsAll(['search_books', 'save_book', 'add_book']),
    );
    Future<CallToolResult> call(String name, Map<String, Object?> arguments) =>
        server.callTool(CallToolRequest(name: name, arguments: arguments));
    final found = await call('search_books', {'query': 'linux'});
    expect((found.content.single as TextContent).text, contains('"b1"'));
    final denied = await call('add_book', {
      'studyset_id': 'japanese',
      'book_id': 'b1',
    });
    expect(denied.isError, isTrue);
    expect((denied.content.single as TextContent).text, contains('Viewer'));
  });

  test('its Jellyfin account is kept for its user alone, and refused where '
      'others may read it', () async {
    expect((await home.jellyfin()).account, isNull);
    final state = (await home.jellyfin()).withAccount(account);
    await home.keepJellyfin(state);
    expect(await home.jellyfin(), state);
    final file = File(p.join(home.folder.path, 'jellyfin.json'));
    expect(FileStat.statSync(file.path).mode & 0x1ff, 0x180);
    await Process.run('chmod', ['644', file.path]);
    await expectLater(home.jellyfin(), throwsA(isA<AgentHomeRefused>()));
  });
}
