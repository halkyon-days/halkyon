import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_client/halkyone_myrmex_client.dart' as protocol;
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/sync_content_key_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/project_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/sync_project_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/stored_project.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

// The projects on the device's own database, as the sync engine keeps them,
// with libsodium as its build hook compiles it.

final _person = protocol.UuidValue.withValidation(
  '01a16000-0000-7000-8000-000000000001',
);

void main() {
  final crypto = SodiumAccountCrypto();
  late UnlockedAccountKeys alice;
  late Directory folder;
  late OfflineSyncDatabaseSession db;
  late SyncService sync;
  late MyrmexKeys keys;
  late ProjectRepository projects;

  const home = ProjectContent(name: 'Home', position: 1);

  setUpAll(() async {
    alice = (await crypto.newAccount('alice password')).keys;
  });

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('projects');
    db = await protocol.Client(
      'http://127.0.0.1:9/',
    ).createSyncSession('${folder.path}/db.sqlite', persistentUserId: _person);
    sync = SyncService(
      ({required onMerge}) async {},
      debounce: const Duration(days: 1),
    );
    keys = MyrmexKeys(
      SyncContentKeyGateway(db, sync),
      SodiumContentCipher(),
      () async => alice,
    );
    await keys.refresh();
    projects = ProjectRepository.sealed(
      SyncProjectGateway(db, sync, SpaceWrites(db, _person)),
      keys,
    );
  });

  tearDown(() async {
    await projects.dispose();
    keys.dispose();
    await sync.dispose();
    await db.close();
    await folder.delete(recursive: true);
  });

  test(
    'the Inbox and a project are kept, edited and read back opened',
    () async {
      final inbox = await projects.ensureInbox();
      expect(await projects.ensureInbox(), inbox);
      final id = await projects.save(home);
      const renamed = ProjectContent(name: 'House', position: 1);

      await projects.update(id, renamed);

      expect(await projects.all(), [
        StoredProject(inbox, ProjectContent.inbox, inbox: true),
        StoredProject(id, renamed),
      ]);
    },
  );

  test('deleting a project blanks its payload first', () async {
    final id = await projects.save(home);
    final kept = await projects.save(home);

    await projects.delete(id);

    expect(await projects.all(), [StoredProject(kept, home)]);
    // The sync engine keeps the deleted row as its tombstone: blank.
    final rows = await db.db.unsafeQuery(
      'SELECT length("payload"), "keyId", "nonce" FROM "project"',
    );
    final blank = [
      for (final row in rows)
        if (row[0] == 0) row,
    ];
    expect(rows.length - blank.length, 1);
    expect(blank, hasLength(1));
    expect(blank.single.skip(1), [null, null]);
  });
}
