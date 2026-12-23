import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/feature/archive/data/project_archive_file.dart';
import 'package:halkyone_myrmex_flutter/src/feature/archive/data/project_exporter.dart';
import 'package:halkyone_myrmex_flutter/src/feature/archive/data/project_importer.dart';
import 'package:halkyone_myrmex_flutter/src/feature/archive/model/project_archive.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_sealing.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/data/comment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/model/comment.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/data/label_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/model/label.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/project_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/data/section_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/model/section.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

import '../../support/memory_attachment_gateway.dart';
import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_sealed_row_gateway.dart';

/// A project's export and import (ADR 0052, D17): a project with its
/// sub-projects, sections, tasks, comments, attachments and labels written
/// out as a `.zip` and read back under new IDs, as a backup, a way between
/// accounts, and the copy sharing makes.
void main() {
  final crypto = SodiumAccountCrypto();
  late UnlockedAccountKeys alice;
  late UnlockedAccountKeys bob;

  setUpAll(() async {
    alice = (await crypto.newAccount('alice password')).keys;
    bob = (await crypto.newAccount('bob password')).keys;
  });

  final opened = <_Person>[];
  tearDown(() async {
    for (final person in opened) {
      await person.dispose();
    }
    opened.clear();
  });

  Future<_Person> personOf(
    UnlockedAccountKeys account, {
    int? automaticReminder,
  }) async {
    final person = _Person(account, automaticReminder);
    opened.add(person);
    await person.keys.refresh();
    return person;
  }

  final receipt = (
    name: 'receipt.png',
    mimeType: 'image/png',
    bytes: Uint8List.fromList(utf8.encode('a receipt, drawn')),
  );

  /// Home with its sub-project Garden, a section, a task with a sub-task,
  /// a label, a comment with a file, and an unrelated project beside them.
  Future<({String home, String garden, String task, String sub})> seed(
    _Person person,
  ) async {
    await person.projects.ensureInbox();
    final work = await person.projects.save(const ProjectContent(name: 'Work'));
    final home = await person.projects.save(
      const ProjectContent(
        name: 'Home',
        color: PaletteColor.fern,
        position: 2,
        favorite: true,
      ),
    );
    final garden = await person.projects.save(
      ProjectContent(name: 'Garden', parentId: home),
    );
    final errand = await person.labels.add(const LabelContent(name: 'Errand'));
    await person.labels.add(const LabelContent(name: 'Unused'));
    final shelf = await person.sections.add(
      SectionContent(name: 'Shelves', projectId: home),
    );
    final task = await person.tasks.add(
      TaskContent(
        title: 'Build the shelf',
        projectId: home,
        sectionId: shelf,
        labelIds: [errand],
        date: const TaskDate(Day(2026, 11, 21), time: 10 * 60),
        reminders: const [15],
      ),
    );
    final sub = await person.tasks.add(
      TaskContent(title: 'Buy screws', projectId: home, parentId: task),
    );
    await person.tasks.add(
      TaskContent(
        title: 'Water roses',
        projectId: garden,
        date: const TaskDate(Day(2026, 11, 22), time: 8 * 60),
      ),
    );
    await person.tasks.add(TaskContent(title: 'Report', projectId: work));
    final comment = await person.comments.add(
      CommentContent(
        taskId: task,
        text: noteOf('Oak, not pine'),
        writtenAt: DateTime.utc(2026, 11, 18, 9),
      ),
    );
    await person.attachments.add(receipt, taskId: task, commentId: comment);
    return (home: home, garden: garden, task: task, sub: sub);
  }

  group('the archive file', () {
    test('keeps everything as it was', () async {
      final alice_ = await personOf(alice);
      final seeded = await seed(alice_);
      final archive = await alice_.exporter.export(seeded.home);

      final read = readProjectArchive(zipProjectArchive(archive));

      expect(read, archive);
      expect(read.files.values.single, receipt.bytes);
    });

    test('of something else, or without its index, is no archive', () {
      expect(
        () => readProjectArchive(Uint8List.fromList(utf8.encode('no zip'))),
        _refused(ArchiveRefusal.notAnArchive),
      );
      expect(
        () => readProjectArchive(_zip({'notes.txt': utf8.encode('hello')})),
        _refused(ArchiveRefusal.notAnArchive),
      );
    });

    test('of a newer version, or with a row of a newer schema, is not '
        'read at all', () {
      expect(
        () => readProjectArchive(
          _zip({'myrmex.json': _index(version: 2)}),
        ),
        _refused(ArchiveRefusal.unreadable),
      );
      expect(
        () => readProjectArchive(
          _zip({
            'myrmex.json': _index(
              projects: [
                {
                  'id': 'p',
                  'payload': {'schemaVersion': 2, 'name': 'Home'},
                },
              ],
            ),
          }),
        ),
        _refused(ArchiveRefusal.unreadable),
      );
    });

    test('lacking a file, or holding one changed, is refused', () async {
      final alice_ = await personOf(alice);
      final archive = await alice_.exporter.export((await seed(alice_)).home);
      final hash = archive.files.keys.single;
      final zipped = ZipDecoder().decodeBytes(zipProjectArchive(archive));

      final missing = _zip({
        for (final file in zipped.files)
          if (!file.name.startsWith('files/')) file.name: file.content,
      });
      final changed = _zip({
        for (final file in zipped.files)
          file.name: file.name == 'files/$hash'
              ? utf8.encode('another receipt')
              : file.content,
      });

      expect(
        () => readProjectArchive(missing),
        _refused(ArchiveRefusal.fileMissing),
      );
      expect(
        () => readProjectArchive(changed),
        _refused(ArchiveRefusal.fileMissing),
      );
    });
  });

  group('the export', () {
    test('takes the project with its sub-projects, their sections, tasks, '
        'sub-tasks, comments, files and the labels they carry, and nothing '
        'else', () async {
      final alice_ = await personOf(alice);
      final seeded = await seed(alice_);

      final archive = await alice_.exporter.export(seeded.home);

      expect(archive.topId, seeded.home);
      expect(archive.top.name, 'Home');
      expect(
        archive.projects.map((p) => p.content.name),
        unorderedEquals(['Home', 'Garden']),
      );
      expect(archive.sections.single.content.name, 'Shelves');
      expect(
        archive.tasks.map((t) => t.content.title),
        unorderedEquals(['Build the shelf', 'Buy screws', 'Water roses']),
      );
      expect(archive.comments.single.content.taskId, seeded.task);
      expect(archive.attachments.single.content.name, 'receipt.png');
      expect(archive.labels.map((l) => l.content.name), ['Errand']);
      expect(archive.files.values.single, receipt.bytes);
    });

    test('of a sub-project starts there', () async {
      final alice_ = await personOf(alice);
      final seeded = await seed(alice_);

      final archive = await alice_.exporter.export(seeded.garden);

      expect(archive.projects.map((p) => p.content.name), ['Garden']);
      expect(archive.tasks.single.content.title, 'Water roses');
    });

    test('of the Inbox is refused', () async {
      final alice_ = await personOf(alice);
      final inbox = await alice_.projects.ensureInbox();

      expect(
        () => alice_.exporter.export(inbox),
        throwsA(
          isA<ProjectExportRefused>().having(
            (e) => e.reason,
            'reason',
            ProjectExportRefusal.inbox,
          ),
        ),
      );
    });

    test("is refused where an attachment's file can't be had now", () async {
      final alice_ = await personOf(alice);
      final seeded = await seed(alice_);
      // Another device of hers, which never had the file, offline.
      final laptop = await personOf(alice)
        ..shareRowsWith(alice_);
      laptop.server.failCalls = Exception('offline');

      expect(
        () => laptop.exporter.export(seeded.home),
        throwsA(
          isA<ProjectExportRefused>().having(
            (e) => e.reason,
            'reason',
            ProjectExportRefusal.fileMissing,
          ),
        ),
      );
    });
  });

  group('the import', () {
    test('writes it all under new IDs, linked as before, at the top level '
        "after the person's projects", () async {
      final alice_ = await personOf(alice);
      final archive = await alice_.exporter.export((await seed(alice_)).home);
      final bob_ = await personOf(bob);
      await bob_.projects.ensureInbox();
      await bob_.projects.save(const ProjectContent(name: 'Mine', position: 5));

      final top = await bob_.importer.import(archive);

      final projects = {
        for (final p in await bob_.projects.all()) p.content!.name: p,
      };
      expect(projects['Home']!.id, top);
      expect(projects['Home']!.content!.parentId, isNull);
      expect(projects['Home']!.content!.position, greaterThan(5));
      expect(projects['Home']!.content!.favorite, isTrue);
      expect(projects['Garden']!.content!.parentId, top);
      final oldIds = {
        ...archive.projects.map((p) => p.id),
        ...archive.tasks.map((t) => t.id),
      };
      expect(oldIds, isNot(contains(top)));

      final tasks = {
        for (final t in await bob_.tasks.all()) t.content!.title: t,
      };
      final shelf = (await bob_.sections.all()).single;
      expect(shelf.content!.projectId, top);
      expect(tasks['Build the shelf']!.content!.sectionId, shelf.id);
      expect(
        tasks['Buy screws']!.content!.parentId,
        tasks['Build the shelf']!.id,
      );
      expect(
        tasks['Water roses']!.content!.projectId,
        projects['Garden']!.id,
      );
      expect(tasks.keys, isNot(contains('Report')));
      expect(oldIds, isNot(contains(tasks['Build the shelf']!.id)));
      final comment = (await bob_.comments.all()).single;
      expect(comment.content!.taskId, tasks['Build the shelf']!.id);
      final attachment = (await bob_.attachments.all()).single;
      expect(attachment.content!.taskId, tasks['Build the shelf']!.id);
      expect(attachment.content!.commentId, comment.id);
    });

    test('keeps when each task was added, its reminders as they were, and '
        'adds no automatic reminder', () async {
      final alice_ = await personOf(alice);
      final seeded = await seed(alice_);
      final archive = await alice_.exporter.export(seeded.home);
      final bob_ = await personOf(bob, automaticReminder: 30);

      await bob_.importer.import(archive);

      final shelf = (await bob_.tasks.all()).firstWhere(
        (t) => t.content!.title == 'Build the shelf',
      );
      expect(shelf.content!.reminders, [15]);
      final roses = (await bob_.tasks.all()).firstWhere(
        (t) => t.content!.title == 'Water roses',
      );
      expect(roses.content!.reminders, isEmpty);
      expect(addedAt(shelf.id), addedAt(seeded.task));
    });

    test('gives tasks the labels of the same name the person has, and makes '
        'those they lack', () async {
      final alice_ = await personOf(alice);
      final archive = await alice_.exporter.export((await seed(alice_)).home);
      final bob_ = await personOf(bob);
      final errand = await bob_.labels.add(const LabelContent(name: 'errand'));

      await bob_.importer.import(archive);

      final shelf = (await bob_.tasks.all()).firstWhere(
        (t) => t.content!.title == 'Build the shelf',
      );
      expect(shelf.content!.labelIds, [errand]);
      expect((await bob_.labels.all()).map((l) => l.content!.name), [
        'errand',
      ]);

      final another = await personOf(alice);
      await another.importer.import(archive);
      expect(
        (await another.labels.all()).map((l) => l.content!.name),
        contains('Errand'),
      );
    });

    test('seals the files anew for the person, who opens them', () async {
      final alice_ = await personOf(alice);
      final archive = await alice_.exporter.export((await seed(alice_)).home);
      final bob_ = await personOf(bob);

      await bob_.importer.import(archive);

      final attachment = (await bob_.attachments.all()).single;
      expect(await bob_.attachments.fileOf(attachment), receipt.bytes);
      expect(
        attachment.content!.addedAt,
        archive.attachments.single.content.addedAt,
      );
    });

    test(
      'failing partway takes back everything it wrote, labels too',
      () async {
        final alice_ = await personOf(alice);
        final archive = await alice_.exporter.export((await seed(alice_)).home);
        final bob_ = await personOf(bob);
        bob_.commentRows.failWrites = Exception('disk full');

        await expectLater(bob_.importer.import(archive), throwsException);

        bob_.commentRows.failWrites = null;
        expect(await bob_.projects.all(), isEmpty);
        expect(await bob_.sections.all(), isEmpty);
        expect(await bob_.tasks.all(), isEmpty);
        expect(await bob_.labels.all(), isEmpty);
        expect(await bob_.attachments.all(), isEmpty);
      },
    );
  });

  group('everything at once (ADR 0055, D11)', () {
    test('takes every top-level project with what is in it, and the Inbox; '
        'one file holds them, and another account takes them back, the '
        "Inbox's tasks into its own Inbox", () async {
      final alice_ = await personOf(alice);
      await seed(alice_);
      final inbox = alice_.projects.inboxId;
      await alice_.tasks.add(TaskContent(title: 'Call mum', projectId: inbox));
      await alice_.sections.add(
        SectionContent(name: 'Someday', projectId: inbox),
      );

      final exported = await alice_.exporter.exportAll();
      expect(exported.leftOut, isEmpty);
      expect(
        [for (final archive in exported.projects) archive.top.name],
        unorderedEquals(['Home', 'Work']),
        reason: 'Garden goes inside Home',
      );
      final read = readProjectArchives(
        zipProjectArchives(exported.projects, inbox: exported.inbox),
      );
      expect(read.projects, exported.projects);
      expect(read.inbox, exported.inbox);
      expect(read.inbox!.tasks.single.content.title, 'Call mum');

      final bob_ = await personOf(bob);
      final bobsInbox = await bob_.projects.ensureInbox();
      await bob_.tasks.add(
        TaskContent(title: 'Already here', projectId: bobsInbox),
      );
      for (final archive in read.projects) {
        await bob_.importer.import(archive);
      }
      await bob_.importer.import(read.inbox!, intoInbox: true);

      final projects = await bob_.projects.all();
      expect(projects.where((p) => p.inbox), hasLength(1));
      expect(
        {
          for (final p in projects)
            if (!p.inbox) p.content!.name,
        },
        {'Home', 'Garden', 'Work'},
      );
      final inInbox = {
        for (final t in await bob_.tasks.all())
          if (t.content!.projectId == bobsInbox) t.content!.title,
      };
      expect(inInbox, {'Call mum', 'Already here'});
      final someday = (await bob_.sections.all()).firstWhere(
        (s) => s.content!.name == 'Someday',
      );
      expect(someday.content!.projectId, bobsInbox);
    });

    test("leaves out, by name, a project whose attachment's file can't be "
        'had now, and takes the rest', () async {
      final alice_ = await personOf(alice);
      await seed(alice_);
      // Another device of hers, which never had the file, offline.
      final laptop = await personOf(alice)
        ..shareRowsWith(alice_);
      laptop.server.failCalls = Exception('offline');

      final exported = await laptop.exporter.exportAll();

      expect(exported.leftOut, ['Home']);
      expect(
        [for (final archive in exported.projects) archive.top.name],
        ['Work'],
      );
    });

    test("a single project's file reads as that project alone", () async {
      final alice_ = await personOf(alice);
      final archive = await alice_.exporter.export((await seed(alice_)).home);

      final read = readProjectArchives(zipProjectArchive(archive));

      expect(read.projects, [archive]);
      expect(read.inbox, isNull);
    });

    test('a file of everything from a newer Myrmex is refused whole', () {
      final zip = Archive()
        ..add(
          ArchiveFile.bytes(
            'myrmex-all.json',
            utf8.encode(
              jsonEncode({
                'format': 'myrmex.all',
                'version': 2,
                'projects': <String>[],
              }),
            ),
          ),
        );
      expect(
        () => readProjectArchives(ZipEncoder().encodeBytes(zip)),
        throwsA(
          isA<ArchiveRefused>().having(
            (e) => e.reason,
            'reason',
            ArchiveRefusal.unreadable,
          ),
        ),
      );
    });
  });
}

