import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_content/halkyone_content.dart' show SpaceWrites;
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// halkyone_content's [SpaceWrites] on a device's own database (ADR 0084,
/// Q6), tested here, where a client has synced tables: a write goes in the
/// space it names, rows are found in the spaces they are in, and a write of
/// rows in several spaces is one commit. Over a local database without a
/// server, the shared spaces written into it as a sync would bring them.
void main() {
  final person = const protocol.Uuid().v7obj();
  final shared = const protocol.Uuid().v7obj();
  final viewed = const protocol.Uuid().v7obj();
  final foreign = const protocol.Uuid().v7obj();
  final payload = ByteData(1);
  late OfflineSyncDatabaseSession db;
  late SpaceWrites writes;

  /// A studyset of [space] as a sync brings it, the person a member as
  /// [role] where it is given.
  Future<protocol.Studyset> brought(
    protocol.UuidValue space, {
    OfflineSyncSpaceRole? role,
  }) async {
    final studyset = await db.db.transactionForUser(
      space,
      (t) => protocol.Studyset.db.insertRow(
        db,
        protocol.Studyset(payload: payload),
        transaction: t,
      ),
    );
    if (role != null) {
      final row = await OfflineSyncSpace.db.findFirstRow(
        db,
        where: (t) => t.uuidSpaceId.equals(space),
      );
      await OfflineSyncSpaceMember.db.insertRow(
        db,
        OfflineSyncSpaceMember(spaceId: row!.id!, userUuid: person, role: role),
      );
    }
    return studyset;
  }

  Future<protocol.Studyset?> read(protocol.Studyset studyset) =>
      protocol.Studyset.db.findById(db, studyset.id!);

  setUp(() async {
    final folder = await Directory.systemTemp.createTemp('space_writes');
    addTearDown(() => folder.delete(recursive: true));
    db = await protocol.Client(
      'http://127.0.0.1:9/',
    ).createSyncSession('${folder.path}/sync.sqlite', persistentUserId: person);
    addTearDown(db.close);
    writes = SpaceWrites(db, person);
  });

  test("a new row goes in the space named, and in the person's own for "
      'none', () async {
    await brought(shared, role: OfflineSyncSpaceRole.readWrite);
    final inShared = await writes.inSpace(
      shared.uuid,
      (t) => protocol.Studyset.db.insertRow(
        db,
        protocol.Studyset(payload: payload),
        transaction: t,
      ),
    );
    final own = await writes.inSpace(
      null,
      (t) => protocol.Studyset.db.insertRow(
        db,
        protocol.Studyset(payload: payload),
        transaction: t,
      ),
    );

    expect(
      await writes.spacesOf(protocol.Studyset.t, [inShared.id!, own.id!]),
      {
        shared.uuid: {inShared.id},
        null: {own.id},
      },
    );
  });

  test('rows are found in the spaces they are in; rows not stored are left '
      'out', () async {
    final a = await brought(shared, role: OfflineSyncSpaceRole.readWrite);
    final b = await brought(shared);
    final own = await protocol.Studyset.db.insertRow(
      db,
      protocol.Studyset(payload: payload),
    );

    expect(
      await writes.spacesOf(protocol.Studyset.t, [
        a.id!,
        b.id!,
        own.id!,
        const protocol.Uuid().v7obj(),
      ]),
      {
        shared.uuid: {a.id, b.id},
        null: {own.id},
      },
    );
    expect(await writes.spacesOf(protocol.Studyset.t, const []), isEmpty);
  });

  test('a shared row changes and goes in its own space', () async {
    final studyset = await brought(
      shared,
      role: OfflineSyncSpaceRole.readWrite,
    );
    await writes.forRows(
      protocol.Studyset.t,
      [studyset.id!],
      (t, ids) => protocol.Studyset.db.updateRow(
        db,
        studyset.copyWith(payload: ByteData(2)),
        columns: (c) => [c.payload],
        transaction: t,
      ),
    );
    expect((await read(studyset))!.payload.lengthInBytes, 2);

    await writes.forRows(
      protocol.Studyset.t,
      [studyset.id!],
      (t, ids) => protocol.Studyset.db.deleteWhere(
        db,
        where: (c) => c.id.inSet(ids),
        transaction: t,
      ),
    );
    expect(await read(studyset), isNull);
  });

  test('rows in several spaces are written in one commit, each in its '
      'space with its own rows', () async {
    final inShared = await brought(
      shared,
      role: OfflineSyncSpaceRole.readWrite,
    );
    final own = await protocol.Studyset.db.insertRow(
      db,
      protocol.Studyset(payload: payload),
    );
    final seen = <Set<protocol.UuidValue>>[];

    await writes.forRows(protocol.Studyset.t, [inShared.id!, own.id!], (
      t,
      ids,
    ) async {
      seen.add(ids);
      await protocol.Studyset.db.deleteWhere(
        db,
        where: (c) => c.id.inSet(ids),
        transaction: t,
      );
    });

    expect(
      seen,
      unorderedEquals([
        {inShared.id},
        {own.id},
      ]),
    );
    expect(await read(inShared), isNull);
    expect(await read(own), isNull);
  });

  test('a commit of several spaces that fails in one writes in none', () async {
    final inShared = await brought(
      shared,
      role: OfflineSyncSpaceRole.readWrite,
    );
    final own = await protocol.Studyset.db.insertRow(
      db,
      protocol.Studyset(payload: payload),
    );

    await expectLater(
      writes.forRows(protocol.Studyset.t, [inShared.id!, own.id!], (
        t,
        ids,
      ) async {
        await protocol.Studyset.db.deleteWhere(
          db,
          where: (c) => c.id.inSet(ids),
          transaction: t,
        );
        if (ids.contains(own.id)) {
          throw StateError('failed');
        }
      }),
      throwsStateError,
    );

    expect(await read(inShared), isNotNull);
    expect(await read(own), isNotNull);
  });

  test("new rows go where the app puts them, each space's in one "
      'commit', () async {
    await brought(shared, role: OfflineSyncSpaceRole.readWrite);
    final first = protocol.Studyset(
      id: const protocol.Uuid().v7obj(),
      payload: payload,
    );
    final second = protocol.Studyset(
      id: const protocol.Uuid().v7obj(),
      payload: payload,
    );
    final own = protocol.Studyset(
      id: const protocol.Uuid().v7obj(),
      payload: payload,
    );
    final placed = SpaceWrites(
      db,
      person,
      placeOf: (row) async => row == own ? null : shared.uuid,
    );
    final seen = <List<Object>>[];

    await placed.forNew(
      first,
      (t) => protocol.Studyset.db.insertRow(db, first, transaction: t),
    );
    await placed.forNewRows([second, own], (t, rows) async {
      seen.add(rows);
      await protocol.Studyset.db.insert(db, rows, transaction: t);
    });

    expect(
      seen,
      unorderedEquals([
        [second],
        [own],
      ]),
    );
    expect(
      await writes.spacesOf(protocol.Studyset.t, [
        first.id!,
        second.id!,
        own.id!,
      ]),
      {
        shared.uuid: {first.id, second.id},
        null: {own.id},
      },
    );
  });

  test('a new row put in a space the person only views is refused', () async {
    await brought(viewed, role: OfflineSyncSpaceRole.readOnly);
    final placed = SpaceWrites(
      db,
      person,
      placeOf: (row) async => viewed.uuid,
    );
    final studyset = protocol.Studyset(payload: payload);

    await expectLater(
      placed.forNew(
        studyset,
        (t) => protocol.Studyset.db.insertRow(db, studyset, transaction: t),
      ),
      throwsA(isA<OfflineSyncSpaceRoleException>()),
    );
    expect(await protocol.Studyset.db.find(db), hasLength(1));
  });

  test("what belongs to a stored row is written in that row's space; beside "
      'a row not stored, nothing is', () async {
    final studyset = await brought(
      shared,
      role: OfflineSyncSpaceRole.readWrite,
    );
    final card = await writes.inSpaceOf(
      protocol.Studyset.t,
      studyset.id!,
      (t) => protocol.Card.db.insertRow(
        db,
        protocol.Card(studysetId: studyset.id!, position: 'a0'),
        transaction: t,
      ),
    );
    expect(await writes.spacesOf(protocol.Card.t, [card.id!]), {
      shared.uuid: {card.id},
    });

    await expectLater(
      writes.inSpaceOf(
        protocol.Studyset.t,
        const protocol.Uuid().v7obj(),
        (t) => protocol.Card.db.insertRow(
          db,
          protocol.Card(studysetId: studyset.id!, position: 'a1'),
          transaction: t,
        ),
      ),
      throwsStateError,
    );
    expect(
      [for (final row in await protocol.Card.db.find(db)) row.id],
      [
        card.id,
      ],
    );
  });

  test('a write in a space the person only views is refused, and changes '
      'nothing', () async {
    final studyset = await brought(viewed, role: OfflineSyncSpaceRole.readOnly);

    await expectLater(
      writes.forRows(
        protocol.Studyset.t,
        [studyset.id!],
        (t, ids) => protocol.Studyset.db.deleteWhere(
          db,
          where: (c) => c.id.inSet(ids),
          transaction: t,
        ),
      ),
      throwsA(isA<OfflineSyncSpaceRoleException>()),
    );
    expect(await read(studyset), isNotNull);
  });

  test('a write in a space the person is no member of is refused', () async {
    await expectLater(
      writes.inSpace(
        foreign.uuid,
        (t) => protocol.Studyset.db.insertRow(
          db,
          protocol.Studyset(payload: payload),
          transaction: t,
        ),
      ),
      throwsA(isA<Exception>()),
    );
    expect(await protocol.Studyset.db.find(db), isEmpty);
  });
}
