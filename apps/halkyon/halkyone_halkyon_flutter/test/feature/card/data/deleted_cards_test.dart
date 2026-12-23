import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/privacy/data/content_keys.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy_ledger.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/sync_content_key_gateway.dart';
import 'package:halkyone_halkyon_core/feature/card/data/deleted_cards.dart';
import 'package:halkyone_halkyon_core/feature/card/data/sync_card_gateway.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/sync_studyset_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// The person's ratings, tags and burials of a card deleted elsewhere,
/// written meanwhile, go once a sync tells of the deletion (Halkyon's ADR
/// 0044, D26; ADR 0084, D15); those of cards still there, or not arrived
/// yet, stay. On the real gateway, over a local database without a server;
/// `test/sync/card_sync_test.dart` holds it across two devices.
void main() {
  final person = const protocol.Uuid().v7obj();
  final crypto = FakeAccountCrypto();
  late OfflineSyncDatabaseSession db;
  late SyncCardGateway gateway;
  late SpaceWrites writes;
  late SyncStudysetGateway studysets;

  setUp(() async {
    final folder = await Directory.systemTemp.createTemp('deleted_cards');
    addTearDown(() => folder.delete(recursive: true));
    final client = protocol.Client('http://127.0.0.1:9/');
    db = await client.createSyncSession(
      '${folder.path}/sync.sqlite',
      persistentUserId: person,
    );
    addTearDown(db.close);
    final sync = SyncService(
      ({required onMerge}) async {},
      debounce: const Duration(days: 1),
    );
    addTearDown(sync.dispose);
    final ledger = PrivacyLedger(MemoryPrivacyLedgerStore());
    await ledger.open();
    final keys = ContentKeys(
      SyncContentKeyGateway(db, sync),
      FakeContentCipher(),
      () async => crypto.keysNumbered(1),
      seen: ledger,
    );
    await keys.refresh();
    writes = SpaceWrites(db, person);
    final privacy = Privacy(db, keys, writes);
    addTearDown(() async {
      await privacy.dispose();
      await keys.dispose();
    });
    gateway = SyncCardGateway(
      db,
      sync,
      const protocol.Uuid().v7(),
      privacy,
      writes,
    );
    studysets = SyncStudysetGateway(db, sync, privacy, writes);
  });

  ByteData json(Map<String, Object?> value) =>
      ByteData.sublistView(utf8.encode(jsonEncode(value)));

  protocol.UuidValue uuid(String id) => protocol.UuidValue.withValidation(id);

  Future<List<String>> cards(int count) async {
    final studyset = await studysets.insert(
      json({'schemaVersion': 1, 'title': 'Studyset'}),
      DateTime.utc(2026, 12, 21),
    );
    return await gateway.insertCards(studyset, [
      for (var i = 0; i < count; i++)
        (
          position: 'a$i',
          payload: json({
            'schemaVersion': 1,
            'type': 'basic',
            'front': 'front $i',
            'back': 'back',
          }),
        ),
    ]);
  }

  /// A rating, a tag and a burial of each of [ids], as another device's
  /// sync would bring them.
  Future<void> named(Iterable<String> ids) async {
    final tag = await protocol.Tag.db.insertRow(
      db,
      protocol.Tag(payload: json({'schemaVersion': 1, 'name': 'verbs'})),
    );
    for (final id in ids) {
      await protocol.ReviewLog.db.insertRow(
        db,
        protocol.ReviewLog(
          cardId: uuid(id),
          rating: 3,
          reviewedAt: DateTime.utc(2026, 12, 21),
          durationMs: 1000,
        ),
      );
      await protocol.CardTag.db.insertRow(
        db,
        protocol.CardTag(cardId: uuid(id), tagId: tag.id!),
      );
      await gateway.updateBuriedAt(id, DateTime.utc(2026, 12, 21));
    }
  }

  Future<Set<String>> namedCards() async => {
    for (final row in await protocol.ReviewLog.db.find(db)) row.cardId.uuid,
    for (final row in await protocol.CardTag.db.find(db)) row.cardId.uuid,
    for (final row in await protocol.CardBurial.db.find(db)) row.cardId.uuid,
  };

  test("forgets a deleted card's rating, tag and burial written after it "
      'went, and says so', () async {
    final [deleted] = await cards(1);
    await gateway.deleteCards({deleted});
    await named([deleted]);

    expect(await forgetRowsOfDeletedCards(db, writes), isTrue);

    expect(await namedCards(), isEmpty);
  });

  test("keeps what names a card still there, or one that hasn't arrived "
      'yet, and says nothing was forgotten', () async {
    final [kept] = await cards(1);
    final notArrived = const protocol.Uuid().v7();
    await named([kept, notArrived]);

    expect(await forgetRowsOfDeletedCards(db, writes), isFalse);

    expect(await namedCards(), {kept, notArrived});
  });

  test('forgets only what names the deleted card among others', () async {
    final [deleted, kept] = await cards(2);
    await gateway.deleteCards({deleted});
    await named([deleted, kept]);

    await forgetRowsOfDeletedCards(db, writes);

    expect(await namedCards(), {kept});
    expect(await forgetRowsOfDeletedCards(db, writes), isFalse);
  });

  group('syncForgettingDeletedCards', () {
    OfflineSyncReceivedMerge received(Set<String> tables) =>
        OfflineSyncReceivedMerge(
          syncingUserId: person,
          spaceUuid: person,
          peerNodeId: person,
          syncedHlc: Hlc.zero(person),
          batchHlc: Hlc.zero(person),
          affectedTables: tables,
        );

    Future<(int rounds, int forgets, int heard)> run(
      Set<String> tables, {
      required bool forgot,
    }) async {
      var rounds = 0;
      var forgets = 0;
      var heard = 0;
      await syncForgettingDeletedCards(
        (onMergeSuccess) async {
          rounds++;
          onMergeSuccess(received(tables));
        },
        () async {
          forgets++;
          return forgot;
        },
        (_) => heard++,
      );
      return (rounds, forgets, heard);
    }

    test('syncs again to send what it forgot after a merge of cards or '
        'ratings', () async {
      expect(await run({'card'}, forgot: true), (2, 1, 2));
      expect(await run({'review_log'}, forgot: true), (2, 1, 2));
    });

    test('syncs once when nothing was forgotten', () async {
      expect(await run({'card_tag'}, forgot: false), (1, 1, 1));
    });

    test('looks for nothing after a merge of other tables', () async {
      expect(await run({'note'}, forgot: true), (1, 0, 1));
    });
  });
}
