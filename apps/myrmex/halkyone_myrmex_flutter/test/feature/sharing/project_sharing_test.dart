import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/feature/archive/data/project_exporter.dart';
import 'package:halkyone_myrmex_flutter/src/feature/archive/data/project_importer.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_sealing.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/data/comment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/model/comment.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/data/label_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/model/label.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/data/own_setting_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/project_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/data/section_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/model/section.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/data/project_sharing.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_ui/halkyone_ui.dart' show PaletteColor;

import '../../support/fake_space_setup.dart';
import '../../support/memory_attachment_gateway.dart';
import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_row_spaces.dart';
import '../../support/memory_sealed_row_gateway.dart';

/// Sharing a project (ADR 0052, D3, D4, D17): a space made with the person
/// its Owner, the project with its sub-projects, sections, tasks, comments
/// and files exported and imported into it under new IDs, sealed with its
/// key, and the old tree deleted; a member who joins opens it. Refused
/// before anything is made where it can't be; the space deleted, the
/// project as it was, where it fails before the copy is whole.
void main() {
  final crypto = SodiumAccountCrypto();
  late UnlockedAccountKeys aliceAccount;
  late UnlockedAccountKeys bobAccount;
  late FakeSharedKeysServer keyServer;
  late FakeSharedSpaceServer spaceServer;

  // The rows as the engine holds them, shared by every device here.
  late MemorySealedRowGateway projectRows;
  late MemorySealedRowGateway sectionRows;
  late MemorySealedRowGateway taskRows;
  late MemorySealedRowGateway commentRows;
  late MemorySealedRowGateway ownRows;
  late MemorySealedRowGateway labelRows;
  late MemoryAttachmentGateway attachmentRows;
  late MemoryRowSpaces spaces;
  late FakeFileServerGateway files;
  // Each person's synced content keys, which all their devices open.
  late Map<String, MemoryContentKeyGateway> contentKeys;

  final opened = <_Device>[];

  PublicKeys keysOf(UnlockedAccountKeys account) => (
    encryption: account.encryptionPublicKey,
    signing: account.signingPublicKey,
  );

  setUpAll(() async {
    aliceAccount = (await crypto.newAccount('alice password')).keys;
    bobAccount = (await crypto.newAccount('bob password')).keys;
  });

  setUp(() {
    keyServer = FakeSharedKeysServer();
    spaceServer = FakeSharedSpaceServer(keyServer)
      ..addPerson('alice', handle: 'alice', keys: keysOf(aliceAccount))
      ..addPerson('bob', handle: 'bob', keys: keysOf(bobAccount));
    projectRows = MemorySealedRowGateway();
    sectionRows = MemorySealedRowGateway();
    taskRows = MemorySealedRowGateway();
    commentRows = MemorySealedRowGateway();
    ownRows = MemorySealedRowGateway();
    labelRows = MemorySealedRowGateway();
    attachmentRows = MemoryAttachmentGateway();
    spaces = MemoryRowSpaces();
    files = FakeFileServerGateway();
    contentKeys = {};
  });

  tearDown(() async {
    for (final device in opened) {
      await device.dispose();
    }
    opened.clear();
  });

  /// [person]'s device, wired as the app wires it; the spaces it is a
  /// member of as its sync would bring them ([_Device.memberOf]).
  Future<_Device> deviceOf(
    String person,
    UnlockedAccountKeys account, {
    bool reaches = true,
    bool canSeal = true,
  }) async {
    final cipher = SodiumContentCipher();
    final memberOf = <String>{};
    final spaceKeys = SharedSpaceKeys(
      SharedKeys(
        keyServer.as(person),
        KeyPins(MemoryKeyPinStore()),
        cipher,
        me: person,
      ),
      cipher,
      () async => memberOf,
    );
    final keys = MyrmexKeys(
      contentKeys[person] ??= MemoryContentKeyGateway(),
      cipher,
      () async => account,
      spaces: spaceKeys,
    );
    await keys.refresh();
    final own = OwnSettingRepository.sealed(ownRows, keys);
    final attachments = AttachmentRepository(
      attachmentRows,
      KeyedAttachmentSealing(keys),
      files,
      MemoryFileCache(),
      spaces: spaces,
    );
    final comments = CommentRepository.sealed(
      commentRows,
      keys,
      onDeleted: attachments.deleteOnComments,
      spaces: spaces,
    );
    final projects = ProjectRepository.sealed(
      projectRows,
      keys,
      own: own,
      spaces: spaces,
    );
    final sections = SectionRepository.sealed(
      sectionRows,
      keys,
      spaces: spaces,
    );
    final tasks = TaskRepository.sealed(
      taskRows,
      keys,
      onDeleted: (ids) async {
        await comments.deleteOn(ids);
        await attachments.deleteOnTasks(ids);
      },
      moveAlong: (taskIds) async {
        final commentIds = await comments.copyOnto(taskIds);
        await attachments.copyOnto(taskIds, commentIds);
      },
      own: own,
      spaces: spaces,
    );
    final labels = LabelRepository.sealed(labelRows, keys);
    final gateway = spaceServer.as(person);
    final device = _Device(
      keys: keys,
      spaceKeys: spaceKeys,
      memberOf: memberOf,
      gateway: gateway,
      projects: projects,
      sections: sections,
      tasks: tasks,
      comments: comments,
      attachments: attachments,
      labels: labels,
      sharing: ProjectSharing(
        gateway,
        FakeSpaceSetup(memberOf, spaceKeys)
          ..reaches = reaches
          ..canSeal = canSeal,
        ProjectExporter(
          projects: projects,
          sections: sections,
          tasks: tasks,
          comments: comments,
          attachments: attachments,
          labels: labels,
        ),
        ProjectImporter(
          projects: projects,
          sections: sections,
          tasks: tasks,
          comments: comments,
          attachments: attachments,
          labels: labels,
        ),
        // As `MyrmexPerson.deleteProject`.
        (id) async {
          final all = await projects.all();
          final ids = [
            id,
            for (final project in all)
              if (project.content?.parentId == id) project.id,
          ];
          for (final project in ids) {
            await projects.delete(project);
            await tasks.deleteIn(project);
          }
          await sections.delete([
            for (final section in await sections.all())
              if (ids.contains(section.content?.projectId)) section.id,
          ]);
        },
      ),
    );
    opened.add(device);
    return device;
  }

  /// Alice's project Home with Garden inside it, a section, a task with a
  /// sub-task and her label, a comment and a file on the task.
  Future<({_Device alice, String home, String task})> withHome() async {
    final alice = await deviceOf('alice', aliceAccount);
    final home = await alice.projects.save(
      const ProjectContent(name: 'Home', color: PaletteColor.cobalt),
    );
    await alice.projects.save(ProjectContent(name: 'Garden', parentId: home));
    final shelves = await alice.sections.add(
      SectionContent(name: 'Shelves', projectId: home),
    );
    final errand = await alice.labels.add(const LabelContent(name: 'errand'));
    final task = await alice.tasks.add(
      TaskContent(
        title: 'Build the shelf',
        projectId: home,
        sectionId: shelves,
        labelIds: [errand],
      ),
    );
    await alice.tasks.add(
      TaskContent(title: 'Buy oak', projectId: home, parentId: task),
    );
    await alice.comments.add(
      CommentContent(
        taskId: task,
        text: noteOf('Oak, not pine'),
        writtenAt: DateTime.utc(2026, 11, 19),
      ),
    );
    await alice.attachments.add((
      name: 'plan.png',
      mimeType: 'image/png',
      bytes: Uint8List.fromList(utf8.encode('a plan, drawn')),
    ), taskId: task);
    return (alice: alice, home: home, task: task);
  }

  test('moves the project with all it holds into a new space, Alice its '
      'Owner, under new IDs sealed with its key, and the old tree '
      'goes', () async {
    final (:alice, :home, :task) = await withHome();

    final shared = await alice.sharing.share(home);

    final space = spaceServer.spaces.single;
    expect((await alice.gateway.mine()).single, (
      id: space,
      kind: ProjectSharing.spaceKind,
      role: SpaceRole.owner,
      isNew: false,
      sharedBy: null,
    ));
    expect(shared, isNot(home));
    final key = alice.spaceKeys.latestOf(space)!.value;

    final projects = await alice.projects.all();
    expect(projects.map((p) => p.id), isNot(contains(home)));
    final top = projects.singleWhere((p) => p.id == shared);
    expect(top.content!.name, 'Home');
    expect(top.content!.color, PaletteColor.cobalt);
    expect(top.content!.parentId, isNull);
    final garden = projects.singleWhere((p) => p.content?.name == 'Garden');
    expect(garden.content!.parentId, shared);

    final tasks = await alice.tasks.all();
    expect(tasks.map((t) => t.id), isNot(contains(task)));
    expect(tasks, hasLength(2));
    final moved = tasks.singleWhere((t) => t.content!.parentId == null);
    expect(moved.content!.projectId, shared);
    // Her label stays hers, on the task as she sees it.
    expect(
      moved.content!.labelIds,
      (await alice.labels.all()).map((l) => l.id).toList(),
    );
    expect((await alice.sections.all()).single.content!.projectId, shared);
    expect((await alice.comments.all()).single.content!.taskId, moved.id);
    expect((await alice.attachments.all()).single.content!.taskId, moved.id);

    // Every row of it in the space, under its key; nothing left in hers.
    for (final (rows, ids) in [
      (projectRows, [shared, garden.id]),
      (taskRows, tasks.map((t) => t.id)),
      (sectionRows, sectionRows.byId.keys),
      (commentRows, commentRows.byId.keys),
    ]) {
      expect(rows.byId.keys, unorderedEquals(ids));
      for (final id in ids) {
        expect(spaces.byId[id], space, reason: id);
        expect(rows.byId[id]!.keyId, key, reason: id);
      }
    }
    expect(attachmentRows.byId.values.single.envelope.keyId, key);
  });

  test('opens for Bob once he joined, his device holding the key', () async {
    final (:alice, :home, task: _) = await withHome();
    final shared = await alice.sharing.share(home);
    final space = spaceServer.spaces.single;
    await alice.gateway.invite(space, 'bob', SpaceRole.editor);
    final bob = await deviceOf('bob', bobAccount);
    await spaceServer.joinAll('bob');
    // A sync brings him the space, and Alice's device seals its key to him.
    bob.memberOf.add(space);
    await alice.spaceKeys.upkeep();
    await bob.spaceKeys.upkeep();

    final projects = await bob.projects.all();
    expect(
      projects.singleWhere((p) => p.id == shared).content!.name,
      'Home',
    );
    final task = (await bob.tasks.all()).singleWhere(
      (t) => t.content!.parentId == null,
    );
    expect(task.content!.title, 'Build the shelf');
    // Alice's label is hers alone.
    expect(task.content!.labelIds, isEmpty);
  });

  group('is refused, nothing made,', () {
    test('for the Inbox', () async {
      final alice = await deviceOf('alice', aliceAccount);
      final inbox = await alice.projects.ensureInbox();

      await expectLater(
        alice.sharing.share(inbox),
        throwsA(_refused(ProjectSharingRefusal.inbox)),
      );
      expect(spaceServer.spaces, isEmpty);
    });

    test("on a device that can't seal", () async {
      final alice = await deviceOf('alice', aliceAccount, canSeal: false);
      final work = await alice.projects.save(
        const ProjectContent(name: 'Work'),
      );

      await expectLater(
        alice.sharing.share(work),
        throwsA(_refused(ProjectSharingRefusal.keysMissing)),
      );
      expect(spaceServer.spaces, isEmpty);
    });

    test('while a file of it is neither here nor to be had', () async {
      final (:alice, :home, :task) = await withHome();
      // Her file on it, never uploaded, isn't on her laptop.
      final laptop = await deviceOf('alice', aliceAccount);
      final before = {...projectRows.byId};

      await expectLater(
        laptop.sharing.share(home),
        throwsA(_refused(ProjectSharingRefusal.fileMissing)),
      );
      expect(spaceServer.spaces, isEmpty);
      expect(projectRows.byId, before);
      expect((await alice.tasks.all()).map((t) => t.id), contains(task));
    });
  });

  test("is taken back, the space deleted, where the space doesn't reach "
      'the device', () async {
    final alice = await deviceOf('alice', aliceAccount, reaches: false);
    final work = await alice.projects.save(const ProjectContent(name: 'Work'));
    final before = {...projectRows.byId};

    await expectLater(
      alice.sharing.share(work),
      throwsA(_refused(ProjectSharingRefusal.notReached)),
    );
    expect(await alice.gateway.mine(), isEmpty);
    expect(projectRows.byId, before);
  });
}

Matcher _refused(ProjectSharingRefusal reason) => isA<ProjectSharingRefused>()
    .having((refused) => refused.reason, 'reason', reason);

/// One device's repositories over the rows every device here shares.
class const _Device({
  required final MyrmexKeys keys,
  required final SharedSpaceKeys spaceKeys,
  required final Set<String> memberOf,
  required final SharedSpaceGateway gateway,
  required final ProjectRepository projects,
  required final SectionRepository sections,
  required final TaskRepository tasks,
  required final CommentRepository comments,
  required final AttachmentRepository attachments,
  required final LabelRepository labels,
  required final ProjectSharing sharing,
}) {
  Future<void> dispose() async {
    await attachments.dispose();
    await spaceKeys.dispose();
    keys.dispose();
  }
}
