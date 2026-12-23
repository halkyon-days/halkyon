import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/project_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/stored_project.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_sealed_row_gateway.dart';

/// The person's projects, sealed on the way to the instance and opened on
/// the way back (ADR 0033, D5, D6), with libsodium.
void main() {
  final crypto = SodiumAccountCrypto();
  late UnlockedAccountKeys alice;
  late UnlockedAccountKeys bob;
  late MemoryContentKeyGateway keyRows;
  late MemorySealedRowGateway rows;
  final opened = <MyrmexKeys>[];

  const home = ProjectContent(
    name: 'Home',
    color: PaletteColor.fern,
    position: 1,
  );

  Future<ProjectRepository> device(UnlockedAccountKeys? account) async {
    final keys = MyrmexKeys(
      keyRows,
      SodiumContentCipher(),
      () async => account,
    );
    opened.add(keys);
    await keys.refresh();
    return ProjectRepository.sealed(rows, keys);
  }

  setUpAll(() async {
    alice = (await crypto.newAccount('alice password')).keys;
    bob = (await crypto.newAccount('bob password')).keys;
  });

  setUp(() {
    keyRows = MemoryContentKeyGateway();
    rows = MemorySealedRowGateway();
  });

  tearDown(() {
    for (final keys in opened) {
      keys.dispose();
    }
    opened.clear();
  });

  group('the Inbox', () {
    test('is made once, under the same ID on every device of the account, '
        'and first', () async {
      final phone = await device(alice);
      final id = await phone.ensureInbox();
      await phone.save(home);

      final laptop = await device(alice);
      expect(await laptop.ensureInbox(), id);
      expect(rows.byId.keys.where((key) => key == id), hasLength(1));
      final all = await laptop.all();
      expect(all.first, StoredProject(id, ProjectContent.inbox, inbox: true));
      expect(all.where((project) => project.inbox), hasLength(1));
    });

    test('two devices making it offline write one row, not two', () async {
      final phone = await device(alice);
      final laptop = await device(alice);

      // Neither sees the other's write before making its own.
      final ids = await Future.wait([
        phone.ensureInbox(),
        laptop.ensureInbox(),
      ]);

      expect(ids.toSet(), hasLength(1));
      expect(rows.byId, hasLength(1));
    });

    test("names nothing of the person's that the instance could read: its "
        "ID isn't the person's nor the same for another account", () async {
      final mine = await (await device(alice)).ensureInbox();
      final theirs = await (await device(bob)).ensureInbox();

      expect(mine, isNot(theirs));
    });

    test("can't be deleted", () async {
      final phone = await device(alice);
      final id = await phone.ensureInbox();

      await expectLater(phone.delete(id), throwsA(isA<InboxKept>()));
      expect(rows.byId.keys, contains(id));
    });

    test('is only the row under its ID: a row claiming to be it elsewhere is '
        'just a project', () async {
      final phone = await device(alice);
      final other = await phone.save(home);

      final all = await phone.all();
      expect(all.single, StoredProject(other, home));
    });
  });

  test('a project made on one device reads on another of the account, '
      'edited and deleted there', () async {
    final laptop = await device(alice);
    final id = await laptop.save(home);
    final phone = await device(alice);
    expect(await phone.all(), [StoredProject(id, home)]);

    final renamed = home.copyWith(name: 'House', color: () => null);
    await phone.update(id, renamed);
    expect(await laptop.all(), [StoredProject(id, renamed)]);

    await laptop.delete(id);
    expect(await phone.all(), isEmpty);
  });

  test('projects come in their order, the Inbox first', () async {
    final phone = await device(alice);
    final second = await phone.save(home.copyWith(name: 'B', position: 2));
    final first = await phone.save(home.copyWith(name: 'A', position: 1));
    final inbox = await phone.ensureInbox();

    expect(
      [for (final project in await phone.all()) project.id],
      [
        inbox,
        first,
        second,
      ],
    );
  });

  test('nothing the instance gets is readable: no name, no colour, no '
      'JSON', () async {
    await (await device(alice)).save(home);

    final sealed = rows.byId.values.single;
    expect(sealed.keyId, isNotNull);
    final text = utf8.decode(
      Uint8List.sublistView(sealed.payload),
      allowMalformed: true,
    );
    expect(text, isNot(contains('Home')));
    expect(text, isNot(contains('fern')));
    expect(text, isNot(contains('schemaVersion')));
  });

  test("another person's project, a readable one, or one moved to another "
      'row shows locked, never as theirs', () async {
    final id = await (await device(alice)).save(home);
    final sealed = rows.byId[id]!;
    rows.byId
      ..['moved'] = sealed
      ..['readable'] = (
        keyId: null,
        nonce: null,
        payload: ByteData.sublistView(
          Uint8List.fromList(utf8.encode('{"schemaVersion":1,"name":"X"}')),
        ),
      );

    final others = await device(bob);
    expect(
      (await others.all()).where((project) => project.content != null),
      isEmpty,
    );
    final mine = await device(alice);
    expect(
      {for (final project in await mine.all()) project.id: project.content},
      {id: home, 'moved': null, 'readable': null},
    );
  });

  test('an Inbox sealed for another row shows locked, never as the '
      "person's Inbox", () async {
    final phone = await device(alice);
    final other = await phone.save(home);
    final inbox = phone.inboxId;
    rows.byId[inbox] = rows.byId[other]!;

    final all = await phone.all();
    expect(all.firstWhere((project) => project.inbox).content, isNull);
  });

  test('a device without the keys reads nothing and saves nothing, not '
      'even the Inbox', () async {
    await (await device(alice)).save(home);
    final stranger = await device(null);

    expect((await stranger.all()).single.content, isNull);
    await expectLater(stranger.save(home), throwsA(isA<KeysMissing>()));
    await expectLater(stranger.ensureInbox(), throwsA(isA<KeysMissing>()));
    expect(rows.byId, hasLength(1));
  });

  test('a change here or from another device is told', () async {
    final phone = await device(alice);
    var told = 0;
    final listening = phone.changes.listen((_) => told++);

    await phone.save(home);
    rows.bringRemoteChanges();
    await Future<void>.delayed(Duration.zero);

    expect(told, 2);
    await listening.cancel();
  });
}
