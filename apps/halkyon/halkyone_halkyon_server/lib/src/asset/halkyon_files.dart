import 'dart:typed_data';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';

/// The largest readable file of any kind but a PDF, an image or a sound:
/// 20 MB. A larger one is checked to be a PDF once stored, and deleted
/// otherwise (ADR 0004, rule 5).
const maxOtherBytes = 20 * 1024 * 1024;

/// Learn's files in halkyone_base's store (Halkyon's ADR 0043, D6): the
/// `asset` rows name them, a file is read by the members of the space its
/// row is in, and a readable file over [maxOtherBytes] must be a PDF; up to
/// what the operator sets, `FILE_MAX_MB` (100 MB without, the module's
/// default since 2026-11-09, for the books of the old app's library; up to
/// 500 MB, ADR 0048's amendment of 23 Nov 2026, for large books). Read as
/// the server starts, which a wrong value stops.
final halkyonFiles = FileStore(
  fileOfRow: _fileOfAsset,
  liveHashes: _liveAssetHashes,
  accepts: _accepts,
  maxBytes: FileStore.maxBytesFromEnvironment(),
);

/// The file the asset row [assetId] names, where the caller may read its
/// space: its owner's, or one they were granted; null for a deleted row
/// (the sync engine hides tombstones) and any other.
Future<StoredFileRef?> _fileOfAsset(Session session, UuidValue assetId) async {
  // SELECT * FROM "asset" WHERE "id" = $1 (tombstones hidden)
  final asset = await Asset.db.findById(session, assetId);
  final spaceId = asset?.spaceId;
  // SELECT * FROM "offline_sync_spaces" WHERE "id" = $1
  final space = spaceId == null
      ? null
      : await OfflineSyncSpace.db.findById(session, spaceId);
  final caller = UuidValue.withValidation(
    session.authenticated!.userIdentifier,
  );
  if (asset == null ||
      space == null ||
      !(space.uuidSpaceId == caller ||
          await OfflineSyncSpaces(
                session,
              ).roleOf(user: caller, space: space.uuidSpaceId) !=
              null)) {
    return null;
  }
  return (space: space.uuidSpaceId, sha256: asset.sha256);
}

/// Which of [hashes] (every one, where null) the live asset rows of [space]
/// name.
Future<Set<String>> _liveAssetHashes(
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
  // SELECT "sha256" FROM "asset" WHERE "spaceId" = $1 [AND "sha256" IN …]
  // (tombstones hidden)
  return {
    for (final asset in await Asset.db.find(
      session,
      where: (t) => hashes == null
          ? t.spaceId.equals(spaceId)
          : t.spaceId.equals(spaceId) & t.sha256.inSet(hashes),
    ))
      asset.sha256,
  };
}

/// A sealed file can't be looked into, and the module checked its header;
/// a readable one over [maxOtherBytes] must be a PDF.
bool _accepts(ByteData bytes, {required bool encrypted}) =>
    encrypted || bytes.lengthInBytes <= maxOtherBytes || _isPdf(bytes);

/// Whether [bytes] are a PDF's: they start as every PDF does.
bool _isPdf(ByteData bytes) {
  const signature = '%PDF-';
  return bytes.lengthInBytes >= signature.length &&
      String.fromCharCodes(
            Uint8List.sublistView(bytes, 0, signature.length),
          ) ==
          signature;
}
