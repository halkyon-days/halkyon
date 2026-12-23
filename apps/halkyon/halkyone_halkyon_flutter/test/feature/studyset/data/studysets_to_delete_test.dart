import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart'
    show SharedSpaceGateway, SpaceRole;
import 'package:halkyone_app/testing.dart'
    show
        FakeFileServerGateway,
        FakeSharedKeysServer,
        FakeSharedSpaceServer,
        MemoryFileCache;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/environment_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/studysets_to_delete.dart';

void main() {
  late FakeStudysetGateway gateway;
  late StudysetRepository studysets;
  late CardRepository cards;
  late NoteRepository notes;
  late LearningPathRepository paths;
  late AssetRepository assets;
  late PdfSourceRepository pdfs;
  late PracticeRepository practice;
  late FakeSharedSpaceServer server;

  setUp(() {
    gateway = FakeStudysetGateway();
    studysets = StudysetRepository(gateway);
    cards = CardRepository(FakeCardGateway());
    notes = NoteRepository(FakeNoteGateway());
    paths = LearningPathRepository(FakeLearningPathGateway());
    assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    pdfs = fakePdfSources(FakePdfSourceGateway(), assets);
    practice = PracticeRepository(FakePracticeGateway());
    server = FakeSharedSpaceServer(FakeSharedKeysServer())
      ..addPerson('ada', handle: 'ada')
      ..addPerson('ben', handle: 'ben');
  });
  tearDown(() async {
    await studysets.dispose();
    await cards.dispose();
    await notes.dispose();
    await paths.dispose();
    await pdfs.dispose();
    await practice.dispose();
    await assets.dispose();
  });

  Future<StudysetsToDelete> plan(
    Set<String> chosen, {
    Map<String, StudyProgress> progress = const {},
    SharedSpaceGateway? spaces,
  }) => studysetsToDelete(
    chosen,
    studysets: studysets,
    cards: cards,
    notes: notes,
    paths: paths,
    pdfs: pdfs,
    practice: practice,
    progress: progress,
    spaces: spaces ?? server.as('ada'),
  );

  Future<String> studyset(String title, {String? inside}) =>
      studysets.create(StudysetContent.titled(title), parentId: inside);

  List<String> titles(List<StudysetToDelete> each) => [
    for (final one in each) one.studyset.content.title,
  ];

  test("the person's own wait in Recently deleted, those holding something "
      'first, topics and practice counted as holding', () async {
    final empty = await studyset('Empty');
    final topics = await studyset('Topics');
    await studyset('Inside', inside: topics);
    final practised = await studyset('Practised');
    await practice.createEnvironment(
      practised,
      const EnvironmentContent(title: 'VM'),
    );
    final written = await studyset('Written');
    final inside = await studyset('Chapter', inside: written);
    await cards.create(
      inside,
      CardContent(front: RichContent.empty(), back: RichContent.empty()),
    );
    await studyset('Not chosen');

    final found = await plan({empty, topics, practised, written, 'gone'});

    expect(titles(found.recoverable), [
      'Topics',
      'Practised',
      'Written',
      'Empty',
    ]);
    expect(found.recoverable.map((each) => each.holds), const [
      StudysetHoldings(topics: 1),
      StudysetHoldings(practice: 1),
      StudysetHoldings(topics: 1, cards: 1),
      StudysetHoldings(),
    ]);
    expect((found.count, found.notEmpty), (4, 3));
    expect(found.forEveryone, isEmpty);
    expect(found.notTheirs, isEmpty);
  });

  test('one the library shows cards of is never taken for empty, though '
      'none are read here yet', () async {
    final loading = await studyset('Loading');

    final found = await plan(
      {loading},
      progress: {
        loading: const StudyProgress(
          cards: 7,
          due: 0,
          reviewsDue: 0,
          mature: 0,
        ),
      },
    );

    expect(found.recoverable.single.holds, const StudysetHoldings(cards: 7));
    expect(found.notEmpty, 1);
  });

  test("a shared one goes for everyone where the person owns it; another's "
      "isn't theirs to delete, Editor or not", () async {
    final own = await server.as('ada').create('studyset');
    final others = await server.as('ben').create('studyset');
    await server.as('ben').invite(others, 'ada', SpaceRole.editor);
    await server.joinAll('ada');
    final mine = await studyset('Mine');
    final his = await studyset('His');
    gateway.shared
      ..[mine] = (space: own, viewOnly: false)
      ..[his] = (space: others, viewOnly: false);

    final found = await plan({mine, his});
    expect(titles(found.forEveryone), ['Mine']);
    expect(titles(found.notTheirs), ['His']);
    expect(found.recoverable, isEmpty);
    expect(found.count, 1);
  });

  test("a shared one in a space the instance doesn't list is nobody's to "
      'delete', () async {
    final shared = await studyset('Shared');
    gateway.shared[shared] = (space: 'unknown', viewOnly: false);

    final found = await plan({shared});
    expect(titles(found.notTheirs), ['Shared']);
    expect(found.count, 0);
  });

  test("where the instance can't be asked who owns a shared one, nothing is "
      'said of it; the person needs no instance for their own', () async {
    final own = await studyset('Own');
    final shared = await studyset('Shared');
    gateway.shared[shared] = (space: 'unknown', viewOnly: false);

    await expectLater(
      plan({own, shared}, spaces: _Unreachable()),
      throwsA(isA<StateError>()),
    );
    final found = await plan({own}, spaces: _Unreachable());
    expect(titles(found.recoverable), ['Own']);
  });
}

final class _Unreachable() extends Fake implements SharedSpaceGateway {
  @override
  Future<Never> mine() async => throw StateError('offline');
}
