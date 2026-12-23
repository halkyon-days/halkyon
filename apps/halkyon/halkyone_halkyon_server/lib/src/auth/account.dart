import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/asset/asset_endpoint.dart';
import 'package:halkyone_halkyon_server/src/discussion/discussion_delete.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_halkyon_server/src/publish/release_repository.dart';
import 'package:serverpod/protocol.dart' show CloudStorageEntry;
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';

/// What Halkyon deletes of a person who goes (ADR 0014): halkyone_base's
/// `deletePerson` runs it in its transaction, in the order ADR 0001 (rule 6)
/// fixes, once their sessions ended (a device with a valid session would
/// re-upload everything) and before their identities and the person go.
/// Their personal space goes with all its content (the foreign keys cascade
/// into every synced table and the sync engine's bookkeeping) and its stored
/// files; what they wrote in discussions, their published
/// studysets, blocks and what they read; and
/// once the deletion holds, their releases' repositories: what learners
/// copied stays theirs (ADR 0005, rule 4). Their profile is halkyone_base's,
/// which deletes it after this (ADR 0016).
Future<AfterDeletion?> deleteHalkyonData(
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
  // Their space's files are stored outside the space's rows (ADR 0004,
  // rule 5), in the database as Serverpod keeps private files; files
  // moved to other storage (S3) need deleting there instead. Not read
  // back: the rows hold the files themselves, up to 500 MB of them.
  // DELETE FROM "serverpod_cloud_storage"
  //   WHERE "storageId" = 'private' AND "path" LIKE 'spaces/<id>/%'
  await CloudStorageEntry.db.deleteWhere(
    session,
    where: (t) =>
        t.storageId.equals(assetStorage) &
        t.path.like('${assetPath(authUserId, '')}%'),
    transaction: transaction,
    noReturn: true,
  );
  // What they wrote in discussions: for good, or kept without them for
  // others' replies under it (ADR 0013); what they read.
  await deleteDiscussionsOf(session, authUserId, transaction: transaction);
  // Their releases go with them, and the discussions on them.
  // DELETE FROM "published_studyset" WHERE "authUserId" = $1
  final published = await PublishedStudyset.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(authUserId),
    transaction: transaction,
  );
  // Whom they blocked and who blocked them, and what they read; what they
  // wrote goes with their space.
  // DELETE FROM "feedback_block" WHERE "authorId" = $1 OR "blockedId" = $1
  await FeedbackBlock.db.deleteWhere(
    session,
    where: (t) =>
        t.authorId.equals(authUserId) | t.blockedId.equals(authUserId),
    transaction: transaction,
  );
  // DELETE FROM "feedback_seen" WHERE "authUserId" = $1
  await FeedbackSeen.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(authUserId),
    transaction: transaction,
  );
  // Whether they chose to be counted, and the copies their device reported
  // (ADR 0019, D3).
  // DELETE FROM "counted_learner" WHERE "authUserId" = $1
  await CountedLearner.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(authUserId),
    transaction: transaction,
  );
  // DELETE FROM "learning_copy" WHERE "authUserId" = $1
  await LearningCopy.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(authUserId),
    transaction: transaction,
  );
  if (published.isEmpty) {
    return null;
  }
  return () async {
    for (final studyset in published) {
      await repositoryOf(studyset.publicId).delete();
    }
  };
}
