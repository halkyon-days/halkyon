import 'dart:typed_data';

import 'package:halkyone_base_server/base.dart' as base;
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

/// The files of people's content (ADR 0004, rule 5), kept by halkyone_base
/// since Halkyon's ADR 0043 (its `files` endpoint, Learn's rows named by
/// `halkyonFiles`). This endpoint stays for Learn's released apps alone (D7):
/// each call is the module's, its refusals and room in Learn's own models,
/// whose names are on the wire. Dropped once `minimumAppBuild` passes the
/// first build calling the module.
class AssetEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// The largest file Learn's released apps know of: a PDF of 100 MB. The
  /// module takes what the operator sets (`FILE_MAX_MB`).
  static const maxBytes = base.FileStore.defaultMaxBytes;

  /// What encrypting adds to a file at most (ADR 0019).
  static const encryptionOverhead = base.FileStore.encryptionOverhead;

  /// How to upload the caller's file with [sha256] of [byteSize] bytes,
  /// [encrypted] where a private studyset's; null when the server has it
  /// already. Throws a [FileLimitExceededException] when it doesn't fit.
  Future<String?> startUpload(
    Session session,
    String sha256,
    int byteSize, {
    bool? encrypted,
  }) => _inHalkyonTerms(
    () => base.startFileUpload(
      session,
      sha256,
      byteSize,
      encrypted: encrypted ?? false,
    ),
  );

  /// Completes the upload of the caller's file with [sha256]; whether it is
  /// stored now.
  Future<bool> finishUpload(
    Session session,
    String sha256, {
    bool? encrypted,
  }) => _inHalkyonTerms(
    () => base.finishFileUpload(
      session,
      sha256,
      encrypted: encrypted ?? false,
    ),
  );

  /// How much room the caller's files take, and may take.
  Future<FileUsage> usage(Session session) async {
    final usage = await base.fileUsageOf(session);
    return FileUsage(
      usedBytes: usage.usedBytes,
      limitBytes: usage.limitBytes,
    );
  }

  /// The file of the asset [assetId]. Throws a [NotFoundException] when the
  /// asset isn't in a space the caller may read, or its file isn't uploaded
  /// yet.
  Future<ByteData> download(Session session, UuidValue assetId) async {
    try {
      return await base.downloadFile(session, assetId);
    } on base.StoredFileNotFoundException {
      throw NotFoundException(what: 'file');
    }
  }

  /// [call], its refusal of room in Learn's model.
  Future<T> _inHalkyonTerms<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on base.FileLimitExceededException catch (refused) {
      throw FileLimitExceededException(
        instanceFull: refused.instanceFull,
        limitBytes: refused.limitBytes,
        usedBytes: refused.usedBytes,
      );
    }
  }
}

/// Where the file with [sha256] of the space [space] is stored.
String assetPath(UuidValue space, String sha256) =>
    base.storedFilePath(space, sha256);

/// The start of every stored file's path.
const assetPathPrefix = base.storedFilePathPrefix;

/// The storage of every person's files.
const assetStorage = base.fileStorage;
