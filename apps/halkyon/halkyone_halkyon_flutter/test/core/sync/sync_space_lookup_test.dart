import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_content/halkyone_content.dart' show SpaceWrites;
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/sync/space_router.dart';
import 'package:halkyone_halkyon_core/core/sync/sync_space_lookup.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// The router on a device's own database (Halkyon's ADR 0044, D24): new
/// rows of a shared studyset go in its space, its rows change there, and
/// the person's own rows stay theirs. Over a local database without a
/// server, the shared space written into it as a sync would bring it.
void main() {
  final person = const protocol.Uuid().v7obj();
  final space = const protocol.Uuid().v7obj();
  final payload = ByteData(1);
  late OfflineSyncDatabaseSession db;
  late SpaceRouter router;
  late SpaceWrites writes;
  late protocol.Studyset shared;
  late protocol.Studyset own;

  setUp(() async {
    final folder = await Directory.systemTemp.createTemp('space_lookup');
    addTearDown(() => folder.delete(recursive: true));
    db = await protocol.Client(
      'http://127.0.0.1:9/',
    ).createSyncSession('${folder.path}/sync.sqlite', persistentUserId: person);
    // Closed before its folder goes: a suite of such tests runs out of open
    // files, and Windows deletes no file still open.
    addTearDown(db.close);
    router = SpaceRouter(SyncSpaceLookup(db, person.uuid));
    writes = SpaceWrites(db, person, placeOf: router.spaceOf);

    // The space as a sync brings it: its studyset, and the person a member
    // who writes.
    shared = await db.db.transactionForUser(
      space,
      (t) => protocol.Studyset.db.insertRow(
        db,
        protocol.Studyset(payload: payload),
        transaction: t,
      ),
    );
    final row = await OfflineSyncSpace.db.findFirstRow(
      db,
      where: (t) => t.uuidSpaceId.equals(space),
    );
    await OfflineSyncSpaceMember.db.insertRow(
      db,
      OfflineSyncSpaceMember(
        spaceId: row!.id!,
        userUuid: person,
        role: OfflineSyncSpaceRole.readWrite,
      ),
    );
    own = await protocol.Studyset.db.insertRow(
      db,
      protocol.Studyset(payload: payload),
    );
  });

  test('it finds the shared studysets and what belongs to them', () async {
    final lookup = SyncSpaceLookup(db, person.uuid);
    expect(await lookup.sharedStudysets(), {
      space.uuid: {shared.id!.uuid},
    });
  });

  test(
    'it tells the spaces the person only views from those they change',
    () async {
      final lookup = SyncSpaceLookup(db, person.uuid);
      expect(await lookup.readOnlySpaces(), isEmpty);

      final viewed = const protocol.Uuid().v7obj();
      await db.db.transactionForUser(
        viewed,
        (t) => protocol.Studyset.db.insertRow(
          db,
          protocol.Studyset(payload: payload),
          transaction: t,
        ),
      );
      final row = await OfflineSyncSpace.db.findFirstRow(
        db,
        where: (t) => t.uuidSpaceId.equals(viewed),
      );
      await OfflineSyncSpaceMember.db.insertRow(
        db,
        OfflineSyncSpaceMember(
          spaceId: row!.id!,
          userUuid: person,
          role: OfflineSyncSpaceRole.readOnly,
        ),
      );
      expect(await lookup.readOnlySpaces(), {viewed.uuid});
    },
  );

  test("a shared studyset's new card and its revision go in its space, the "
      "person's review of it in theirs", () async {
    // Inserted where the router places them, as the gateways insert
    // (ADR 0084, Q6).
    final card = protocol.Card(
      id: const protocol.Uuid().v7obj(),
      studysetId: shared.id!,
      position: 'a0',
    );
    await writes.forNew(
      card,
      (t) => protocol.Card.db.insertRow(db, card, transaction: t),
    );
    final revision = protocol.CardRevision(
      id: const protocol.Uuid().v7obj(),
      cardId: card.id!,
      authorId: person,
      parents: const [],
      payload: payload,
    );
    await writes.forNew(
      revision,
      (t) => protocol.CardRevision.db.insertRow(db, revision, transaction: t),
    );
    final review = protocol.ReviewLog(
      id: const protocol.Uuid().v7obj(),
      cardId: card.id!,
      rating: 3,
      reviewedAt: DateTime.utc(2026, 11, 11),
      durationMs: 1,
    );
    await writes.forNew(
      review,
      (t) => protocol.ReviewLog.db.insertRow(db, review, transaction: t),
    );

    expect(
      await protocol.Card.db.count(
            db,
            where: (t) => t.id.equals(card.id) & t.spaceEquals(space),
          ) ==
          1,
      isTrue,
    );
    expect(
      await protocol.CardRevision.db.count(
            db,
            where: (t) => t.id.equals(revision.id) & t.spaceEquals(space),
          ) ==
          1,
      isTrue,
    );
    expect(
      await protocol.ReviewLog.db.count(
            db,
            where: (t) => t.id.equals(review.id) & t.spaceEquals(space),
          ) ==
          1,
      isFalse,
    );
    expect(
      (await protocol.ReviewLog.db.findById(db, review.id!))?.cardId,
      card.id,
    );
  });

  test('the shared studyset changes in its space, and the own one stays '
      "the person's", () async {
    await writes.forRows(
      protocol.Studyset.t,
      [shared.id!],
      (t, _) => protocol.Studyset.db.updateRow(
        db,
        shared.copyWith(position: 'b0'),
        columns: (c) => [c.position],
        transaction: t,
      ),
    );
    final card = protocol.Card(
      id: const protocol.Uuid().v7obj(),
      studysetId: own.id!,
      position: 'a0',
    );
    await writes.forNew(
      card,
      (t) => protocol.Card.db.insertRow(db, card, transaction: t),
    );

    expect(
      (await protocol.Studyset.db.findById(db, shared.id!))?.position,
      'b0',
    );
    expect(
      await protocol.Studyset.db.count(
            db,
            where: (t) => t.id.equals(shared.id) & t.spaceEquals(space),
          ) ==
          1,
      isTrue,
    );
    expect(
      await protocol.Card.db.count(
            db,
            where: (t) => t.id.equals(card.id) & t.spaceEquals(space),
          ) ==
          1,
      isFalse,
    );
  });
}
