import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_content/testing.dart';
import 'package:halkyone_halkyon_agent/src/agent_library.dart';
import 'package:halkyone_halkyon_agent/src/agent_writer.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/environment_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:test/test.dart';

/// What the agent writes itself (Halkyon's ADR 0044, D10 as amended on 20 Dec
/// 2026): only in studysets it is an Editor of, never over what it hasn't
/// read, and never a deletion.
void main() {
  late FakeStudysetGateway studysetGateway;
  late StudysetRepository studysets;
  late CardRepository cards;
  late NoteRepository notes;
  late LearningPathRepository paths;
  late PracticeRepository practice;
  late AgentLibrary library;
  late AgentWriter writer;

  /// Ubuntu and its topic Files it edits, Japanese it views, Diary isn't
  /// shared with it.
  setUp(() {
    studysetGateway = FakeStudysetGateway();
    for (final (id, parent) in [
      ('ubuntu', null),
      ('files', 'ubuntu'),
      ('japanese', null),
      ('diary', null),
    ]) {
      studysetGateway.receiveRemoteChange(
        id,
        encodeStudysetPayload(StudysetContent.titled(id)),
        parentId: parent,
      );
    }
    studysetGateway
      ..shared['ubuntu'] = (space: 'space-1', viewOnly: false)
      ..shared['files'] = (space: 'space-1', viewOnly: false)
      ..shared['japanese'] = (space: 'space-2', viewOnly: true);
    studysets = StudysetRepository(studysetGateway);
    cards = CardRepository(FakeCardGateway());
    notes = NoteRepository(FakeNoteGateway());
    paths = LearningPathRepository(FakeLearningPathGateway());
    practice = PracticeRepository(FakePracticeGateway());
    final assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    final pdfGateway = FakePdfSourceGateway();
    final pdfs = PdfSourceRepository(pdfGateway, pdfGateway, assets);
    addTearDown(() async {
      await pdfs.dispose();
      await studysets.dispose();
      await cards.dispose();
      await notes.dispose();
      await paths.dispose();
      await practice.dispose();
      await assets.dispose();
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
        FakeFeedbackEnvelopes(spaces: {'ubuntu': 'space-1'}),
      ),
    );
    writer = AgentWriter(library);
  });

  Matcher refused(String why) => throwsA(
    isA<AgentRefused>().having((r) => r.message, 'message', contains(why)),
  );

  /// The [list] of the studyset [id] as it is read.
  Future<List<Map<String, Object?>>> read(String id, String list) async => [
    for (final item
        in (await library.studyset(id))[list] as List<Object?>? ?? const [])
      item! as Map<String, Object?>,
  ];

  final environment = {'title': 'Ubuntu', 'fresh_vm': true};
  final scenario = {
    'title': 'A full disk',
    'task': 'Find it.',
    'check': 'true',
  };

  group('refuses', () {
    test('everything where it is a Viewer, and where nothing is shared with '
        'it', () async {
      final path = await paths.createPath('japanese', _path('Path'));
      for (final (id, why) in [
        ('japanese', 'Viewer'),
        ('diary', 'No studyset diary is shared'),
      ]) {
        for (final write in <Future<Object?> Function()>[
          () => writer.cards(id, [
            {'front': 'a', 'back': 'b'},
          ]),
          () => writer.notes(id, [
            {'title': 'a', 'body': 'b'},
          ]),
          () => writer.topic(id, title: 'New'),
          () => writer.studyset(id, version: 'v', title: 'New'),
          () => writer.path(id, title: 'New'),
          () => writer.environment(id, environment),
          () => writer.scenarios(id, 'env', [scenario]),
        ]) {
          await expectLater(write(), refused(why));
        }
      }
      await expectLater(
        writer.steps('japanese', path, [
          {'kind': 'info', 'title': 'a', 'body': 'b'},
        ]),
        refused('Viewer'),
      );
      expect(await cards.cardsOf('japanese'), isEmpty);
      expect(await notes.notesOf('japanese'), isEmpty);
      expect(await paths.stepsOf(path), isEmpty);
      expect(await practice.environmentsOf('japanese'), isEmpty);
      expect(await studysets.all(), hasLength(4));
    });

    test('once it was made a Viewer', () async {
      await writer.cards('ubuntu', [
        {'front': 'ls', 'back': 'lists'},
      ]);
      studysetGateway.shared['ubuntu'] = (space: 'space-1', viewOnly: true);
      await expectLater(
        writer.cards('ubuntu', [
          {'front': 'cd', 'back': 'changes'},
        ]),
        refused('Viewer'),
      );
    });

    test('an item of another studyset, named through one it edits', () async {
      final card = await cards.create(
        'japanese',
        CardContent(
          front: RichContent.plain('猫'),
          back: RichContent.plain('cat'),
        ),
      );
      final note = await notes.create(
        'diary',
        NoteContent(title: 'Mine', body: RichContent.plain('Secret')),
      );
      await expectLater(
        writer.cards('ubuntu', [
          {'id': card, 'version': 'x', 'front': 'dog'},
        ]),
        refused('No card $card in ubuntu'),
      );
      await expectLater(
        writer.notes('ubuntu', [
          {'id': note.noteId, 'version': 'x', 'body': 'mine now'},
        ]),
        refused('No note'),
      );
      final path = await paths.createPath('japanese', _path('Path'));
      await expectLater(
        writer.path('ubuntu', id: path, version: 'x', title: 'Mine'),
        refused('No path'),
      );
      final env = await practice.createEnvironment(
        'diary',
        const EnvironmentContent(title: 'Own'),
      );
      await expectLater(
        writer.scenarios('ubuntu', env.id, [scenario]),
        refused('No environment'),
      );
    });

    test('a change of what was edited since it was read, or not read at '
        'all', () async {
      await writer.cards('ubuntu', [
        {'front': 'ls', 'back': 'list'},
      ]);
      final card = (await read('ubuntu', 'cards')).single;
      final kept = (await cards.cardsOf('ubuntu')).single;
      await cards.save(
        kept,
        kept.content.copyWith(back: RichContent.plain('lists a folder')),
      );
      await expectLater(
        writer.cards('ubuntu', [
          {'id': card['id'], 'version': card['version'], 'back': 'prints'},
        ]),
        refused('changed since you read it'),
      );
      await expectLater(
        writer.cards('ubuntu', [
          {'id': card['id'], 'back': 'prints'},
        ]),
        refused('version'),
      );
      expect(
        (await cards.cardsOf('ubuntu')).single.content.back.plainText,
        'lists a folder',
      );

      final path = await writer.path('ubuntu', title: 'First steps');
      await paths.updatePath(path['id']! as String, _path('Renamed'));
      await expectLater(
        writer.path(
          'ubuntu',
          id: path['id']! as String,
          version: path['version']! as String,
          title: 'Mine',
        ),
        refused('changed since you read it'),
      );
    });

    test('a batch with one bad item whole, nothing written', () async {
      for (final bad in <Map<String, Object?>>[
        {'back': 'no front'},
        {'front': 'x', 'type': 'kanji'},
        {'front': '<script>x</script>'},
        {'front': 'x', 'fornt': 'typo'},
      ]) {
        await expectLater(
          writer.cards('ubuntu', [
            {'front': 'ls', 'back': 'lists'},
            bad,
          ]),
          throwsA(isA<AgentRefused>()),
          reason: '$bad',
        );
      }
      expect(await cards.cardsOf('ubuntu'), isEmpty);
    });

    test('a scenario without a check, and a script too long for the '
        'app', () async {
      final env = await writer.environment('ubuntu', environment);
      final id = env['id']! as String;
      await expectLater(
        writer.scenarios('ubuntu', id, [
          {'title': 'a', 'task': 'b'},
        ]),
        refused('check'),
      );
      await expectLater(
        writer.scenarios('ubuntu', id, [
          {...scenario, 'setup': 'x' * 20001},
        ]),
        refused('20000'),
      );
      expect(await practice.scenariosOf('ubuntu'), isEmpty);
    });

    test('a studyset as its own topic', () async {
      final version = (await library.studyset('ubuntu'))['version'];
      await expectLater(
        writer.topic(
          'ubuntu',
          id: 'ubuntu',
          version: version as String?,
          title: 'Mine',
        ),
        refused('No topic'),
      );
    });
  });

  group('the studyset itself', () {
    Future<String> version(String id) async =>
        (await library.studyset(id))['version']! as String;

    test('its title, tagline, introduction, subject and colour, the rest of '
        'it kept; a subject brings its colour', () async {
      await studysets.updateContent(
        'ubuntu',
        StudysetContent(
          title: 'ubuntu',
          description: RichContent.plain('As it was.'),
          license: 'CC-BY-4.0',
          codeLanguage: 'bash',
        ),
      );
      final said = await writer.studyset(
        'ubuntu',
        version: await version('ubuntu'),
        title: 'The Linux Command Line',
        tagline: 'A complete introduction',
        subject: 'it-operations',
      );
      var read = await library.studyset('ubuntu');
      expect(read['title'], 'The Linux Command Line');
      expect(read['tagline'], 'A complete introduction');
      expect(read['introduction'], 'As it was.');
      expect((read['subject'], read['color']), ('it-operations', 'pine'));
      expect(read['version'], said['version']);
      final kept = (await studysets.all())
          .singleWhere((s) => s.id == 'ubuntu')
          .content;
      expect((kept.license, kept.codeLanguage), ('CC-BY-4.0', 'bash'));

      await writer.studyset(
        'ubuntu',
        version: said['version']! as String,
        tagline: '',
        subject: 'languages',
        color: 'ocean',
      );
      read = await library.studyset('ubuntu');
      expect(read['tagline'], isNull);
      expect((read['subject'], read['color']), ('languages', 'ocean'));
    });

    test("a topic's too, but its subject, which is its studyset's", () async {
      await writer.studyset(
        'files',
        version: await version('files'),
        color: 'fern',
      );
      expect((await library.studyset('files'))['color'], 'fern');
      await expectLater(
        writer.studyset(
          'files',
          version: await version('files'),
          subject: 'languages',
        ),
        refused("its studyset's"),
      );
    });

    test('refused without its version, once it changed, and for a subject, '
        'colour or title the app has none of', () async {
      final read = await version('ubuntu');
      for (final (write, why) in [
        (writer.studyset('ubuntu', title: 'New'), 'needs the version'),
        (
          writer.studyset('ubuntu', version: read, subject: 'linux'),
          '"subject" is one of',
        ),
        (
          writer.studyset('ubuntu', version: read, color: '#ff0000'),
          '"color" is one of',
        ),
        (writer.studyset('ubuntu', version: read, title: ' '), '"title" has'),
        (
          writer.studyset('ubuntu', version: read, tagline: 'a' * 121),
          '"tagline" has',
        ),
      ]) {
        await expectLater(write, refused(why));
      }
      expect(await version('ubuntu'), read);

      await studysets.updateContent('ubuntu', StudysetContent.titled('Theirs'));
      await expectLater(
        writer.studyset('ubuntu', version: read, title: 'Mine'),
        refused('changed since you read it'),
      );
    });
  });

  test('a Viewer is shown no versions, as it changes nothing', () async {
    expect((await library.studyset('japanese'))['version'], isNull);
    expect((await library.studyset('ubuntu'))['version'], isNotNull);
  });

  test('cards are written many at once, in their order, and changed by the '
      'parts given', () async {
    final made = await writer.cards('files', [
      for (final command in ['ls', 'cd', 'pwd'])
        {'front': '`$command`', 'back': 'What it does'},
    ]);
    expect(made, hasLength(3));
    final listed = await read('files', 'cards');
    expect([for (final c in listed) c['front']], ['`ls`', '`cd`', '`pwd`']);
    expect(
      [for (final c in listed) (c['id'], c['version'])],
      [
        for (final c in made) (c['id'], c['version']),
      ],
    );

    final changed = await writer.cards('files', [
      {
        'id': made.first['id'],
        'version': made.first['version'],
        'hints': ['Short for list'],
      },
    ]);
    final first = (await read('files', 'cards')).first;
    expect(first['back'], 'What it does');
    expect(first['hints'], ['Short for list']);
    expect(first['version'], changed.single['version']);
    expect(first['version'], isNot(made.first['version']));
  });

  test('notes, a topic, and a path with its steps', () async {
    final note = (await writer.notes('files', [
      {'title': 'Moving around', 'body': '**cd** moves.'},
    ])).single;
    await writer.notes('files', [
      {'id': note['id'], 'version': note['version'], 'title': 'Moving'},
    ]);
    final read0 = (await read('files', 'notes')).single;
    expect((read0['title'], read0['body']), ('Moving', '**cd** moves.'));

    final topic = await writer.topic('ubuntu', title: 'Users');
    final id = topic['id']! as String;
    expect(
      (await studysets.all()).singleWhere((s) => s.id == id).parentId,
      'ubuntu',
    );
    studysetGateway.shared[id] = (space: 'space-1', viewOnly: false);
    await writer.topic(
      'ubuntu',
      id: id,
      version: topic['version']! as String,
      introduction: 'Who may do *what*.',
    );
    expect((await library.studyset(id))['introduction'], 'Who may do *what*.');
    expect((await library.studyset(id))['title'], 'Users');

    final path = await writer.path('files', title: 'First steps');
    final steps = await writer.steps('files', path['id']! as String, [
      {'kind': 'info', 'title': 'Look', 'body': 'Type `ls`.'},
      {
        'kind': 'singleChoice',
        'title': 'Which lists?',
        'exercise': {
          'options': ['ls', 'cd'],
          'correct': 0,
        },
      },
    ]);
    await writer.steps('files', path['id']! as String, [
      {
        'id': steps.first['id'],
        'version': steps.first['version'],
        'title': 'Look around',
      },
    ]);
    final [info as Map, choice as Map] =
        (await read('files', 'paths')).single['steps']! as List;
    expect((info['title'], info['body']), ('Look around', 'Type `ls`.'));
    expect(choice['kind'], 'singleChoice');
  });

  test('an environment and its scenarios, one of a topic in the environment '
      'above it', () async {
    final env = await writer.environment('ubuntu', environment);
    final id = env['id']! as String;
    final made = (await writer.scenarios('files', id, [
      {
        ...scenario,
        'setup': 'fallocate -l 1G big',
        'hints': ['Try `du`.'],
        'solution': 'Delete `big`.',
      },
    ])).single;

    expect((await read('ubuntu', 'environments')).single, {
      'id': id,
      'title': 'Ubuntu',
      'release': '24.04',
      'cpus': 2,
      'memory_mb': 2048,
      'disk_gb': 10,
      'cloud_init': '',
      'fresh_vm': true,
      'version': env['version'],
    });
    expect((await read('files', 'scenarios')).single, {
      'id': made['id'],
      'environment_id': id,
      'title': 'A full disk',
      'task': 'Find it.',
      'setup': 'fallocate -l 1G big',
      'check': 'true',
      'hints': ['Try `du`.'],
      'solution': 'Delete `big`.',
      'version': made['version'],
    });

    await writer.scenarios('files', id, [
      {'id': made['id'], 'version': made['version'], 'check': 'test ! -e big'},
    ]);
    final changed = (await practice.scenariosOf('files')).single.content;
    expect(changed.check, 'test ! -e big');
    expect(changed.setup, 'fallocate -l 1G big');

    await writer.environment('ubuntu', {
      'id': id,
      'version': env['version'],
      'memory_mb': 1024,
    });
    final kept = (await practice.environmentsOf('ubuntu')).single.content;
    expect((kept.memoryMb, kept.freshVm), (1024, true));
  });
}

LearningPathContent _path(String title) => LearningPathContent.titled(title);
