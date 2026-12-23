import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/auth/halkyon_base.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_sync_server/halkyone_sync_server.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';
import 'package:test/test.dart';

import '../support/auth_fixtures.dart';
import '../test_tools/serverpod_test_tools.dart';

/// Learn's shared spaces on the sync engine (ADR 0044, D15): the module's
/// roles become the engine's grants, and an Owner who goes hands the space
/// on in the engine too.
void main() {
  withServerpod('Shared spaces on the sync engine', (
    sessionBuilder,
    endpoints,
  ) {
    late Session session;
    late OfflineSyncSpaces engine;
    late UuidValue alice;
    late UuidValue bob;
    final grants = SyncSpaceGrants();

    setUp(() {
      Serverpod.instance.initializeOfflineSync(syncTables: syncTables);
      useHalkyonBase(sessionBuilder);
      session = sessionBuilder.build();
      engine = OfflineSyncSpaces(session);
      alice = const Uuid().v7obj();
      bob = const Uuid().v7obj();
    });

    Future<T> inTransaction<T>(
      Future<T> Function(Transaction transaction) run,
    ) => session.db.transaction(run);

    test('Learn hands the engine to the module', () {
      expect(halkyonBase().spaces, isA<SyncSpaceGrants>());
    });

    test('an Owner and an Editor write, a Viewer reads, someone removed '
        'has nothing, and a space deleted is gone', () async {
      final space = await inTransaction(
        (t) => grants.create(session, owner: alice, transaction: t),
      );
      expect(
        await engine.roleOf(user: alice, space: space),
        OfflineSyncSpaceRole.readWrite,
      );

      await inTransaction(
        (t) => grants.grant(session, space, bob, writes: false, transaction: t),
      );
      expect(
        await engine.roleOf(user: bob, space: space),
        OfflineSyncSpaceRole.readOnly,
      );
      await inTransaction(
        (t) => grants.grant(session, space, bob, writes: true, transaction: t),
      );
      expect(
        await engine.roleOf(user: bob, space: space),
        OfflineSyncSpaceRole.readWrite,
      );
      await inTransaction(
        (t) => grants.revoke(session, space, bob, transaction: t),
      );
      expect(await engine.roleOf(user: bob, space: space), isNull);

      await inTransaction(
        (t) => grants.delete(session, space, transaction: t),
      );
      expect(
        await OfflineSyncSpace.db.count(
          session,
          where: (t) => t.uuidSpaceId.equals(space),
        ),
        0,
      );
    });

    test('an Owner deleted hands the space on in the engine, and their own '
        'space goes as before', () async {
      final space = await inTransaction(
        (t) => grants.create(session, owner: alice, transaction: t),
      );
      final now = DateTime.now().toUtc();
      await SharedSpace.db.insertRow(
        session,
        SharedSpace(id: space, kind: 'studyset', createdAt: now),
      );
      await SharedSpaceMember.db.insert(session, [
        SharedSpaceMember(
          sharedSpaceId: space,
          authUserId: alice,
          role: SharedSpaceRole.owner,
          joinedAt: now,
        ),
        SharedSpaceMember(
          sharedSpaceId: space,
          authUserId: bob,
          role: SharedSpaceRole.viewer,
          joinedAt: now.add(const Duration(seconds: 1)),
        ),
      ]);
      await inTransaction(
        (t) => grants.grant(session, space, bob, writes: false, transaction: t),
      );

      await deletePerson(session, alice);

      expect(await engine.members(space), {
        bob: OfflineSyncSpaceRole.readWrite,
      });
      expect(
        (await SharedSpaceMember.db.find(
          session,
        )).map((m) => (m.authUserId, m.role)),
        [(bob, SharedSpaceRole.owner)],
      );
    });
  });
}
