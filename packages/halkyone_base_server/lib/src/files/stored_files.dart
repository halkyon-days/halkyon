import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:halkyone_base_server/src/files/file_limits.dart';
import 'package:halkyone_base_server/src/files/file_store.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:serverpod/protocol.dart' show CloudStorageEntry;
import 'package:serverpod/serverpod.dart';

/// People's files (Halkyon's ADR 0043, from Halkyon's ADR 0004, rule
/// 5): what the module's `files` endpoint does, and a host's own endpoint
/// may (Learn's `asset`, kept for its released apps, D7).
///
/// Uploading goes into the caller's own space, by the file's hash, before or
/// after the row naming it syncs: the server asks for the file only when it
/// lacks it, and keeps it only when its content has that hash and the host
/// accepts it ([FileStore.accepts]). Downloading goes by the host's row
/// ([FileStore.fileOfRow]); any other asks as if the file weren't there.
/// Files no live row names any more are pruned (`pruneUnreferencedFiles`).

/// How to upload the caller's file with [sha256] (lowercase hex) of
/// [byteSize] bytes, [encrypted] where it is sealed (ADR 0019), which may be
/// larger by [FileStore.encryptionOverhead]; null when the server has it
/// already. Throws a [FileLimitExceededException] when it doesn't fit (see
/// `FileLimits`).
Future<String?> startFileUpload(
  Session session,
  String sha256,
  int byteSize, {
  bool encrypted = false,
}) async {
  final store = fileStoreOf(session);
  _checkHash(sha256);
  final most = store.maxBytes + (encrypted ? FileStore.encryptionOverhead : 0);
  if (byteSize <= 0 || byteSize > most) {
    throw ArgumentError.value(byteSize, 'byteSize', 'is out of range');
  }
  final space = _caller(session);
  final path = storedFilePath(space, sha256);
  if (await session.storage.fileExists(storageId: fileStorage, path: path)) {
    // The file is claimed anew, so pruning leaves it alone for a while even
    // if the row that claims it hasn't synced yet.
    // UPDATE "serverpod_cloud_storage" SET "addedTime" = $1
    //   WHERE "storageId" = 'private' AND "path" = $2
    await CloudStorageEntry.db.updateWhere(
      session,
      columnValues: (t) => [t.addedTime(clock.now().toUtc())],
      where: (t) => t.storageId.equals(fileStorage) & t.path.equals(path),
    );
    return null;
  }
  checkRoom(await roomOf(session, space), byteSize);
  return await session.storage.createUploadDescription(
    storageId: fileStorage,
    path: path,
    options: UploadOptions(contentLength: byteSize, maxFileSize: most),
  );
}

/// Completes the upload of the caller's file with [sha256]; whether it is
/// stored now. A file whose content has another hash is deleted, and so is
/// one the host doesn't accept, and one that no longer fits, with a
/// [FileLimitExceededException]. An [encrypted] file (ADR 0019) can't be
/// looked into: it must start as a sealed file does (`HLKF`, version 1), or
/// it is deleted, and its size alone counts, as the quotas' sizes do.
Future<bool> finishFileUpload(
  Session session,
  String sha256, {
  bool encrypted = false,
}) async {
  final store = fileStoreOf(session);
  _checkHash(sha256);
  final path = storedFilePath(_caller(session), sha256);
  if (!await session.storage.verifyUpload(
    storageId: fileStorage,
    path: path,
  )) {
    return false;
  }
  final bytes = await session.storage.retrieveFile(
    storageId: fileStorage,
    path: path,
  );
  if (_hashOf(bytes) != sha256 ||
      (encrypted && !_isSealed(bytes)) ||
      bytes.lengthInBytes > store.maxBytes + FileStore.encryptionOverhead ||
      (!encrypted && bytes.lengthInBytes > store.maxBytes) ||
      !store.accepts(bytes, encrypted: encrypted)) {
    await session.storage.deleteFile(storageId: fileStorage, path: path);
    return false;
  }
  // Checked again now that it is stored: uploads started side by side each
  // fitted on their own.
  try {
    checkRoom(await roomOf(session, _caller(session), finishedOnly: true), 0);
  } on FileLimitExceededException {
    await session.storage.deleteFile(storageId: fileStorage, path: path);
    rethrow;
  }
  return true;
}

/// How much room the caller's files take, and may take.
Future<FileUsage> fileUsageOf(Session session) async {
  fileStoreOf(session);
  final room = await roomOf(session, _caller(session));
  return FileUsage(usedBytes: room.used, limitBytes: effectiveLimit(room));
}

/// The file the host's row [rowId] names. Throws a
/// [StoredFileNotFoundException] when the caller may not read that row, it
/// names no file, or its file isn't uploaded yet.
Future<ByteData> downloadFile(Session session, UuidValue rowId) async {
  final file = await fileStoreOf(session).fileOfRow(session, rowId);
  if (file == null || !_isHash(file.sha256)) {
    throw StoredFileNotFoundException(what: 'file');
  }
  try {
    return await session.storage.retrieveFile(
      storageId: fileStorage,
      path: storedFilePath(file.space, file.sha256),
    );
  } on CloudStorageFileNotFoundException {
    throw StoredFileNotFoundException(what: 'file');
  }
}

/// The host's file store; a host without one offers no files, and an app
/// asking anyway is refused.
FileStore fileStoreOf(Session session) =>
    HalkyonBase.of(session.serverpod).files ??
    (throw StateError('This server keeps no files.'));

UuidValue _caller(Session session) =>
    UuidValue.withValidation(session.authenticated!.userIdentifier);

bool _isHash(String value) => RegExp(r'^[0-9a-f]{64}$').hasMatch(value);

void _checkHash(String sha256) {
  if (!_isHash(sha256)) {
    throw ArgumentError.value(sha256, 'sha256', 'is no SHA-256 in hex');
  }
}

/// Whether [bytes] are a sealed file's (ADR 0019): they start as the apps
/// seal every file, `HLKF` and its format's version, 1. What follows can't
/// be looked into, but a readable file said to be sealed can't skip the
/// host's checks unnoticed.
bool _isSealed(ByteData bytes) {
  const magic = 'HLKF';
  return bytes.lengthInBytes > magic.length + 1 &&
      String.fromCharCodes(Uint8List.sublistView(bytes, 0, magic.length)) ==
          magic &&
      bytes.getUint8(magic.length) == 1;
}

String _hashOf(ByteData bytes) =>
    sha256.convert(Uint8List.sublistView(bytes)).toString();
