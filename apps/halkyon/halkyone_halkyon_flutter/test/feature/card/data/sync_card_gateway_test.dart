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
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/sync_card_gateway.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/sync_studyset_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// A studyset's cards deleted at once (Delete now, and the old copy of a
/// studyset shared): every revision blanked before any row goes (ADR 0002,
/// rule 2), then the cards with their revisions, reviews and tags, and
/// nothing of another studyset. On the real gateway, over a local database
/// without a server.
void main() {
  final person = const protocol.Uuid().v7obj();
  final crypto = FakeAccountCrypto();
  final alice = crypto.keysNumbered(1);
  late OfflineSyncDatabaseSession db;
  late SyncService sync;
  late SyncCardGateway gateway;
  late SpaceWrites writes;
  late SyncStudysetGateway studysets;

  setUp(() async {
    final folder = await Directory.systemTemp.createTemp('sync_card_gateway');
    addTearDown(() => folder.delete(recursive: true));
    final client = protocol.Client('http://127.0.0.1:9/');
    db = await client.createSyncSession(
      '${folder.path}/sync.sqlite',
      persistentUserId: person,
    );
    // Closed before its folder goes: a suite of such tests runs out of open
    // files, and Windows deletes no file still open.
    addTearDown(db.close);
    sync = SyncService(
      ({required onMerge}) async {},
      debounce: const Duration(days: 1),
    );
    addTearDown(sync.dispose);
    final ledger = PrivacyLedger(MemoryPrivacyLedgerStore());
    await ledger.open();
    final keys = ContentKeys(
      SyncContentKeyGateway(db, sync),
      FakeContentCipher(),
      () async => alice,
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

  ByteData card(String front) => json({
    'schemaVersion': 1,
    'type': 'basic',
    'front': front,
    'back': 'back',
  });

  protocol.UuidValue uuid(String id) => protocol.UuidValue.withValidation(id);

  /// Studysets with [counts] cards each, every card with a review and a
  /// tag, the first three with a second revision; their cards' ids by
  /// studyset.
  Future<List<List<String>>> library(List<int> counts) async {
    final tag = await protocol.Tag.db.insertRow(
      db,
      protocol.Tag(payload: json({'schemaVersion': 1, 'name': 'verbs'})),
    );
    return [
      for (final count in counts)
        await () async {
          final studyset = await studysets.insert(
            json({'schemaVersion': 1, 'title': 'Studyset'}),
            DateTime.utc(2026, 11, 17),
          );
          final ids = await gateway.insertCards(studyset, [
            for (var i = 0; i < count; i++)
              (position: 'a$i', payload: card('front $i')),
          ]);
          for (final id in ids.take(3)) {
            await gateway.insertRevision(
              cardId: id,
              parents: const {},
              payload: card('again'),
            );
          }
          await protocol.ReviewLog.db.insert(db, [
            for (final id in ids)
              protocol.ReviewLog(
                cardId: uuid(id),
                rating: 3,
                reviewedAt: DateTime.utc(2026, 11, 17),
                durationMs: 1000,
              ),
          ]);
          await protocol.CardTag.db.insert(db, [
            for (final id in ids)
              protocol.CardTag(cardId: uuid(id), tagId: tag.id!),
          ]);
          return ids;
        }(),
    ];
  }

  /// The payload sizes of the revisions of [cardIds] as stored, deleted
  /// rows too (the engine keeps them, hidden: Halkyon's ADR 0044, D14).
  Future<List<int>> storedPayloadSizes(List<String> cardIds) async {
    final hex = {
      for (final id in cardIds) id.replaceAll('-', '').toUpperCase(),
    };
    return [
      for (final row in await db.db.unsafeQuery(
        'SELECT hex("cardId"), length("payload") FROM "card_revision"',
      ))
        if (hex.contains(row[0])) row[1]! as int,
    ];
  }

  Future<int> visible(List<String> cardIds) async {
    final ids = <protocol.UuidValue>{for (final id in cardIds) uuid(id)};
    return await protocol.Card.db.count(db, where: (t) => t.id.inSet(ids)) +
        await protocol.CardRevision.db.count(
          db,
          where: (t) => t.cardId.inSet(ids),
        ) +
        await protocol.ReviewLog.db.count(
          db,
          where: (t) => t.cardId.inSet(ids),
        ) +
        await protocol.CardTag.db.count(db, where: (t) => t.cardId.inSet(ids));
  }

  test('stores a card under an id made before; stored again, the card that '
      'is there gets the revision', () async {
    final studyset = await studysets.insert(card('japanese'), DateTime(2026));
    final id = gateway.newCardId();
    for (final front in ['猫', '犬']) {
      expect(
        await gateway.insertCard(
          id: id,
          studysetId: studyset,
          position: 'a0',
          payload: card(front),
        ),
        id,
      );
    }

    expect((await gateway.cardsOf(studyset)).single.id, id);
    expect(await gateway.revisionsOf({id}), hasLength(2));
  });

  test('blanks every revision of the cards named, and of no other', () async {
    final [named, other] = await library([3, 2]);

    await gateway.blankRevisionsOf({...named});

    expect(await storedPayloadSizes(named), List.filled(6, 0));
    expect(await storedPayloadSizes(other), everyElement(greaterThan(0)));
    expect(await visible(named), 3 + 6 + 3 + 3, reason: 'none deleted yet');
  });

  test("deleting a studyset's cards blanks them, then deletes them with "
      'their revisions, reviews and tags, in more than one batch, and '
      "leaves another studyset's alone", () async {
    final [deleted, other] = await library([501, 2]);
    final studysetId = (await protocol.Card.db.findById(
      db,
      uuid(deleted.first),
    ))!.studysetId.uuid;
    final cards = CardRepository(gateway);
    addTearDown(cards.dispose);

    await cards.deleteAllOf(studysetId);

    expect(await visible(deleted), 0);
    final stored = await storedPayloadSizes(deleted);
    expect(stored, hasLength(501 + 3), reason: 'kept hidden by the engine');
    expect(stored, everyElement(0));
    expect(await visible(other), 2 + 4 + 2 + 2, reason: 'two revisions each');
    expect(await storedPayloadSizes(other), everyElement(greaterThan(0)));
    expect(await cards.cardsOf(studysetId), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 3)));

  group("a burial is the person's own (ADR 0084, D15)", () {
    test(
      'in their space, the latest counting, and taken away by Unbury',
      () async {
        final studyset = await studysets.insert(
          json({'schemaVersion': 1, 'title': 'Studyset'}),
          DateTime.utc(2026, 12, 21),
        );
        final id = await gateway.insertCard(
          studysetId: studyset,
          position: 'a0',
          payload: card('front'),
        );
        final first = DateTime.utc(2026, 12, 21, 8);
        final later = DateTime.utc(2026, 12, 21, 9);

        await gateway.updateBuriedAt(id, first);
        await gateway.updateBuriedAt(id, later);
        expect((await gateway.cardsOf(studyset)).single.buriedAt, later);
        final burials = await protocol.CardBurial.db.find(db);
        expect(burials, hasLength(1), reason: 'a burial replaces the last');
        expect(
          await writes.spacesOf(protocol.CardBurial.t, [burials.single.id!]),
          {
            null: {burials.single.id},
          },
        );

        await gateway.updateBuriedAt(id, null);
        expect((await gateway.cardsOf(studyset)).single.buriedAt, isNull);
        expect(await protocol.CardBurial.db.find(db), isEmpty);
      },
    );

    test('a card of a studyset the person only views is buried too, the '
        'card unchanged', () async {
      final viewed = const protocol.Uuid().v7obj();
      final (:studyset, :card) = await db.db.transactionForUser(viewed, (
        t,
      ) async {
        final studyset = await protocol.Studyset.db.insertRow(
          db,
          protocol.Studyset(payload: json({'schemaVersion': 1})),
          transaction: t,
        );
        final card = await protocol.Card.db.insertRow(
          db,
          protocol.Card(studysetId: studyset.id!, position: 'a0'),
          transaction: t,
        );
        return (studyset: studyset, card: card);
      });
      final space = await OfflineSyncSpace.db.findFirstRow(
        db,
        where: (t) => t.uuidSpaceId.equals(viewed),
      );
      await OfflineSyncSpaceMember.db.insertRow(
        db,
        OfflineSyncSpaceMember(
          spaceId: space!.id!,
          userUuid: person,
          role: OfflineSyncSpaceRole.readOnly,
        ),
      );
      final at = DateTime.utc(2026, 12, 21, 8);

      await gateway.updateBuriedAt(card.id!.uuid, at);

      expect(
        (await gateway.cardsOf(studyset.id!.uuid)).single.buriedAt,
        at,
      );
      expect(
        await writes.spacesOf(protocol.Card.t, [card.id!]),
        {
          viewed.uuid: {card.id},
        },
      );
    });

    test('deleting a card takes its burial with it', () async {
      final [ids] = await library([2]);
      await gateway.updateBuriedAt(ids.first, DateTime.utc(2026, 12, 21));

      await gateway.deleteCards({ids.first});

      expect(await protocol.CardBurial.db.find(db), isEmpty);
    });
  });
}
