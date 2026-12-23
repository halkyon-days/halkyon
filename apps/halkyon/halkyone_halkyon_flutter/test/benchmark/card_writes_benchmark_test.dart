@Tags(['benchmark'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/privacy/data/content_keys.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy_ledger.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/sync_content_key_gateway.dart';
import 'package:halkyone_halkyon_core/core/sync/space_router.dart';
import 'package:halkyone_halkyon_core/core/sync/sync_space_lookup.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/sync_card_gateway.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/sync_studyset_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// How long sharing's heaviest writes take on the real gateways and the
/// sync engine, over a local database without a server: a studyset's
/// cards written into a shared space (sharing's Content step) and every
/// card of a studyset deleted for good (its Cleaning step, and Delete now).
///
/// Slow, so out of the normal run: `HALKYON_BENCHMARK=1 flutter test -t
/// benchmark test/benchmark/`, `HALKYON_BENCHMARK_CARDS` cards (2,000 by
/// default).
void main() {
  final cards =
      int.tryParse(
        Platform.environment['HALKYON_BENCHMARK_CARDS'] ?? '',
      ) ??
      2000;
  final skip = Platform.environment['HALKYON_BENCHMARK'] == null
      ? 'a benchmark: set HALKYON_BENCHMARK=1 to run it'
      : null;
  final person = const protocol.Uuid().v7obj();
  final space = const protocol.Uuid().v7();
  final crypto = FakeAccountCrypto();
  final alice = crypto.keysNumbered(1);
  late OfflineSyncDatabaseSession db;
  late SyncService sync;
  late Directory folder;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('card_writes_benchmark');
    addTearDown(() => folder.delete(recursive: true));
    final client = protocol.Client('http://127.0.0.1:9/');
    db = await client.createSyncSession(
      '${folder.path}/sync.sqlite',
      persistentUserId: person,
    );
    // Closed, or a suite of such tests runs out of open files.
    addTearDown(db.close);
    sync = SyncService(
      ({required onMerge}) async {},
      debounce: const Duration(days: 1),
    );
    addTearDown(sync.dispose);
  });

  /// The person's device as the app opens it, the router on the engine.
  Future<
    ({
      SharedSpaceKeys spaceKeys,
      SyncStudysetGateway studysets,
      CardRepository cards,
      SpaceRouter router,
    })
  >
  device() async {
    final server = FakeSharedKeysServer()
      ..addMember(
        space,
        'alice',
        keys: (
          encryption: alice.encryptionPublicKey,
          signing: alice.signingPublicKey,
        ),
      );
    final ledger = PrivacyLedger(MemoryPrivacyLedgerStore());
    await ledger.open();
    final keys = ContentKeys(
      SyncContentKeyGateway(db, sync),
      FakeContentCipher(),
      () async => alice,
      seen: ledger,
    );
    await keys.refresh();
    final spaceKeys = SharedSpaceKeys(
      SharedKeys(
        server.as('alice'),
        KeyPins(MemoryKeyPinStore()),
        keys.cipher,
        me: 'alice',
      ),
      keys.cipher,
      () async => {space},
    );
    final router = SpaceRouter(SyncSpaceLookup(db, person.uuid));
    final writes = SpaceWrites(db, person, placeOf: router.spaceOf);
    final privacy = Privacy(db, keys, writes)
      ..spaces = router
      ..spaceKeys = spaceKeys;
    final repository = CardRepository(
      SyncCardGateway(
        db,
        sync,
        const protocol.Uuid().v7(),
        privacy,
        writes,
      ),
    );
    addTearDown(() async {
      await repository.dispose();
      await privacy.dispose();
      await spaceKeys.dispose();
      await keys.dispose();
    });
    return (
      spaceKeys: spaceKeys,
      studysets: SyncStudysetGateway(db, sync, privacy, writes),
      cards: repository,
      router: router,
    );
  }

  ByteData json(Map<String, Object?> value) =>
      ByteData.sublistView(utf8.encode(jsonEncode(value)));

  List<CardContent> contents() => [
    for (var i = 0; i < cards; i++)
      CardContent(
        front: RichContent.plain('front $i'),
        back: RichContent.plain('back $i'),
      ),
  ];

  Future<Duration> timed(Future<void> Function() work) async {
    final watch = Stopwatch()..start();
    await work();
    return watch.elapsed;
  }

  test(
    'writing cards into a shared studyset, then deleting them for '
    'good',
    () async {
      await _joined(db, person, space);
      final laptop = await device();
      await laptop.spaceKeys.newKey(space);
      final top = Privacy.newId().uuid;
      laptop.router.placeIn(top, space);
      await laptop.studysets.insert(
        json({'schemaVersion': 1, 'title': 'Shared'}),
        DateTime.utc(2026, 11, 17),
        id: top,
      );

      final written = await timed(
        () => laptop.cards.createAll(top, contents()),
      );
      expect(await laptop.cards.cardsOf(top), hasLength(cards));
      final deleted = await timed(() => laptop.cards.deleteAllOf(top));
      expect(await laptop.cards.cardsOf(top), isEmpty);
      // ignore: avoid_print, what a benchmark is for.
      print(
        '$cards cards into a shared studyset: written in '
        '${written.inMilliseconds} ms, deleted in ${deleted.inMilliseconds} ms',
      );
    },
    skip: skip,
    timeout: Timeout.none,
  );

  test(
    "writing cards into the person's own studyset, then deleting them "
    'for good',
    () async {
      final laptop = await device();
      final own = await laptop.studysets.insert(
        json({'schemaVersion': 1, 'title': 'Own'}),
        DateTime.utc(2026, 11, 17),
      );

      final written = await timed(
        () => laptop.cards.createAll(own, contents()),
      );
      expect(await laptop.cards.cardsOf(own), hasLength(cards));
      final deleted = await timed(() => laptop.cards.deleteAllOf(own));
      expect(await laptop.cards.cardsOf(own), isEmpty);
      // ignore: avoid_print, what a benchmark is for.
      print(
        "$cards cards into the person's own studyset: written in "
        '${written.inMilliseconds} ms, deleted in ${deleted.inMilliseconds} ms',
      );
    },
    skip: skip,
    timeout: Timeout.none,
  );
}

/// Makes the person a member who writes of [space] in [db], as a sync
/// brings a space: the engine knows a space by a row in it, here a studyset
/// of a member's.
Future<void> _joined(
  OfflineSyncDatabaseSession db,
  protocol.UuidValue person,
  String space,
) async {
  final uuid = protocol.UuidValue.withValidation(space);
  await db.db.transactionForUser(
    uuid,
    (t) => protocol.Studyset.db.insertRow(
      db,
      protocol.Studyset(payload: ByteData(1)),
      transaction: t,
    ),
  );
  final row = await OfflineSyncSpace.db.findFirstRow(
    db,
    where: (t) => t.uuidSpaceId.equals(uuid),
  );
  await OfflineSyncSpaceMember.db.insertRow(
    db,
    OfflineSyncSpaceMember(
      spaceId: row!.id!,
      userUuid: person,
      role: OfflineSyncSpaceRole.readWrite,
    ),
  );
}
