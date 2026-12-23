import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_client/halkyone_taygete_client.dart'
    as protocol;
import 'package:halkyone_taygete_flutter/src/core/privacy/sync_content_key_gateway.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_plan_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/sync_strength_plan_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_plan.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

// The strength plans on the device's own database, as the sync engine keeps them,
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
  late StrengthPlanRepository plans;

  const home = StrengthPlanContent(name: 'Day A');

  setUpAll(() async {
    alice = (await crypto.newAccount('alice password')).keys;
  });

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('strength_plans');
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
    plans = StrengthPlanRepository.sealed(
      SyncStrengthPlanGateway(db, sync),
      keys,
    );
  });

  tearDown(() async {
    await plans.dispose();
    keys.dispose();
    await sync.dispose();
    await db.close();
    await folder.delete(recursive: true);
  });

  test('a plan is kept, edited and read back opened', () async {
    final id = await plans.save(home);
    final renamed = home.copyWith(name: 'Day B');

    await plans.update(id, renamed);

    expect(await plans.all(), [StoredStrengthPlan(id, renamed)]);
  });

  test('deleting a plan blanks its payload first', () async {
    final id = await plans.save(home);
    final kept = await plans.save(home);

    await plans.delete(id);

    expect(await plans.all(), [StoredStrengthPlan(kept, home)]);
    // The sync engine keeps the deleted row as its tombstone: blank.
    final rows = await db.db.unsafeQuery(
      'SELECT length("payload"), "keyId", "nonce" FROM "strength_plan"',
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