/// A person's repositories on one device, in memory.
class _Person(
  final UnlockedAccountKeys _account, [
  final int? _automaticReminder,
]) {
  /// Each account's key rows, as its devices share them.
  static final _keyRows = Expando<MemoryContentKeyGateway>();

  late final MyrmexKeys keys = MyrmexKeys(
    _keyRows[_account] ??= MemoryContentKeyGateway(),
    SodiumContentCipher(),
    () async => _account,
  );
  MemorySealedRowGateway projectRows = MemorySealedRowGateway();
  MemorySealedRowGateway sectionRows = MemorySealedRowGateway();
  MemorySealedRowGateway taskRows = MemorySealedRowGateway();
  MemorySealedRowGateway commentRows = MemorySealedRowGateway();
  MemorySealedRowGateway labelRows = MemorySealedRowGateway();
  MemoryAttachmentGateway attachmentRows = MemoryAttachmentGateway();
  final server = FakeFileServerGateway();
  late ProjectRepository projects = ProjectRepository.sealed(projectRows, keys);
  late SectionRepository sections = SectionRepository.sealed(sectionRows, keys);
  late TaskRepository tasks = TaskRepository.sealed(
    taskRows,
    keys,
    automaticReminder: () async => _automaticReminder,
  );
  late CommentRepository comments = CommentRepository.sealed(commentRows, keys);
  late LabelRepository labels = LabelRepository.sealed(labelRows, keys);
  late AttachmentRepository attachments = AttachmentRepository(
    attachmentRows,
    KeyedAttachmentSealing(keys),
    server,
    MemoryFileCache(),
  );

  late final exporter = ProjectExporter(
    projects: projects,
    sections: sections,
    tasks: tasks,
    comments: comments,
    attachments: attachments,
    labels: labels,
  );

  late final importer = ProjectImporter(
    projects: projects,
    sections: sections,
    tasks: tasks,
    comments: comments,
    attachments: attachments,
    labels: labels,
  );

  /// Reads [other]'s rows, as another device of the same account once a
  /// sync brought them, its files not here.
  void shareRowsWith(_Person other) {
    projectRows = other.projectRows;
    sectionRows = other.sectionRows;
    taskRows = other.taskRows;
    commentRows = other.commentRows;
    labelRows = other.labelRows;
    attachmentRows = other.attachmentRows;
    projects = ProjectRepository.sealed(projectRows, keys);
    sections = SectionRepository.sealed(sectionRows, keys);
    tasks = TaskRepository.sealed(taskRows, keys);
    comments = CommentRepository.sealed(commentRows, keys);
    labels = LabelRepository.sealed(labelRows, keys);
    attachments = AttachmentRepository(
      attachmentRows,
      KeyedAttachmentSealing(keys),
      server,
      MemoryFileCache(),
    );
  }

  Future<void> dispose() async {
    await attachments.dispose();
    keys.dispose();
  }
}

Matcher _refused(ArchiveRefusal reason) => throwsA(
  isA<ArchiveRefused>().having((e) => e.reason, 'reason', reason),
);

/// [files] as a `.zip`.
Uint8List _zip(Map<String, List<int>> files) {
  final zip = Archive();
  for (final MapEntry(:key, :value) in files.entries) {
    zip.add(ArchiveFile.bytes(key, value));
  }
  return ZipEncoder().encodeBytes(zip);
}

/// An archive's index of [version], holding [projects].
List<int> _index({
  int version = 1,
  List<Map<String, Object?>> projects = const [
    {
      'id': 'p',
      'payload': {'schemaVersion': 1, 'name': 'Home'},
    },
  ],
}) => utf8.encode(
  jsonEncode({
    'format': 'myrmex.project',
    'version': version,
    'top': 'p',
    'projects': projects,
  }),
);
