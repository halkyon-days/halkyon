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
import 'package:halkyone_halkyon_core/feature/practice/data/practice_gateway.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/sync_practice_gateway.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/sync_studyset_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// Practice on Serverpod (ADR 0082; ADR 0084, D15): environments and
/// scenarios rows of their studyset, their content revisions sealed with
/// its tree's key as a card's, written in its space. On the real gateway,
/// over a local database without a server.
void main() {
  final person = const protocol.Uuid().v7obj();
  final crypto = FakeAccountCrypto();
  final alice = crypto.keysNumbered(1);
  late OfflineSyncDatabaseSession db;
  late SyncService sync;
  late SpaceWrites writes;
  late Privacy privacy;
  late SyncPracticeGateway gateway;
  late SyncStudysetGateway studysets;

  setUp(() async {
    final folder = await Directory.systemTemp.createTemp('sync_practice');
    addTearDown(() => folder.delete(recursive: true));
    db = await protocol.Client(
      'http://127.0.0.1:9/',
    ).createSyncSession('${folder.path}/sync.sqlite', persistentUserId: person);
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
    privacy = Privacy(db, keys, writes);
    addTearDown(() async {
      await privacy.dispose();
      await keys.dispose();
    });
    gateway = SyncPracticeGateway(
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

  String text(ByteData payload) =>
      utf8.decode(payload.buffer.asUint8List(payload.offsetInBytes));

  ByteData scenario(String title) =>
      json({'schemaVersion': 1, 'title': title, 'task': 'Fix it'});

  Future<String> studyset() => studysets.insert(
    json({'schemaVersion': 1, 'title': 'Git'}),
    DateTime.utc(2026, 12, 21),
  );

  Future<List<protocol.PracticeItemRevision>> stored(String itemId) =>
      protocol.PracticeItemRevision.db.find(
        db,
        where: (t) =>
            t.itemId.equals(protocol.UuidValue.withValidation(itemId)),
      );

  test('an environment and its scenario are kept with their first '
      'revisions, sealed in a private studyset and read back open', () async {
    final git = await studyset();
    final machine = await gateway.insert(
      PracticeKind.environment,
      studysetId: git,
      position: 'a0',
      payload: json({'schemaVersion': 1, 'title': 'Ubuntu'}),
    );
    final rebase = await gateway.insert(
      PracticeKind.scenario,
      studysetId: git,
      position: 'a0',
      environmentId: machine.id,
      payload: scenario('A rebase gone wrong'),
    );

    expect(await gateway.itemsOf(PracticeKind.environment, git), [
      (id: machine.id, studysetId: git, position: 'a0', environmentId: null),
    ]);
    expect(await gateway.allItems(PracticeKind.scenario), [
      (
        id: rebase.id,
        studysetId: git,
        position: 'a0',
        environmentId: machine.id,
      ),
    ]);
    expect((await stored(rebase.id)).single.keyId, isNotNull);
    final [revision] = await gateway.revisionsOf(PracticeKind.scenario, {
      rebase.id,
    });
    expect(revision.id, rebase.revisionId);
    expect(revision.itemId, rebase.id);
    expect(revision.parents, isEmpty);
    expect(text(revision.payload), contains('A rebase gone wrong'));
    expect(revision.writtenAt, isNotNull);
  });

  test('a revision replaces its parents; a position changes alone', () async {
    final git = await studyset();
    final rebase = await gateway.insert(
      PracticeKind.scenario,
      studysetId: git,
      position: 'a0',
      payload: scenario('First'),
    );

    final second = await gateway.insertRevision(
      PracticeKind.scenario,
      id: rebase.id,
      parents: {rebase.revisionId},
      payload: scenario('Second'),
    );
    await gateway.updatePosition(PracticeKind.scenario, rebase.id, 'b0');

    final revisions = await gateway.revisionsOf(PracticeKind.scenario, {
      rebase.id,
    });
    expect(
      {for (final r in revisions) r.id: r.parents},
      {
        rebase.revisionId: <String>{},
        second: {rebase.revisionId},
      },
    );
    expect(
      (await gateway.itemsOf(PracticeKind.scenario, git)).single.position,
      'b0',
    );
    expect(
      await stored(rebase.id),
      everyElement(
        isA<protocol.PracticeItemRevision>().having(
          (r) => r.keyId,
          'keyId',
          isNotNull,
        ),
      ),
    );
  });

  test('blanking blanks every revision; deleting a scenario takes its '
      'revisions and its reviews, and nothing of another', () async {
    final git = await studyset();
    final rebase = await gateway.insert(
      PracticeKind.scenario,
      studysetId: git,
      position: 'a0',
      payload: scenario('Rebase'),
    );
    final merge = await gateway.insert(
      PracticeKind.scenario,
      studysetId: git,
      position: 'a1',
      payload: scenario('Merge'),
    );
    for (final id in [rebase.id, merge.id]) {
      await protocol.ReviewLog.db.insertRow(
        db,
        protocol.ReviewLog(
          cardId: protocol.UuidValue.withValidation(id),
          rating: 3,
          reviewedAt: DateTime.utc(2026, 12, 21),
          durationMs: 1000,
          mode: 'practice',
        ),
      );
    }

    await gateway.blankRevisions(PracticeKind.scenario, rebase.id);
    expect(
      [
        for (final r in await gateway.revisionsOf(PracticeKind.scenario, {
          rebase.id,
        }))
          r.payload.lengthInBytes,
      ],
      [0],
    );

    await gateway.delete(PracticeKind.scenario, rebase.id);
    expect(
      [for (final row in await gateway.allItems(PracticeKind.scenario)) row.id],
      [merge.id],
    );
    expect(await stored(rebase.id), isEmpty);
    expect(
      [
        for (final review in await protocol.ReviewLog.db.find(db))
          review.cardId.uuid,
      ],
      [merge.id],
    );
  });

  test('a studyset made readable opens its practice, and made private '
      'again seals it', () async {
    final git = await studyset();
    final rebase = await gateway.insert(
      PracticeKind.scenario,
      studysetId: git,
      position: 'a0',
      payload: scenario('Rebase'),
    );

    await studysets.setPrivate(git, private: false);
    expect((await stored(rebase.id)).single.keyId, isNull);
    await studysets.setPrivate(git, private: true);
    expect((await stored(rebase.id)).single.keyId, isNotNull);
    final [revision] = await gateway.revisionsOf(PracticeKind.scenario, {
      rebase.id,
    });
    expect(text(revision.payload), contains('Rebase'));
  });

  group('in a studyset shared with the person', () {
    /// A shared space's studyset as a sync brings it, the person a member
    /// as [role].
    Future<(protocol.UuidValue, String)> sharedStudyset(
      OfflineSyncSpaceRole role,
    ) async {
      final space = const protocol.Uuid().v7obj();
      final studyset = await db.db.transactionForUser(
        space,
        (t) => protocol.Studyset.db.insertRow(
          db,
          protocol.Studyset(payload: json({'schemaVersion': 1})),
          transaction: t,
        ),
      );
      final row = await OfflineSyncSpace.db.findFirstRow(
        db,
        where: (t) => t.uuidSpaceId.equals(space),
      );
      await OfflineSyncSpaceMember.db.insertRow(
        db,
        OfflineSyncSpaceMember(spaceId: row!.id!, userUuid: person, role: role),
      );
      return (space, studyset.id!.uuid);
    }

    test(
      'an Editor writes its items and their revisions in its space',
      () async {
        final (space, studyset) = await sharedStudyset(
          OfflineSyncSpaceRole.readWrite,
        );
        final rebase = await gateway.insert(
          PracticeKind.scenario,
          studysetId: studyset,
          position: 'a0',
          payload: scenario('Rebase'),
        );
        final second = await gateway.insertRevision(
          PracticeKind.scenario,
          id: rebase.id,
          parents: {rebase.revisionId},
          payload: scenario('Rebase again'),
        );

        expect(
          await writes.spacesOf(protocol.PracticeItem.t, [
            protocol.UuidValue.withValidation(rebase.id),
          ]),
          {
            space.uuid: {protocol.UuidValue.withValidation(rebase.id)},
          },
        );
        expect(
          await writes.spacesOf(protocol.PracticeItemRevision.t, [
            protocol.UuidValue.withValidation(rebase.revisionId),
            protocol.UuidValue.withValidation(second),
          ]),
          {
            space.uuid: {
              protocol.UuidValue.withValidation(rebase.revisionId),
              protocol.UuidValue.withValidation(second),
            },
          },
        );
      },
    );

    test(
      'a Viewer writes nothing there: refused, and nothing written',
      () async {
        final (_, studyset) = await sharedStudyset(
          OfflineSyncSpaceRole.readOnly,
        );

        await expectLater(
          gateway.insert(
            PracticeKind.scenario,
            studysetId: studyset,
            position: 'a0',
            payload: scenario('Rebase'),
          ),
          throwsA(anything),
        );
        expect(await protocol.PracticeItem.db.find(db), isEmpty);
        expect(await protocol.PracticeItemRevision.db.find(db), isEmpty);
      },
    );
  });

  test('an item of a studyset not kept here is refused before anything is '
      'written', () async {
    await expectLater(
      gateway.insert(
        PracticeKind.environment,
        studysetId: const protocol.Uuid().v7(),
        position: 'a0',
        payload: json({'schemaVersion': 1}),
      ),
      throwsA(anything),
    );
    expect(await protocol.PracticeItem.db.find(db), isEmpty);
  });
}
