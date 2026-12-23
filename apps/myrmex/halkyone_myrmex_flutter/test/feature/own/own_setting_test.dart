import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/data/own_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/data/own_setting_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/model/own_setting.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/project_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_view.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_row_spaces.dart';
import '../../support/memory_sealed_row_gateway.dart';

/// What a member keeps of a shared project or task for themselves (ADR
/// 0052, D5): in rows of their own, under IDs keyed by their account, laid
/// over what every member shares as it is read and split from it as it is
/// written; a project nobody shares keeps it all in its own row, as before.
void main() {
  final crypto = SodiumAccountCrypto();
  late UnlockedAccountKeys alice;
  late UnlockedAccountKeys bob;
  late MemoryContentKeyGateway keyRows;
  late MemorySealedRowGateway rows;
  late MemorySealedRowGateway ownRows;
  late FakeSharedKeysServer server;
  final opened = <MyrmexKeys>[];

  const shopping = 'shopping';
  const edeka = TaskLocation(
    name: 'EDEKA',
    lat: 52.52,
    lon: 13.405,
    trigger: LocationTrigger.arrive,
  );
  const milk = TaskContent(
    title: 'Buy milk',
    projectId: shopping,
    date: TaskDate(Day(2026, 11, 20), time: 9 * 60),
    labelIds: ['errand'],
    reminders: [30],
    reminderTimes: [ReminderTime(Day(2026, 11, 20), 8 * 60)],
    locations: [edeka],
    hideDoneSubTasks: true,
    automaticGiven: true,
  );
  const home = ProjectContent(
    name: 'Home',
    color: PaletteColor.fern,
    position: 3,
    parentId: 'family',
    favorite: true,
    view: ProjectView(layout: ProjectLayout.board),
    calendarUrl: 'https://example.org/feed.ics',
  );

  /// A device of [account]'s, holding the key of the space shared
  /// projects are in, made by the first device that asks.
  Future<MyrmexKeys> keysOf(UnlockedAccountKeys account) async {
    final person = identical(account, alice) ? 'alice' : 'bob';
    final cipher = SodiumContentCipher();
    final spaceKeys = SharedSpaceKeys(
      SharedKeys(
        server.as(person),
        KeyPins(MemoryKeyPinStore()),
        cipher,
        me: person,
      ),
      cipher,
      () async => {_space},
    );
    final keys = MyrmexKeys(
      keyRows,
      cipher,
      () async => account,
      spaces: spaceKeys,
    );
    opened.add(keys);
    await keys.refresh();
    await spaceKeys.upkeep();
    if (spaceKeys.latestOf(_space) == null) {
      await spaceKeys.newKey(_space);
    }
    return keys;
  }

  /// Which projects are in the shared space: those of [shared].
  MemoryRowSpaces spacesOf(Set<String> shared) =>
      MemoryRowSpaces()..byId.addAll({for (final id in shared) id: _space});

  Future<OwnSettingRepository> ownOf(UnlockedAccountKeys account) async =>
      OwnSettingRepository.sealed(ownRows, await keysOf(account));

  setUpAll(() async {
    alice = (await crypto.newAccount('alice password')).keys;
    bob = (await crypto.newAccount('bob password')).keys;
  });

  setUp(() {
    keyRows = MemoryContentKeyGateway();
    server = FakeSharedKeysServer()
      ..addMember(_space, 'alice', keys: _publicKeys(alice))
      ..addMember(_space, 'bob', keys: _publicKeys(bob));
    rows = MemorySealedRowGateway();
    ownRows = MemorySealedRowGateway();
  });

  tearDown(() {
    for (final keys in opened) {
      keys.dispose();
    }
    opened.clear();
  });

  group('the payload', () {
    test("keeps a project's own part as it was", () {
      final own = ProjectOwn.of('p1', home);

      expect(decodeOwnSetting(encodeOwnSetting(own)), own);
    });

    test("keeps a task's own part as it was, its places' reminders too", () {
      final own = TaskOwn.of('t1', milk);

      expect(decodeOwnSetting(encodeOwnSetting(own)), own);
      expect(own.triggers, {edeka.key: LocationTrigger.arrive});
    });

    test('of a newer schema, or no setting at all, is not read', () {
      expect(
        decodeOwnSetting(_json({'schemaVersion': 2, 'kind': 'task'})),
        isNull,
      );
      expect(decodeOwnSetting(_json({'schemaVersion': 1})), isNull);
    });
  });

  group('split and laid over again', () {
    test("a project's own part comes back as it was", () {
      final shared = sharedProjectOf(home);

      expect(shared.position, 0);
      expect(shared.parentId, isNull);
      expect(shared.favorite, isFalse);
      expect(shared.view, home.defaultView);
      expect(shared.calendarUrl, isNull);
      expect(shared.name, home.name);
      expect(ProjectOwn.of('p1', home).applyTo(shared), home);
    });

    test("a task's own part comes back as it was, its places kept for "
        'everyone and their reminding for the member', () {
      final shared = sharedTaskOf(milk);

      expect(shared.labelIds, isEmpty);
      expect(shared.reminders, isEmpty);
      expect(shared.reminderTimes, isEmpty);
      expect(shared.hideDoneSubTasks, isFalse);
      expect(shared.automaticGiven, isFalse);
      expect(shared.locations.single.trigger, LocationTrigger.none);
      expect(shared.locations.single.key, edeka.key);
      expect(shared.date, milk.date);
      expect(TaskOwn.of('t1', milk).applyTo(shared), milk);
    });
  });

  group('the own rows', () {
    test('are one per project or task, under the same ID on every device '
        'of the account, the last write winning', () async {
      final phone = await ownOf(alice);
      final laptop = await ownOf(alice);

      await phone.put(TaskOwn.of('t1', milk));
      await laptop.put(const TaskOwn(taskId: 't1', reminders: [10]));

      expect(ownRows.byId, hasLength(1));
      expect((await phone.all()).tasks, {
        't1': const TaskOwn(taskId: 't1', reminders: [10]),
      });
    });

    test("name nothing the instance could read: another account's row for "
        'the same task is under another ID, and not read as theirs', () async {
      final mine = await ownOf(alice);
      final theirs = await ownOf(bob);

      await mine.put(TaskOwn.of('t1', milk));
      await theirs.put(const TaskOwn(taskId: 't1'));

      expect(ownRows.byId, hasLength(2));
      expect(ownRows.byId.keys, isNot(contains('t1')));
      expect((await mine.all()).tasks['t1'], TaskOwn.of('t1', milk));
    });

    test('are forgotten with their project or task, and only theirs', () async {
      final own = await ownOf(alice);
      await own.putAll([
        ProjectOwn.of('p1', home),
        TaskOwn.of('t1', milk),
        TaskOwn.of('t2', milk),
      ]);

      await own.forget(projectIds: ['p1'], taskIds: ['t1', 'gone']);

      final kept = await own.all();
      expect(kept.projects, isEmpty);
      expect(kept.tasks.keys, ['t2']);
    });
  });

  group('a shared project', () {
    Future<ProjectRepository> projects(
      UnlockedAccountKeys account, {
      Set<String> shared = const {},
    }) async => ProjectRepository.sealed(
      rows,
      await keysOf(account),
      own: await ownOf(account),
      spaces: spacesOf(shared),
    );

    test("keeps the member's own part in their own row, out of what every "
        'member reads, and shows it to them as before', () async {
      final unshared = await projects(alice);
      final id = await unshared.save(home);
      final mine = await projects(alice, shared: {id});

      await mine.update(id, home);

      final everyone = ProjectRepository.sealed(rows, await keysOf(alice));
      expect((await everyone.all()).single.content, sharedProjectOf(home));
      expect((await mine.all()).single.content, home);
      expect((await (await ownOf(alice)).all()).projects[id]!.favorite, isTrue);
    });

    test('one nobody shares keeps it all in its own row, as before', () async {
      final mine = await projects(alice);
      final id = await mine.save(home);

      await mine.update(id, home.copyWith(favorite: false));

      expect(ownRows.byId, isEmpty);
      final plain = ProjectRepository.sealed(rows, await keysOf(alice));
      expect(
        (await plain.all()).single.content,
        home.copyWith(favorite: false),
      );
    });

    test("deleted, takes the member's own row with it", () async {
      final id = await (await projects(alice)).save(home);
      final shared = await projects(alice, shared: {id});
      await shared.update(id, home);

      await shared.delete(id);

      expect(ownRows.byId, isEmpty);
    });
  });

  group('a task in a shared project', () {
    Future<TaskRepository> tasks(
      UnlockedAccountKeys account, {
      Set<String> shared = const {shopping},
    }) async => TaskRepository.sealed(
      rows,
      await keysOf(account),
      own: await ownOf(account),
      spaces: spacesOf(shared),
    );

    test("added, keeps the member's labels, reminders and places' reminding "
        'in their own row, and shows them to them', () async {
      final mine = await tasks(alice);

      final id = await mine.add(milk);

      final everyone = TaskRepository.sealed(rows, await keysOf(alice));
      expect((await everyone.all()).single.content, sharedTaskOf(milk));
      expect((await mine.all()).single.content, milk);
      expect((await (await ownOf(alice)).all()).tasks.keys, [id]);
    });

    test("changed, changes the member's own row and what everyone reads "
        'apart', () async {
      final mine = await tasks(alice);
      final id = await mine.add(milk);

      await mine.update(
        id,
        milk.copyWith(title: 'Buy oat milk', labelIds: const []),
      );

      final everyone = TaskRepository.sealed(rows, await keysOf(alice));
      expect((await everyone.all()).single.content!.title, 'Buy oat milk');
      expect((await mine.all()).single.content!.labelIds, isEmpty);
      expect(ownRows.byId, hasLength(1));
    });

    test('in a project nobody shares, keeps it all in its own row', () async {
      final mine = await tasks(alice, shared: const {});

      // As an assignee's mark, never given in a project of one's own.
      final own = milk.copyWith(automaticGiven: false);
      await mine.add(own);

      expect(ownRows.byId, isEmpty);
      final plain = TaskRepository.sealed(rows, await keysOf(alice));
      expect((await plain.all()).single.content, own);
    });

    test("deleted, takes the member's own row with it", () async {
      final mine = await tasks(alice);
      final id = await mine.add(milk);

      await mine.delete(id);

      expect(rows.byId, isEmpty);
      expect(ownRows.byId, isEmpty);
    });
  });
}

/// [json] as a payload, before sealing.
ByteData _json(Map<String, Object?> json) =>
    ByteData.sublistView(Uint8List.fromList(utf8.encode(jsonEncode(json))));

/// The shared space the shared projects here are in.
const _space = '01a1c000-0000-7000-8000-00000000000b';

PublicKeys _publicKeys(UnlockedAccountKeys account) => (
  encryption: account.encryptionPublicKey,
  signing: account.signingPublicKey,
);
