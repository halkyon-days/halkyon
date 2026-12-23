import 'package:halkyone_base_server/base.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';

/// The sync engine's spaces as halkyone_base's shared spaces keep them in
/// step (ADR 0044, D15): an Owner's and an Editor's grant writes, a
/// Viewer's reads alone.
final class SyncSpaceGrants() implements SpaceGrants {
  @override
  Future<UuidValue> create(
    Session session, {
    required UuidValue owner,
    required Transaction transaction,
  }) => OfflineSyncSpaces(session).createFor(owner, transaction: transaction);

  @override
  Future<void> grant(
    Session session,
    UuidValue space,
    UuidValue person, {
    required bool writes,
    required Transaction transaction,
  }) => OfflineSyncSpaces(session).grant(
    space: space,
    user: person,
    role: writes
        ? OfflineSyncSpaceRole.readWrite
        : OfflineSyncSpaceRole.readOnly,
    transaction: transaction,
  );

  @override
  Future<void> revoke(
    Session session,
    UuidValue space,
    UuidValue person, {
    required Transaction transaction,
  }) =>
      OfflineSyncSpaces(session)
          .revoke(space: space, user: person, transaction: transaction);

  @override
  Future<void> delete(
    Session session,
    UuidValue space, {
    required Transaction transaction,
  }) async {
    // Every synced row of the space goes with it, as its tables' spaceId
    // cascades.
    // DELETE FROM "offline_sync_spaces" WHERE "uuidSpaceId" = $1
    await OfflineSyncSpace.db.deleteWhere(
      session,
      where: (t) => t.uuidSpaceId.equals(space),
      transaction: transaction,
    );
  }
}
