// Files synced over the network, against a separately started server (ADR
// 0001, rule 9; ADR 0004, rule 5): the asset row syncs like all content, the
// file goes through the server's storage. Every device is its own client,
// local database and file cache with the app's real gateways and repository
// on top, and syncs and uploads only when a test says so.
//
// Needs `serverpod start` running; tool/check.sh skips these tests. Run them in
// this package with `flutter test -t requires-server`. Each run makes one new
// person on the development database (`signInNewPerson`). That nobody else gets a
// person's file is the server's tests' (asset_test.dart).
@Tags(['requires-server'])
library;

import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart';

import 'support/sync_devices.dart';

void main() {
  late AuthSuccess alice;
  late Directory folder;
  final devices = <SyncDevice>[];

  setUpAll(() async {
    alice = await signInNewPerson();
  });

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('asset_sync_');
  });

  tearDown(() async {
    for (final device in devices) {
      await device.close();
    }
    devices.clear();
    await folder.delete(recursive: true);
  });

  /// A device of [person]'s.
  Future<SyncDevice> device(AuthSuccess person, String name) async {
    final device = await SyncDevice.open(
      person,
      File('${folder.path}/$name.sqlite'),
      space: person.authUserId,
    );
    devices.add(device);
    return device;
  }

  /// An image of its own for each test, so the server never has it already.
  Uint8List newImage() => Uint8List.fromList(
    List.generate(4096, (_) => Random.secure().nextInt(256)),
  );

  test('a file added on one device is shown on another once synced and '
      'uploaded', () async {
    final phone = await device(alice, 'phone');
    final laptop = await device(alice, 'laptop');
    final image = newImage();
    final id = await phone.assets.add(
      image,
      fileName: 'cat.png',
      mimeType: 'image/png',
      studysetId: null,
    );
    await phone.sync();
    await laptop.sync();

    expect(
      await laptop.assets.fileOf(id),
      isNull,
      reason: 'the row is there, the file not yet',
    );

    await phone.assets.uploadPending();
    final file = await laptop.assets.fileOf(id);

    expect(file?.bytes, image);
    expect(file?.fileName, 'cat.png');
    expect(file?.mimeType, 'image/png');
  });
}
