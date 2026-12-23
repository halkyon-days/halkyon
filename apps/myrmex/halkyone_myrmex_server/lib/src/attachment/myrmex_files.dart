import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_myrmex_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';

/// Todo's files in halkyone_base's store (Halkyon's ADR 0043, D6): the
/// `attachment` rows name them, a file is read by the members of the space
/// its row is in, and every file is sealed, as every row is (ADR 0033, D5);
/// up to 100 MB, the module's default (D3).
const myrmexFiles = FileStore(
  fileOfRow: _fileOfAttachment,
  liveHashes: _liveAttachmentHashes,
  accepts: FileStore.acceptsSealedOnly,
);

/// The file the attachment row [attachmentId] names, where the caller may
/// read its space: their own, or one they are a member of (ADR 0044); null
/// for a deleted row (the sync engine hides tombstones) and any other.
Future<StoredFileRef?> _fileOfAttachment(
  Session session,
  UuidValue attachmentId,
) async {
  // SELECT * FROM "attachment" WHERE "id" = $1 (tombstones hidden)
  final attachment = await Attachment.db.findById(session, attachmentId);
  final spaceId = attachment?.spaceId;
  // SELECT * FROM "offline_sync_spaces" WHERE "id" = $1
  final space = spaceId == null
      ? null
      : await OfflineSyncSpace.db.findById(session, spaceId);
  final caller = UuidValue.withValidation(
    session.authenticated!.userIdentifier,
  );
  if (attachment == null ||
      space == null ||
      !(space.uuidSpaceId == caller ||
          await OfflineSyncSpaces(
                session,
              ).roleOf(user: caller, space: space.uuidSpaceId) !=
              null)) {
    return null;
  }
  return (space: space.uuidSpaceId, sha256: attachment.sha256);
}

/// Which of [hashes] (every one, where null) the live attachment rows of
/// [space] name.
Future<Set<String>> _liveAttachmentHashes(
  Session session,
  UuidValue space,
  Set<String>? hashes,
) async {
  // SELECT "id" FROM "offline_sync_spaces" WHERE "uuidSpaceId" = $1
  final spaceId = (await OfflineSyncSpace.db.findFirstRow(
    session,
    where: (t) => t.uuidSpaceId.equals(space),
  ))?.id;
  if (spaceId == null) {
    return const {};
  }
  // SELECT * FROM "attachment" WHERE "spaceId" = $1 [AND "sha256" IN …]
  // (tombstones hidden)
  return {
    for (final attachment in await Attachment.db.find(
      session,
      where: (t) => hashes == null
          ? t.spaceId.equals(spaceId)
          : t.spaceId.equals(spaceId) & t.sha256.inSet(hashes),
    ))
      attachment.sha256,
  };
}
