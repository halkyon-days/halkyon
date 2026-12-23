import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/row_spaces.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_sealing.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/data/comment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/model/comment.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/data/own_setting_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/project_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/data/section_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/model/section.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/repeat.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';

import '../../support/memory_attachment_gateway.dart';
import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_row_spaces.dart';
import '../../support/memory_sealed_row_gateway.dart';

/// Rows in a shared project's space (ADR 0052, D15, D16): each placed in
/// the space its project is in and sealed with the space's latest key,
/// which its members open and nobody else does; what is the person's own
/// stays in their own space under their own key.
void main() {
  const space = '01a1c000-0000-7000-8000-00000000000a';
  final crypto = SodiumAccountCrypto();
  late UnlockedAccountKeys aliceAccount;
  late UnlockedAccountKeys bobAccount;
  late UnlockedAccountKeys carolAccount;
  late FakeSharedKeysServer server;

  // The rows as the engine holds them, shared by every device here, and
  // which space each is in.
  late MemorySealedRowGateway projectRows;
  late MemorySealedRowGateway sectionRows;
  late MemorySealedRowGateway taskRows;
  late MemorySealedRowGateway commentRows;
  late MemorySealedRowGateway ownRows;
  late MemoryAttachmentGateway attachmentRows;
  late MemoryRowSpaces spaces;
  late FakeFileServerGateway files;

  final opened = <_Device>[];

  PublicKeys keysOf(UnlockedAccountKeys account) => (
    encryption: account.encryptionPublicKey,
    signing: account.signingPublicKey,
  );

  setUpAll(() async {
    aliceAccount = (await crypto.newAccount('alice password')).keys;
    bobAccount = (await crypto.newAccount('bob password')).keys;
    carolAccount = (await crypto.newAccount('carol password')).keys;
  });

  setUp(() {
    server = FakeSharedKeysServer()
      ..addMember(space, 'alice', keys: keysOf(aliceAccount))
      ..addMember(space, 'bob', keys: keysOf(bobAccount));
    projectRows = MemorySealedRowGateway();
    sectionRows = MemorySealedRowGateway();
    taskRows = MemorySealedRowGateway();
    commentRows = MemorySealedRowGateway();
    ownRows = MemorySealedRowGateway();
    attachmentRows = MemoryAttachmentGateway();
    spaces = MemoryRowSpaces();
    files = FakeFileServerGateway();
  });

  tearDown(() async {
    for (final device in opened) {
      await device.dispose();
    }
    opened.clear();
  });

  /// [person]'s device, a member of [memberOf], its keys kept up; their
  /// membership in each space as the device keeps it ([memberships]), and
  /// the spaces they only view there ([viewOnly], D12).
  Future<_Device> deviceOf(
    String person,
    UnlockedAccountKeys account, {
    Set<String> memberOf = const {space},
    Map<String, String> memberships = const {},
    Set<String> viewOnly = const {},

    /// The minutes before a task's time the person's automatic reminder
    /// rings; none: they have none.
    int? automatic,
  }) async {
    final viewing = _Viewing(spaces, viewOnly);
    final cipher = SodiumContentCipher();
    final pins = KeyPins(MemoryKeyPinStore());
    final spaceKeys = SharedSpaceKeys(
      SharedKeys(
        server.as(person),
        pins,
        cipher,
        me: person,
      ),
      cipher,
      () async => memberOf,
    );
    final keys = MyrmexKeys(
      MemoryContentKeyGateway(),
      cipher,
      () async => account,
      spaces: spaceKeys,
    );
    await keys.refresh();
    // Wired as the app wires them: what goes with a task, deleted or moved.
    final attachments = AttachmentRepository(
      attachmentRows,
      KeyedAttachmentSealing(keys),
      files,
      MemoryFileCache(),
      spaces: viewing,
    );
    final comments = CommentRepository.sealed(
      commentRows,
      keys,
      onDeleted: attachments.deleteOnComments,
      spaces: viewing,
      signatures: SpaceSignatures(cipher, pins, me: person),
    );
    final device = _Device(
      keys: keys,
      spaceKeys: spaceKeys,
      projects: ProjectRepository.sealed(
        projectRows,
        keys,
        own: OwnSettingRepository.sealed(ownRows, keys),
        spaces: viewing,
      ),
      sections: SectionRepository.sealed(sectionRows, keys, spaces: viewing),
      tasks: TaskRepository.sealed(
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
        own: OwnSettingRepository.sealed(ownRows, keys),
        spaces: viewing,
        memberIn: (space) => memberships[space],
        automaticReminder: automatic == null ? null : () async => automatic,
      ),
      comments: comments,
      attachments: attachments,
    );
    opened.add(device);
    return device;
  }

  /// Alice's project Home, shared in [space] with its first key, and Bob's
  /// device holding that key.
  Future<({_Device alice, _Device bob, String home})> shared() async {
    final alice = await deviceOf('alice', aliceAccount);
    await alice.spaceKeys.newKey(space);
    final home = await alice.projects.save(
      const ProjectContent(name: 'Home'),
      space: space,
    );
    final bob = await deviceOf('bob', bobAccount);
    await bob.spaceKeys.upkeep();
    return (alice: alice, bob: bob, home: home);
  }

  group('a shared project', () {
    test('is placed in its space and sealed with its key, which a member '
        'opens', () async {
      final (:alice, :bob, :home) = await shared();

      expect(spaces.byId[home], space);
      expect(
        projectRows.byId[home]!.keyId,
        alice.spaceKeys.latestOf(space)!.value,
      );
      expect(
        (await bob.projects.all())
            .singleWhere((p) => p.id == home)
            .content!
            .name,
        'Home',
      );
    });

    test('names its space as it is read, a sub-project too; her own project '
        'none', () async {
      final (:alice, :bob, :home) = await shared();
      final garden = await bob.projects.save(
        ProjectContent(name: 'Garden', parentId: home),
      );
      final work = await alice.projects.save(
        const ProjectContent(name: 'Work'),
      );

      final spaceOf = {
        for (final project in await alice.projects.all())
          project.id: project.sharedIn,
      };
      expect(spaceOf, {home: space, garden: space, work: null});
    });

    test('opens for nobody outside it', () async {
      final (:alice, bob: _, :home) = await shared();
      final carol = await deviceOf('carol', carolAccount, memberOf: const {});
      await carol.spaceKeys.upkeep();

      expect(
        (await carol.projects.all()).singleWhere((p) => p.id == home).content,
        isNull,
      );
      // Her own rows don't open for Alice either way round.
      final mine = await carol.projects.save(
        const ProjectContent(name: 'Mine'),
      );
      expect(
        (await alice.projects.all()).singleWhere((p) => p.id == mine).content,
        isNull,
      );
    });

    test('takes a sub-project made under it into its space', () async {
      final (:alice, :bob, :home) = await shared();

      final garden = await bob.projects.save(
        ProjectContent(name: 'Garden', parentId: home),
      );

      expect(spaces.byId[garden], space);
      expect(
        (await alice.projects.all())
            .singleWhere((p) => p.id == garden)
            .content!
            .name,
        'Garden',
      );
    });

    test('takes its sections, tasks, comments and files into its space, '
        'each sealed with its key and opened by every member', () async {
      final (:alice, :bob, :home) = await shared();
      final key = alice.spaceKeys.latestOf(space)!.value;

      final shelves = await alice.sections.add(
        SectionContent(name: 'Shelves', projectId: home),
      );
      final task = await alice.tasks.add(
        TaskContent(title: 'Build the shelf', projectId: home),
      );
      final comment = await bob.comments.add(
        CommentContent(
          taskId: task,
          text: noteOf('Oak, not pine'),
          writtenAt: DateTime.utc(2026, 11, 19),
        ),
      );
      final receipt = Uint8List.fromList(utf8.encode('a receipt, drawn'));
      final attachment = await bob.attachments.add((
        name: 'receipt.png',
        mimeType: 'image/png',
        bytes: receipt,
      ), taskId: task);

      for (final id in [shelves, task, comment, attachment]) {
        expect(spaces.byId[id], space, reason: id);
      }
      expect(sectionRows.byId[shelves]!.keyId, key);
      expect(taskRows.byId[task]!.keyId, key);
      expect(commentRows.byId[comment]!.keyId, key);
      expect(attachmentRows.byId[attachment]!.envelope.keyId, key);

      expect((await bob.tasks.all()).single.content!.title, 'Build the shelf');
      expect((await alice.comments.all()).single.content!.taskId, task);
      // Alice's device opens Bob's file once uploaded, sealed with the
      // space's key too (D13).
      await bob.attachments.uploadPending();
      for (final row in attachmentRows.byId.values) {
        files.rows[row.id] = row.sha256;
      }
      final stored = (await alice.attachments.all()).single;
      expect(await alice.attachments.fileOf(stored, asked: true), receipt);
    });

    test("keeps each member's own settings in their own space, under their "
        'own key', () async {
      final (:alice, bob: _, :home) = await shared();

      await alice.tasks.add(
        TaskContent(
          title: 'Build the shelf',
          projectId: home,
          labelIds: const ['errand'],
        ),
      );

      // The project's own row and the task's.
      expect(ownRows.byId, hasLength(2));
      for (final MapEntry(:key, :value) in ownRows.byId.entries) {
        expect(spaces.byId[key], isNull);
        expect(value.keyId, startsWith('todo1.'));
      }
      expect(
        (await alice.tasks.all()).single.content!.labelIds,
        ['errand'],
      );
    });

    test(
      'changed, is sealed anew with the latest key once it rolled',
      () async {
        final (:alice, :bob, :home) = await shared();
        final task = await alice.tasks.add(
          TaskContent(title: 'Build the shelf', projectId: home),
        );

        final rolled = await bob.spaceKeys.newKey(space);
        await alice.spaceKeys.upkeep();
        await alice.tasks.update(
          task,
          TaskContent(title: 'Build two shelves', projectId: home),
        );

        expect(taskRows.byId[task]!.keyId, rolled.value);
        expect(
          (await bob.tasks.all()).single.content!.title,
          'Build two shelves',
        );
      },
    );

    test("is written by no device that doesn't hold its key yet, nothing "
        'written', () async {
      final (alice: _, bob: _, :home) = await shared();
      // A device of Bob's that hasn't opened the space's keys yet.
      final laptop = await deviceOf('bob', bobAccount);

      await expectLater(
        laptop.tasks.add(TaskContent(title: 'Too early', projectId: home)),
        throwsA(isA<SpaceKeyMissing>()),
      );
      expect(taskRows.byId, isEmpty);
    });
  });

  group('a task moved across spaces (D18)', () {
    /// Alice's own project Work holding a task with a sub-task, a comment
    /// and a file attached to each of the task and the comment, the files
    /// on her device.
    Future<
      ({
        _Device alice,
        _Device bob,
        String home,
        String work,
        String task,
        String sub,
        String comment,
      })
    >
    withTree() async {
      final (:alice, :bob, :home) = await shared();
      final work = await alice.projects.save(
        const ProjectContent(name: 'Work'),
      );
      final task = await alice.tasks.add(
        TaskContent(
          title: 'Build the shelf',
          projectId: work,
          labelIds: const ['errand'],
        ),
      );
      final sub = await alice.tasks.add(
        TaskContent(title: 'Buy oak', projectId: work, parentId: task),
      );
      final comment = await alice.comments.add(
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
      await alice.attachments.add(
        (
          name: 'oak.png',
          mimeType: 'image/png',
          bytes: Uint8List.fromList(utf8.encode('oak, photographed')),
        ),
        taskId: task,
        commentId: comment,
      );
      return (
        alice: alice,
        bob: bob,
        home: home,
        work: work,
        task: task,
        sub: sub,
        comment: comment,
      );
    }

    test('into a shared project, goes with its sub-tasks, comments and '
        'files under new IDs in its space, sealed with its key, and the '
        'old rows go', () async {
      final (:alice, :bob, :home, work: _, :task, :sub, :comment) =
          await withTree();
      final key = alice.spaceKeys.latestOf(space)!.value;

      await alice.tasks.move([task], home);

      final tasks = await bob.tasks.all();
      expect(tasks, hasLength(2));
      final moved = tasks.singleWhere((t) => t.content!.parentId == null);
      final movedSub = tasks.singleWhere((t) => t.content!.parentId != null);
      expect(moved.id, isNot(task));
      expect(movedSub.id, isNot(sub));
      expect(moved.content!.title, 'Build the shelf');
      expect(moved.content!.projectId, home);
      expect(movedSub.content!.parentId, moved.id);
      expect(movedSub.content!.projectId, home);
      // Added when it was: the new IDs keep the old ones' times.
      expect(addedAt(moved.id), addedAt(task));
      for (final id in [moved.id, movedSub.id]) {
        expect(spaces.byId[id], space);
        expect(taskRows.byId[id]!.keyId, key);
      }
      expect(taskRows.byId.keys, unorderedEquals([moved.id, movedSub.id]));

      final comments = await bob.comments.all();
      expect(comments.single.id, isNot(comment));
      expect(comments.single.content!.taskId, moved.id);
      expect(spaces.byId[comments.single.id], space);
      expect(commentRows.byId[comments.single.id]!.keyId, key);

      // The files re-sealed with the space's key, which Bob opens.
      final attachments = await bob.attachments.all();
      expect(attachments, hasLength(2));
      expect(attachmentRows.byId, hasLength(2));
      await alice.attachments.uploadPending();
      for (final row in attachmentRows.byId.values) {
        files.rows[row.id] = row.sha256;
      }
      for (final attachment in attachments) {
        expect(spaces.byId[attachment.id], space);
        expect(attachmentRows.byId[attachment.id]!.envelope.keyId, key);
        expect(attachment.content!.taskId, moved.id);
        expect(
          await bob.attachments.fileOf(attachment, asked: true),
          isNotNull,
        );
      }
      expect(
        attachments
            .singleWhere((a) => a.content!.name == 'oak.png')
            .content!
            .commentId,
        comments.single.id,
      );
      // Alice keeps her labels on it, in her own row.
      expect(
        (await alice.tasks.all())
            .singleWhere((t) => t.id == moved.id)
            .content!
            .labelIds,
        ['errand'],
      );
    });

    test('out of a shared project, comes back into the own space under the '
        "person's own key", () async {
      final (:alice, bob: _, :home) = await shared();
      final work = await alice.projects.save(
        const ProjectContent(name: 'Work'),
      );
      final task = await alice.tasks.add(
        TaskContent(
          title: 'Build the shelf',
          projectId: home,
          labelIds: const ['errand'],
        ),
      );

      await alice.tasks.move([task], work);

      final moved = (await alice.tasks.all()).single;
      expect(moved.id, isNot(task));
      expect(spaces.byId[moved.id], isNull);
      expect(taskRows.byId[moved.id]!.keyId, startsWith('todo1.'));
      expect(moved.content!.projectId, work);
      expect(moved.content!.labelIds, ['errand']);
      expect(taskRows.byId.keys, [moved.id]);
    });

    test('taken back, moves back again, and a write to its old ID reaches '
        'it', () async {
      final (:alice, bob: _, :home, :work, :task, sub: _, comment: _) =
          await withTree();
      final before = await alice.tasks.all();

      await alice.tasks.move([task], home);
      await alice.tasks.restore(before);

      final tasks = await alice.tasks.all();
      expect(tasks, hasLength(2));
      for (final moved in tasks) {
        expect(moved.content!.projectId, work);
        expect(spaces.byId[moved.id], isNull);
      }
      expect(await alice.comments.all(), hasLength(1));
      expect(await alice.attachments.all(), hasLength(2));

      final top = tasks.singleWhere((t) => t.content!.parentId == null);
      await alice.tasks.update(
        task,
        top.content!.copyWith(title: 'Build two shelves'),
      );
      expect(
        (await alice.tasks.all())
            .singleWhere((t) => t.id == top.id)
            .content!
            .title,
        'Build two shelves',
      );
    });

    test('is refused, nothing changed, while a file of it is neither here '
        'nor to be had', () async {
      final (:alice, :bob, :home) = await shared();
      final task = await bob.tasks.add(
        TaskContent(title: 'Build the shelf', projectId: home),
      );
      await bob.attachments.add((
        name: 'plan.png',
        mimeType: 'image/png',
        bytes: Uint8List.fromList(utf8.encode('a plan, drawn')),
      ), taskId: task);
      final work = await alice.projects.save(
        const ProjectContent(name: 'Work'),
      );
      final rowsBefore = {...taskRows.byId};
      final attachmentsBefore = {...attachmentRows.byId};

      // Never uploaded: Alice's device can't have Bob's file.
      await expectLater(
        alice.tasks.move([task], work),
        throwsA(isA<AttachmentFileMissing>()),
      );

      expect(taskRows.byId, rowsBefore);
      expect(attachmentRows.byId, attachmentsBefore);
      expect((await alice.tasks.all()).single.content!.projectId, home);
    });

    test('within its space, keeps its ID', () async {
      final (:alice, bob: _, :home) = await shared();
      final garden = await alice.projects.save(
        ProjectContent(name: 'Garden', parentId: home),
      );
      final work = await alice.projects.save(
        const ProjectContent(name: 'Work'),
      );
      final inShared = await alice.tasks.add(
        TaskContent(title: 'Water', projectId: home),
      );
      final inOwn = await alice.tasks.add(
        TaskContent(title: 'Report', projectId: work),
      );
      final later = await alice.projects.save(
        const ProjectContent(name: 'Later'),
      );

      await alice.tasks.move([inShared], garden);
      await alice.tasks.move([inOwn], later);

      expect(
        {for (final t in await alice.tasks.all()) t.id: t.content!.projectId},
        {inShared: garden, inOwn: later},
      );
    });
  });

  group('a project moved across spaces (D18)', () {
    test('under a shared one, is refused, nothing written', () async {
      final (:alice, bob: _, :home) = await shared();
      final work = await alice.projects.save(
        const ProjectContent(name: 'Work'),
      );
      final before = {...projectRows.byId};

      await expectLater(
        alice.projects.update(
          work,
          ProjectContent(name: 'Work', parentId: home),
        ),
        throwsA(
          isA<ProjectMoveRefused>().having(
            (e) => e.reason,
            'reason',
            ProjectMoveRefusal.intoShared,
          ),
        ),
      );
      expect(projectRows.byId, before);
    });

    test('out of a shared one, under another or to the top, is refused, '
        'nothing written', () async {
      final (:alice, bob: _, :home) = await shared();
      final garden = await alice.projects.save(
        ProjectContent(name: 'Garden', parentId: home),
      );
      final work = await alice.projects.save(
        const ProjectContent(name: 'Work'),
      );
      final before = {...projectRows.byId};

      for (final parent in [work, null]) {
        await expectLater(
          alice.projects.update(
            garden,
            ProjectContent(name: 'Garden', parentId: parent),
          ),
          throwsA(
            isA<ProjectMoveRefused>().having(
              (e) => e.reason,
              'reason',
              ProjectMoveRefusal.outOfShared,
            ),
          ),
          reason: '$parent',
        );
      }
      await expectLater(
        alice.projects.update(
          home,
          ProjectContent(name: 'Home', parentId: work),
        ),
        throwsA(isA<ProjectMoveRefused>()),
      );
      expect(projectRows.byId, before);
    });

    test('within its space, moves', () async {
      final (:alice, bob: _, :home) = await shared();
      final garden = await alice.projects.save(
        ProjectContent(name: 'Garden', parentId: home),
      );
      final shed = await alice.projects.save(
        ProjectContent(name: 'Shed', parentId: home),
      );
      final work = await alice.projects.save(
        const ProjectContent(name: 'Work'),
      );
      final later = await alice.projects.save(
        const ProjectContent(name: 'Later'),
      );

      await alice.projects.update(
        shed,
        ProjectContent(name: 'Shed', parentId: garden),
      );
      await alice.projects.update(
        later,
        ProjectContent(name: 'Later', parentId: work),
      );
      // The shared project itself may stand anywhere among her own.
      await alice.projects.update(
        home,
        const ProjectContent(name: 'Home', position: 5),
      );

      final parents = {
        for (final p in await alice.projects.all()) p.id: p.content?.parentId,
      };
      expect(parents[shed], garden);
      expect(parents[later], work);
    });
  });

  group('who does what (D7, D8, D12)', () {
    test('a task done in a shared project names who did it by their '
        'membership, nobody once undone; one done in their own names '
        'nobody', () async {
      final (alice: _, bob: _, :home) = await shared();
      final bob = await deviceOf(
        'bob',
        bobAccount,
        memberships: {space: 'm-bob'},
      );
      await bob.spaceKeys.upkeep();
      final task = await bob.tasks.add(
        TaskContent(title: 'Build the shelf', projectId: home),
      );

      await bob.tasks.complete(StoredTask(task, await bob.content(task)));
      expect((await bob.content(task)).completedBy, 'm-bob');
      await bob.tasks.complete(
        StoredTask(task, await bob.content(task)),
        done: false,
      );
      expect((await bob.content(task)).completedBy, isNull);

      final mine = await bob.projects.save(const ProjectContent(name: 'Mine'));
      final own = await bob.tasks.add(
        TaskContent(title: 'Water roses', projectId: mine),
      );
      await bob.tasks.complete(StoredTask(own, await bob.content(own)));
      expect((await bob.content(own)).completedBy, isNull);
    });

    test('a recurring task done names who did it each time, by when', () async {
      final (:alice, bob: _, :home) = await shared();
      final bob = await deviceOf(
        'bob',
        bobAccount,
        memberships: {space: 'm-bob'},
      );
      await bob.spaceKeys.upkeep();
      final task = await alice.tasks.add(
        TaskContent(
          title: 'Water the plants',
          projectId: home,
          date: TaskDate(
            Day.of(DateTime.now()),
            repeat: const Repeat(RepeatUnit.day),
          ),
        ),
      );

      await bob.tasks.complete(StoredTask(task, await bob.content(task)));

      final content = await bob.content(task);
      expect(content.completed, isFalse);
      expect(content.completers, {content.completions.single: 'm-bob'});
    });

    test('assigning names the assignee and who assigned it; unassigning '
        'names nobody', () async {
      final (:alice, bob: _, :home) = await shared();
      // Her laptop, which keeps her membership.
      final laptop = await deviceOf(
        'alice',
        aliceAccount,
        memberships: {space: 'm-alice'},
      );
      await laptop.spaceKeys.upkeep();
      final task = await alice.tasks.add(
        TaskContent(title: 'Build the shelf', projectId: home),
      );

      await laptop.tasks.assign([task], 'm-bob');
      expect((await laptop.content(task)).assigneeId, 'm-bob');
      expect((await laptop.content(task)).assignedBy, 'm-alice');

      await laptop.tasks.assign([task], null);
      expect((await laptop.content(task)).assigneeId, isNull);
      expect((await laptop.content(task)).assignedBy, isNull);
    });

    test("a Viewer's projects say they view them alone; an Editor's "
        "don't", () async {
      final (:alice, :bob, :home) = await shared();
      final viewer = await deviceOf('bob', bobAccount, viewOnly: {space});
      await viewer.spaceKeys.upkeep();

      expect(
        (await viewer.projects.all()).singleWhere((p) => p.id == home).viewOnly,
        isTrue,
      );
      expect(
        (await bob.projects.all()).singleWhere((p) => p.id == home).viewOnly,
        isFalse,
      );
      expect(
        (await alice.projects.all()).singleWhere((p) => p.id == home).viewOnly,
        isFalse,
      );
    });

    test("a Viewer's device writes nothing into the space: adding, "
        'changing, completing, deleting a task, a section or a comment is '
        'refused, nothing written', () async {
      final (:alice, bob: _, :home) = await shared();
      final task = await alice.tasks.add(
        TaskContent(title: 'Build the shelf', projectId: home),
      );
      final viewer = await deviceOf('bob', bobAccount, viewOnly: {space});
      await viewer.spaceKeys.upkeep();
      final rowsBefore = {...taskRows.byId};

      await expectLater(
        viewer.tasks.add(TaskContent(title: 'Mine', projectId: home)),
        throwsA(isA<ViewOnly>()),
      );
      await expectLater(
        viewer.tasks.update(
          task,
          TaskContent(title: 'Build two', projectId: home),
        ),
        throwsA(isA<ViewOnly>()),
      );
      await expectLater(
        viewer.tasks.complete(StoredTask(task, await viewer.content(task))),
        throwsA(isA<ViewOnly>()),
      );
      await expectLater(
        viewer.tasks.delete(task),
        throwsA(isA<ViewOnly>()),
      );
      await expectLater(
        viewer.sections.add(SectionContent(name: 'Later', projectId: home)),
        throwsA(isA<ViewOnly>()),
      );
      await expectLater(
        viewer.comments.add(
          CommentContent(
            taskId: task,
            text: noteOf('Nice'),
            writtenAt: DateTime.now(),
          ),
        ),
        throwsA(isA<ViewOnly>()),
      );
      expect(taskRows.byId, rowsBefore);
      expect(sectionRows.byId, isEmpty);
      expect(commentRows.byId, isEmpty);

      // Their own projects stay theirs to write.
      final mine = await viewer.projects.save(
        const ProjectContent(name: 'Mine'),
      );
      await viewer.tasks.add(TaskContent(title: 'Mine', projectId: mine));
    });

    test("a Viewer's own reminders and labels on a shared task are kept for "
        'them alone, the shared task untouched (D5, D10)', () async {
      final (:alice, bob: _, :home) = await shared();
      final task = await alice.tasks.add(
        TaskContent(title: 'Build the shelf', projectId: home),
      );
      final viewer = await deviceOf('bob', bobAccount, viewOnly: {space});
      await viewer.spaceKeys.upkeep();
      final rowsBefore = {...taskRows.byId};

      final content = await viewer.content(task);
      await viewer.tasks.update(
        task,
        content.copyWith(
          reminderTimes: [
            const ReminderTime(Day(2026, 11, 20), 8 * 60),
          ],
          labelIds: ['bobs-label'],
        ),
      );

      expect(taskRows.byId, rowsBefore);
      final seen = await viewer.content(task);
      expect(seen.reminderTimes, [
        const ReminderTime(Day(2026, 11, 20), 8 * 60),
      ]);
      expect(seen.labelIds, ['bobs-label']);
      expect((await alice.content(task)).reminderTimes, isEmpty);
      // But the task itself stays theirs to view.
      await expectLater(
        viewer.tasks.update(task, seen.copyWith(title: 'Build two')),
        throwsA(isA<ViewOnly>()),
      );
    });
  });

  group("the assignee's automatic reminder (D10)", () {
    const at = TaskDate(Day(2026, 11, 20), time: 9 * 60);

    /// Home shared by Alice with Bob, each with an automatic reminder of
    /// their own (Alice 10 minutes, Bob 30) and their membership known.
    Future<({_Device alice, _Device bob, String home})> reminding() async {
      final (alice: _, bob: _, :home) = await shared();
      final alice = await deviceOf(
        'alice',
        aliceAccount,
        memberships: {space: 'm-alice'},
        automatic: 10,
      );
      final bob = await deviceOf(
        'bob',
        bobAccount,
        memberships: {space: 'm-bob'},
        automatic: 30,
      );
      await alice.spaceKeys.upkeep();
      await bob.spaceKeys.upkeep();
      return (alice: alice, bob: bob, home: home);
    }

    test('a time set on a task assigned to someone else gives the setter '
        "no reminder; the assignee's device gives them theirs, once, in "
        'their own row alone', () async {
      final (:alice, :bob, :home) = await reminding();
      final task = await alice.tasks.add(
        TaskContent(title: 'Build the shelf', projectId: home),
      );
      await alice.tasks.assign([task], 'm-bob');
      await alice.tasks.update(
        task,
        (await alice.content(task)).copyWith(date: () => at),
      );
      expect((await alice.content(task)).reminders, isEmpty);
      final shared = {...taskRows.byId};

      await bob.tasks.remindAssigned();

      final bobs = await bob.content(task);
      expect(bobs.reminders, [30]);
      expect(bobs.automaticGiven, isTrue);
      expect((await alice.content(task)).reminders, isEmpty);
      expect(taskRows.byId, shared, reason: 'the shared task untouched');

      // Taken off, it stays off.
      await bob.tasks.update(task, bobs.copyWith(reminders: const []));
      await bob.tasks.remindAssigned();
      expect((await bob.content(task)).reminders, isEmpty);
    });

    test('a time set on a task assigned to the setter, or to nobody, gives '
        'them theirs at once', () async {
      final (:alice, bob: _, :home) = await reminding();
      final mine = await alice.tasks.add(
        TaskContent(title: 'Mine', projectId: home),
      );
      await alice.tasks.assign([mine], 'm-alice');
      await alice.tasks.update(
        mine,
        (await alice.content(mine)).copyWith(date: () => at),
      );
      final nobodys = await alice.tasks.add(
        TaskContent(title: 'Nobody', projectId: home, date: at),
      );

      expect((await alice.content(mine)).reminders, [10]);
      expect((await alice.content(mine)).automaticGiven, isTrue);
      expect((await alice.content(nobodys)).reminders, [10]);
    });

    test('a task assigned to the person with a time already gets theirs; '
        'assigned away and back, again; nothing where it has no time, is '
        'done, or they set their own', () async {
      final (:alice, :bob, :home) = await reminding();
      final timed = await alice.tasks.add(
        TaskContent(title: 'Timed', projectId: home, date: at),
      );
      final untimed = await alice.tasks.add(
        TaskContent(
          title: 'Untimed',
          projectId: home,
          date: const TaskDate(Day(2026, 11, 20)),
        ),
      );
      final done = await alice.tasks.add(
        TaskContent(title: 'Done', projectId: home, date: at),
      );
      await alice.tasks.complete(StoredTask(done, await alice.content(done)));
      await alice.tasks.assign([timed, untimed, done], 'm-bob');
      await bob.tasks.remindAssigned();
      expect((await bob.content(timed)).reminders, [30]);
      expect((await bob.content(untimed)).reminders, isEmpty);
      expect((await bob.content(done)).reminders, isEmpty);

      await bob.tasks.update(
        timed,
        (await bob.content(timed)).copyWith(reminders: const []),
      );
      await alice.tasks.assign([timed], 'm-alice');
      await bob.tasks.remindAssigned();
      expect((await bob.content(timed)).automaticGiven, isFalse);
      await alice.tasks.assign([timed], 'm-bob');
      await bob.tasks.remindAssigned();
      expect((await bob.content(timed)).reminders, [30]);

      // One of their own stays as they set it.
      final own = await alice.tasks.add(
        TaskContent(title: 'Own', projectId: home, date: at),
      );
      await bob.tasks.update(
        own,
        (await bob.content(own)).copyWith(reminders: const [5]),
      );
      await alice.tasks.assign([own], 'm-bob');
      await bob.tasks.remindAssigned();
      expect((await bob.content(own)).reminders, [5]);
    });
  });

  group("a comment's writer (D8)", () {
    CommentContent comment(String task, String text) => CommentContent(
      taskId: task,
      text: noteOf(text),
      writtenAt: DateTime.utc(2026, 11, 19, 9),
    );

    Future<String?> writerOf(_Device device, String id) async =>
        (await device.comments.all())
            .singleWhere((comment) => comment.id == id)
            .writtenBy;

    test('is named by their account and proven by their signature, read '
        "so on every member's device", () async {
      final (:alice, :bob, :home) = await shared();
      final task = await alice.tasks.add(
        TaskContent(title: 'Build the shelf', projectId: home),
      );

      final bobs = await bob.comments.add(comment(task, 'Oak, not pine'));
      final alices = await alice.comments.add(comment(task, 'Fine by me'));

      expect(await writerOf(alice, bobs), 'bob');
      expect(await writerOf(bob, bobs), 'bob');
      expect(await writerOf(alice, alices), 'alice');
      expect(await writerOf(bob, alices), 'alice');
    });

    test('stays theirs as others react to it, which rewrites its row; '
        'their own edit is signed anew', () async {
      final (:alice, :bob, :home) = await shared();
      final task = await alice.tasks.add(
        TaskContent(title: 'Build the shelf', projectId: home),
      );
      final bobs = await bob.comments.add(comment(task, 'Oak, not pine'));

      Future<CommentContent> contentOn(_Device device) async =>
          (await device.comments.all()).single.content!;
      await alice.comments.update(
        bobs,
        (await contentOn(alice)).reactedWith('👍'),
      );
      expect((await contentOn(bob)).reactions, ['👍']);
      expect(await writerOf(bob, bobs), 'bob');
      expect(await writerOf(alice, bobs), 'bob');

      await bob.comments.update(
        bobs,
        (await contentOn(bob)).edited(
          noteOf('Oak, or walnut'),
          DateTime.utc(2026, 11, 19, 10),
        ),
      );
      expect(await writerOf(alice, bobs), 'bob');
    });

    test('is nobody known once another changed its text, or named another '
        "as its writer: Alice can't put words in Bob's mouth", () async {
      final (:alice, :bob, :home) = await shared();
      final task = await alice.tasks.add(
        TaskContent(title: 'Build the shelf', projectId: home),
      );
      final bobs = await bob.comments.add(comment(task, 'Oak, not pine'));
      final content = (await alice.comments.all()).single.content!;

      await alice.comments.update(
        bobs,
        content.edited(noteOf('Pine, not oak'), DateTime.utc(2026, 11, 20)),
      );
      expect(await writerOf(bob, bobs), isNull);
      expect(await writerOf(alice, bobs), isNull);

      // Alice's own comment, renamed to Bob's.
      final alices = await alice.comments.add(comment(task, 'Pine it is'));
      final hers = (await alice.comments.all())
          .singleWhere((comment) => comment.id == alices)
          .content!;
      await alice.comments.update(
        alices,
        hers.writtenAs((person: 'bob', signature: hers.writer!.signature)),
      );
      expect(await writerOf(bob, alices), isNull);
    });

    test("in the person's own project, is them, signed or written before "
        'comments were', () async {
      final alice = await deviceOf('alice', aliceAccount);
      final work = await alice.projects.save(
        const ProjectContent(name: 'Work'),
      );
      final task = await alice.tasks.add(
        TaskContent(title: 'Report', projectId: work),
      );
      final signed = await alice.comments.add(comment(task, 'Draft sent'));
      expect(await writerOf(alice, signed), 'alice');

      final unsigned = await CommentRepository.sealed(
        commentRows,
        alice.keys,
      ).add(comment(task, 'Written before'));
      expect(await writerOf(alice, unsigned), 'alice');
    });

    test("moved into a shared project with its task, the mover's own is "
        'signed anew there', () async {
      final (:alice, :bob, :home) = await shared();
      final work = await alice.projects.save(
        const ProjectContent(name: 'Work'),
      );
      final task = await alice.tasks.add(
        TaskContent(title: 'Report', projectId: work),
      );
      await alice.comments.add(comment(task, 'Draft sent'));

      await alice.tasks.move([task], home);

      final moved = (await bob.comments.all()).single;
      expect(moved.content!.taskId, isNot(task));
      expect(moved.writtenBy, 'alice');
    });
  });

  group("the person's own project", () {
    test('stays in their own space, under their own key', () async {
      final alice = await deviceOf('alice', aliceAccount);

      final work = await alice.projects.save(
        const ProjectContent(name: 'Work'),
      );
      final task = await alice.tasks.add(
        TaskContent(title: 'Report', projectId: work),
      );

      expect(spaces.byId, isEmpty);
      expect(projectRows.byId[work]!.keyId, startsWith('todo1.'));
      expect(taskRows.byId[task]!.keyId, startsWith('todo1.'));
      expect(ownRows.byId, isEmpty);
    });
  });
}

/// One device's repositories over the rows every device here shares.
class const _Device({
  required final MyrmexKeys keys,
  required final SharedSpaceKeys spaceKeys,
  required final ProjectRepository projects,
  required final SectionRepository sections,
  required final TaskRepository tasks,
  required final CommentRepository comments,
  required final AttachmentRepository attachments,
}) {
  /// The task [id]'s content as this device reads it.
  Future<TaskContent> content(String id) async =>
      (await tasks.all()).singleWhere((task) => task.id == id).content!;

  Future<void> dispose() async {
    await attachments.dispose();
    await spaceKeys.dispose();
    keys.dispose();
  }
}

/// The rows' spaces as every device here shares them, with the spaces this
/// device's person only views (D12).
class _Viewing(final MemoryRowSpaces _spaces, final Set<String> _viewOnly)
    implements RowSpaces {
  @override
  Future<String?> of(String table, String id) => _spaces.of(table, id);

  @override
  void place(String id, String space) => _spaces.place(id, space);

  @override
  Future<Map<String, String>> sharedProjects() => _spaces.sharedProjects();

  @override
  Future<Set<String>> viewOnly() async => _viewOnly;
}
