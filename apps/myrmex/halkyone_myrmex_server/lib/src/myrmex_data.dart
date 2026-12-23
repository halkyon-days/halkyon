import 'package:halkyone_base_server/base.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';

/// What Myrmex deletes of a person who goes (ADR 0014): halkyone_base's
/// `deletePerson` runs it in its transaction, once their sessions ended (a
/// device with a valid session would upload everything again) and before
/// their identities and the person go. Their personal space goes with
/// everything in it: the foreign keys cascade into every synced table (their
/// keys, projects, sections, tasks, labels, filters, comments, settings and what
/// they keep of shared projects for themselves) and the
/// sync engine's bookkeeping.
Future<AfterDeletion?> deleteMyrmexData(
  Session session,
  UuidValue authUserId,
  Transaction transaction,
) async {
  // DELETE FROM "offline_sync_space_members" WHERE "userUuid" = $1
  await OfflineSyncSpaceMember.db.deleteWhere(
    session,
    where: (t) => t.userUuid.equals(authUserId),
    transaction: transaction,
  );
  // The personal space is keyed on the person's id.
  // DELETE FROM "offline_sync_spaces" WHERE "uuidSpaceId" = $1
  await OfflineSyncSpace.db.deleteWhere(
    session,
    where: (t) => t.uuidSpaceId.equals(authUserId),
    transaction: transaction,
  );
  return null;
}
