import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// What offline sync 4.2.0 does with a device's writes and spaces, which
/// our writes in a shared space rely on (ADR 0084, Q6): held here, as
/// `sync_fork_test.dart` held the fork, so that a release changing it
/// fails here first. Over a local database without a server, the shared
/// space written into it as a sync would bring it.
void main() {
  final person = const protocol.Uuid().v7obj();
  final space = const protocol.Uuid().v7obj();
  final payload = ByteData(1);
  late OfflineSyncDatabaseSession db;
  late protocol.Studyset shared;

  setUp(() async {
    final folder = await Directory.systemTemp.createTemp('upstream_spaces');
    addTearDown(() => folder.delete(recursive: true));
    db = await protocol.Client(
      'http://127.0.0.1:9/',
    ).createSyncSession('${folder.path}/sync.sqlite', persistentUserId: person);
    addTearDown(db.close);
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
  });

  test(
    'a read sees the rows of every space the person is a member of',
    () async {
      final own = await protocol.Studyset.db.insertRow(
        db,
        protocol.Studyset(payload: payload),
      );
      expect(
        {for (final row in await protocol.Studyset.db.find(db)) row.id},
        {own.id, shared.id},
      );
    },
  );

  test('an update of a shared row outside a transaction fails, changing '
      'nothing', () async {
    await expectLater(
      protocol.Studyset.db.updateRow(
        db,
        shared.copyWith(payload: ByteData(2)),
        columns: (t) => [t.payload],
      ),
      // serverpod_database's DatabaseUnexpectedResultException
      throwsA(predicate((error) => '$error'.contains('no rows updated'))),
    );
    final after = await protocol.Studyset.db.findById(db, shared.id!);
    expect(after!.payload.lengthInBytes, 1);
  });

  test('a delete of a shared row outside a transaction deletes nothing, '
      'and says nothing', () async {
    await protocol.Studyset.db.deleteWhere(
      db,
      where: (t) => t.id.equals(shared.id),
    );
    expect(await protocol.Studyset.db.findById(db, shared.id!), isNotNull);
  });

  test('a write in the space by transactionForUser changes it; a read '
      "leaves the row's space out", () async {
    await db.db.transactionForUser(
      person,
      (t) => protocol.Studyset.db.updateRow(
        db,
        shared.copyWith(payload: ByteData(3)),
        columns: (t) => [t.payload],
        transaction: t,
      ),
      spaceId: space,
    );
    final after = await protocol.Studyset.db.findById(db, shared.id!);
    expect(after!.payload.lengthInBytes, 3);
    expect(after.spaceId, isNull);
  });
}
