import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart' show SpaceWrites;
import 'package:halkyone_myrmex_client/halkyone_myrmex_client.dart' as protocol;
import 'package:halkyone_myrmex_flutter/src/core/sealed/space_router.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sync_row_space_lookup.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// Which space each row is in on the device's own database (ADR 0052, D15,
/// D16): a new row placed by its repository is stored in that space by the
/// engine, the rest in the person's own; and the lookup reads back where
/// each is stored. Over a local database without a server, the shared space
/// written into it as a sync would bring it.
void main() {
  final person = const protocol.Uuid().v7obj();
  final space = const protocol.Uuid().v7obj();
  final payload = ByteData(1);
  late OfflineSyncDatabaseSession db;
  late SyncRowSpaceLookup lookup;
  late SpaceRouter router;
  late SpaceWrites writes;

  setUp(() async {
    final folder = await Directory.systemTemp.createTemp('row_space_lookup');
    addTearDown(() => folder.delete(recursive: true));
    db = await protocol.Client(
      'http://127.0.0.1:9/',
    ).createSyncSession('${folder.path}/sync.sqlite', persistentUserId: person);
    // Closed before its folder goes: a suite of such tests runs out of open
    // files, and Windows deletes no file still open.
    addTearDown(db.close);
    lookup = SyncRowSpaceLookup(db, person.uuid);
    router = SpaceRouter(lookup, person: person.uuid);
    writes = SpaceWrites(
      db,
      person,
      placeOf: (row) async => placedSpaceOf(router, row)?.uuid,
    );

    // The space as a sync brings it: a project of it, and the person a
    // member who writes.
    await db.db.transactionForUser(
      space,
      (t) => protocol.Project.db.insertRow(
        db,
        protocol.Project(payload: payload),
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

  /// [row] inserted where the router places it, as the gateways insert
  /// (ADR 0084, Q6).
  Future<void> insert(Object row) => writes.forNew(
    row,
    (t) => switch (row) {
      final protocol.Project row => protocol.Project.db.insertRow(
        db,
        row,
        transaction: t,
      ),
      final protocol.Section row => protocol.Section.db.insertRow(
        db,
        row,
        transaction: t,
      ),
      final protocol.Task row => protocol.Task.db.insertRow(
        db,
        row,
        transaction: t,
      ),
      final protocol.TaskComment row => protocol.TaskComment.db.insertRow(
        db,
        row,
        transaction: t,
      ),
      final protocol.Attachment row => protocol.Attachment.db.insertRow(
        db,
        row,
        transaction: t,
      ),
      _ => throw ArgumentError.value(row, 'row'),
    },
  );

  test('the shared spaces are those the person is a member of', () async {
    expect(await lookup.sharedSpaces(), {space.uuid});
  });

  test('a row of each table placed in a shared space is stored there, and '
      'read back from there', () async {
    final ids = {
      'project': const protocol.Uuid().v7obj(),
      'section': const protocol.Uuid().v7obj(),
      'task': const protocol.Uuid().v7obj(),
      'task_comment': const protocol.Uuid().v7obj(),
      'attachment': const protocol.Uuid().v7obj(),
    };
    for (final id in ids.values) {
      router.place(id.uuid, space.uuid);
    }
    await insert(protocol.Project(id: ids['project'], payload: payload));
    await insert(protocol.Section(id: ids['section'], payload: payload));
    await insert(protocol.Task(id: ids['task'], payload: payload));
    await insert(
      protocol.TaskComment(id: ids['task_comment'], payload: payload),
    );
    await insert(
      protocol.Attachment(
        id: ids['attachment'],
        sha256: '0' * 64,
        payload: payload,
      ),
    );

    for (final MapEntry(key: table, value: id) in ids.entries) {
      expect(await lookup.storedIn(table, id.uuid), space.uuid, reason: table);
      // A router that never placed it reads it from the database.
      expect(
        await SpaceRouter(lookup, person: person.uuid).of(table, id.uuid),
        space.uuid,
        reason: table,
      );
    }
  });

  test('the projects in shared spaces are read together, by their IDs, the '
      "person's own left out", () async {
    final placed = const protocol.Uuid().v7obj();
    router.place(placed.uuid, space.uuid);
    await insert(protocol.Project(id: placed, payload: payload));
    await insert(
      protocol.Project(id: const protocol.Uuid().v7obj(), payload: payload),
    );

    final shared = await lookup.sharedProjects();
    // The one the space came with, and the one placed there.
    expect(shared, hasLength(2));
    expect(shared[placed.uuid], space.uuid);
    expect(shared.values.toSet(), {space.uuid});
  });

  test("a row nobody placed is stored in the person's own space", () async {
    final own = protocol.Task(
      id: const protocol.Uuid().v7obj(),
      payload: payload,
    );
    await insert(own);

    expect(await lookup.storedIn('task', own.id!.uuid), person.uuid);
    expect(await router.of('task', own.id!.uuid), isNull);
  });

  test('a place is taken once: the next row with nothing placed is the '
      "person's own", () async {
    final id = const protocol.Uuid().v7obj();
    router.place(id.uuid, space.uuid);
    await insert(protocol.Task(id: id, payload: payload));

    expect(
      placedSpaceOf(router, protocol.Task(id: id, payload: payload)),
      isNull,
    );
  });

  test("the person's own tables stay theirs, placed or not", () async {
    final label = const protocol.Uuid().v7obj();
    router.place(label.uuid, space.uuid);

    expect(
      placedSpaceOf(router, protocol.Label(id: label, payload: payload)),
      isNull,
    );
    expect(await lookup.storedIn('label', label.uuid), person.uuid);
  });

  test('a row not kept here is in no space', () async {
    expect(
      await lookup.storedIn('task', const protocol.Uuid().v7obj().uuid),
      isNull,
    );
  });
}
