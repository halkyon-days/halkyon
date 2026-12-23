import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_client/halkyone_taygete_client.dart'
    as protocol;
import 'package:halkyone_taygete_flutter/src/core/privacy/sync_content_key_gateway.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/place_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/sync_place_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

// The training places on the device's own database, as the sync engine keeps them,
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
  late TaygeteKeys keys;
  late PlaceRepository places;

  final home = PlaceContent.home('Home');

  setUpAll(() async {
    alice = (await crypto.newAccount('alice password')).keys;
  });

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('places');
    db = await protocol.Client(
      'http://127.0.0.1:9/',
    ).createSyncSession('${folder.path}/db.sqlite', persistentUserId: _person);
    sync = SyncService(
      ({required onMerge}) async {},
      debounce: const Duration(days: 1),
    );
    keys = TaygeteKeys(
      SyncContentKeyGateway(db, sync),
      SodiumContentCipher(),
      () async => alice,
    );
    await keys.refresh();
    places = PlaceRepository.sealed(SyncPlaceGateway(db, sync), keys);
  });

  tearDown(() async {
    await places.dispose();
    keys.dispose();
    await sync.dispose();
    await db.close();
    await folder.delete(recursive: true);
  });

  test('a place is kept, edited and read back opened', () async {
    final id = await places.save(home);
    final renamed = home.copyWith(name: 'Home, upstairs');

    await places.update(id, renamed);

    expect(await places.all(), [StoredPlace(id, renamed)]);
  });

  test('deleting a place blanks its payload first', () async {
    final id = await places.save(home);
    final kept = await places.save(home);

    await places.delete(id);

    expect(await places.all(), [StoredPlace(kept, home)]);
    // The sync engine keeps the deleted row as its tombstone: blank.
    final rows = await db.db.unsafeQuery(
      'SELECT length("payload"), "keyId", "nonce" FROM "training_place"',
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
