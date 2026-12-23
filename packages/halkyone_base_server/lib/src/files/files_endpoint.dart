import 'dart:typed_data';

import 'package:halkyone_base_server/src/files/stored_files.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

/// People's files (Halkyon's ADR 0043): uploaded into the caller's own
/// space by SHA-256, downloaded by the host's row naming them, the room
/// they take; see `stored_files.dart`. Only on a host that keeps files
/// (`HalkyonBase.files`).
class FilesEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// How to upload the caller's file with [sha256] of [byteSize] bytes,
  /// [encrypted] where sealed; null when the server has it already. Throws
  /// a [FileLimitExceededException] when it doesn't fit.
  Future<String?> startUpload(
    Session session,
    String sha256,
    int byteSize, {
    bool? encrypted,
  }) => startFileUpload(
    session,
    sha256,
    byteSize,
    encrypted: encrypted ?? false,
  );

  /// Completes the upload of the caller's file with [sha256]; whether it is
  /// stored now.
  Future<bool> finishUpload(
    Session session,
    String sha256, {
    bool? encrypted,
  }) => finishFileUpload(session, sha256, encrypted: encrypted ?? false);

  /// How much room the caller's files take, and may take.
  Future<FileUsage> usage(Session session) => fileUsageOf(session);

  /// The file of the host's row [rowId]. Throws a
  /// [StoredFileNotFoundException] when it can't be had.
  Future<ByteData> download(Session session, UuidValue rowId) =>
      downloadFile(session, rowId);
}
