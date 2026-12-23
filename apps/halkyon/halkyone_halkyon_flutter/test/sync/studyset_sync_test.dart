// Studysets synced over the network, against a separately started server (ADR 0001,
// rule 9: the client's and the server's sync engines can't share one process).
// Every device is its own client and local database with the app's real gateway
// and repository on top, and syncs only when a test says so.
//
// Needs `serverpod start` running; tool/check.sh skips these tests. Run them in
// this package with `flutter test -t requires-server`. Each run makes two new
// people on the development database (`signInNewPerson`).
@Tags(['requires-server'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart';

import 'support/sync_devices.dart';

void main() {
  late AuthSuccess alice;
  late AuthSuccess bob;
  late Directory folder;
  final devices = <SyncDevice>[];

  setUpAll(() async {
    alice = await signInNewPerson();
    bob = await signInNewPerson();
  });

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('studyset_sync_');
  });

  tearDown(() async {
    for (final device in devices) {
      await device.close();
    }
    devices.clear();
    await folder.delete(recursive: true);
  });

  /// A device of [person]. Its local database claims [space] as its personal
  /// space: the person's own, unless a test forges another.
  Future<SyncDevice> device(
    AuthSuccess person,
    String name, {
    protocol.UuidValue? space,
  }) async {
    final device = await SyncDevice.open(
      person,
      File('${folder.path}/$name.sqlite'),
      space: space ?? person.authUserId,
    );
    devices.add(device);
    return device;
  }

  test('two devices of one person end up with the same studysets', () async {
    final phone = await device(alice, 'phone');
    final laptop = await device(alice, 'laptop');

    final id = await phone.studysets.create(StudysetContent.titled('Japanese'));
    await phone.sync();
    await laptop.sync();
    final onLaptop = await laptop.studyset(id);
    expect(onLaptop?.content.title, 'Japanese');

    await laptop.studysets.updateContent(
      id,
      onLaptop!.content.copyWith(title: '日本語'),
    );
    await laptop.sync();
    await phone.sync();
    expect((await phone.studyset(id))?.content.title, '日本語');
  });

  test('starring and archiving on one device and renaming on another all '
      'survive', () async {
    final phone = await device(alice, 'phone');
    final laptop = await device(alice, 'laptop');
    final id = await phone.studysets.create(StudysetContent.titled('Japanese'));
    await phone.sync();
    await laptop.sync();

    await phone.studysets.star(id);
    await phone.studysets.archive(id);
    await laptop.studysets.updateContent(
      id,
      StudysetContent.titled('日本語'),
    );
    await phone.sync();
    await laptop.sync();
    await phone.sync();

    for (final device in [phone, laptop]) {
      final studyset = await device.studyset(id);
      expect(studyset?.content.title, '日本語');
      expect(studyset?.isStarred, isTrue);
      expect(studyset?.isArchived, isTrue);
    }

    await laptop.studysets.unstar(id);
    await laptop.studysets.unarchive(id);
    await laptop.sync();
    await phone.sync();
    final onPhone = await phone.studyset(id);
    expect(onPhone?.isStarred, isFalse);
    expect(onPhone?.isArchived, isFalse);
  });

  test('a deleted studyset leaves the other devices and is blank on the '
      'server', () async {
    final phone = await device(alice, 'phone');
    final laptop = await device(alice, 'laptop');
    final id = await phone.studysets.create(
      StudysetContent.titled('Private notes'),
    );
    await phone.sync();
    await laptop.sync();

    // The repository blanks the payload, then deletes; one sync carries both.
    await phone.studysets.delete(id);
    await phone.sync();
    await laptop.sync();

    expect(await laptop.studyset(id), isNull);
    // The engine keeps the deleted row until its space is deleted, so its
    // content has to be gone (ADR 0002, rule 2).
    // SELECT "payload" FROM "studyset" WHERE "id" = $1
    final rows = await queryServer(
      'SELECT "payload" FROM "studyset" WHERE "id" = @id:uuid',
      {'id': id},
    );
    expect(rows.single.single, isEmpty);
  });

  test("a studyset forged into another person's space never leaves the "
      'device', () async {
    // Bob has synced before, so his personal space exists on the server.
    final bobsPhone = await device(bob, 'bobs-phone');
    await bobsPhone.sync();
    // Alice's device, signed in as her, but its database claims Bob's space.
    final forged = await device(alice, 'forged', space: bob.authUserId);
    final intruder = await forged.studysets.create(
      StudysetContent.titled('Intruder'),
    );

    // The server announces which spaces a device syncs (only Alice's), so the
    // forged row is never sent. A modified client sending it anyway would
    // meet the server's own check (`_assertCanMergeInboundSpace` in the sync
    // engine), which this test can't reach without speaking the sync
    // protocol by hand.
    await forged.sync();
    await bobsPhone.sync();

    expect(await bobsPhone.studyset(intruder), isNull);
    // SELECT 1 FROM "studyset" WHERE "id" = $1
    final onServer = await queryServer(
      'SELECT 1 FROM "studyset" WHERE "id" = @id:uuid',
      {'id': intruder},
    );
    expect(onServer, isEmpty);
  });

  test(
    "claiming another person's space shows none of their studysets",
    () async {
      final bobsPhone = await device(bob, 'bobs-phone');
      final bobs = await bobsPhone.studysets.create(
        StudysetContent.titled("Bob's"),
      );
      await bobsPhone.sync();

      // Alice's device claims Bob's space but writes nothing, so nothing is
      // refused: the server sends only the spaces Alice has access to.
      final forged = await device(alice, 'forged', space: bob.authUserId);
      await forged.sync();

      expect(await forged.studyset(bobs), isNull);
    },
  );
}
