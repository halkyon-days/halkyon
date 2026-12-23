import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_client/halkyone_taygete_client.dart'
    as protocol;
import 'package:halkyone_taygete_flutter/src/core/privacy/sync_content_key_gateway.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/loop_lines.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/sync_day_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

// The days on the device's own database, as the sync engine keeps them, with
// libsodium as its build hook compiles it.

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
  late DayRepository days;

  final tuesday = DateTime.utc(2026, 10, 27);

  LoopLines read(List<int> hours, {int steps = 9876}) => LoopLines()
    ..add({'kind': 'summary', 'date': '2026-10-27', 'steps': steps})
    ..add({
      'kind': 'heart',
      'date': '2026-10-27',
      'runs': [
        for (final hour in hours)
          {
            'at': hour * 3600,
            'trigger': 'timed',
            'bpm': [60],
          },
      ],
    })
    ..add({'kind': 'sleep', 'date': '2026-10-27', 'rating': 'well'});

  setUpAll(() async {
    alice = (await crypto.newAccount('alice password')).keys;
  });

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('days');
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
    days = DayRepository.sealed(SyncDayGateway(db, sync), keys);
  });

  tearDown(() async {
    await days.dispose();
    keys.dispose();
    await sync.dispose();
    await db.close();
    await folder.delete(recursive: true);
  });

  test('a day, its heart rate and its night are kept, and read back '
      'opened', () async {
    await days.take(read([1, 7]));

    final [stored] = await days.all();
    expect(stored.date, tuesday);
    expect(stored.day?.steps, 9876);
    expect(stored.night, isNotNull);
    expect((await days.heart(tuesday)).map((run) => run.at.inHours), [1, 7]);
  });

  test('a day read again rewrites its rows, a chunk it no longer has '
      'deleted', () async {
    await days.take(read([1, 7]));

    await days.take(read([1], steps: 10000));

    expect(await protocol.Day.db.count(db), 1);
    expect(await protocol.Night.db.count(db), 1);
    expect(await protocol.DaySeries.db.count(db), 1);
    expect((await days.all()).single.day?.steps, 10000);
    expect(await days.heart(tuesday), hasLength(1));
  });
}
