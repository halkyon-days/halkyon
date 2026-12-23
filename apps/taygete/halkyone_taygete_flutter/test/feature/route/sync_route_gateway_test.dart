import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_client/halkyone_taygete_client.dart'
    as protocol;
import 'package:halkyone_taygete_flutter/src/core/privacy/sync_content_key_gateway.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/sync_route_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:latlong2/latlong.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

// The routes on the device's own database, as the sync engine keeps them,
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
  late RouteRepository routes;

  const isar = RouteContent(
    name: 'Along the Isar',
    profile: RouteProfile.run,
    waypoints: [LatLng(48.137154, 11.576124), LatLng(48.1201, 11.5832)],
    planned: RouteGeometry(
      points: [LatLng(48.137154, 11.576124), LatLng(48.1201, 11.5832)],
      elevations: [519.5, 512],
      distanceMetres: 2050,
      descentMetres: 7,
    ),
  );

  setUpAll(() async {
    alice = (await crypto.newAccount('alice password')).keys;
  });

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('routes');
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
    routes = RouteRepository.sealed(SyncRouteGateway(db, sync), keys);
  });

  tearDown(() async {
    await routes.dispose();
    keys.dispose();
    await sync.dispose();
    await db.close();
    await folder.delete(recursive: true);
  });

  test('a route is kept, edited and read back opened', () async {
    final id = await routes.save(isar);
    const renamed = RouteContent(
      name: 'Isar, short',
      profile: RouteProfile.hike,
      waypoints: [LatLng(48, 11)],
    );

    await routes.update(id, renamed);

    expect(await routes.all(), [StoredRoute(id, renamed)]);
  });

  test('deleting a route blanks its payload first', () async {
    final id = await routes.save(isar);
    final kept = await routes.save(isar);

    await routes.delete(id);

    expect(await routes.all(), [StoredRoute(kept, isar)]);
    // The sync engine keeps the deleted row as its tombstone: blank.
    final rows = await db.db.unsafeQuery(
      'SELECT length("payload"), "keyId", "nonce" FROM "route"',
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
