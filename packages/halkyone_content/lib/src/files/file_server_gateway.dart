import 'dart:typed_data';

/// How much room the person's files take on the server, and may take, in
/// bytes.
typedef FileRoom = ({int usedBytes, int limitBytes});

/// The server keeps no more of the person's files: they would take more
/// room than the person may use, or the instance has left ([instanceFull]).
class const FileLimitReached({
  /// Whether the instance is full, rather than the person's own room.
  required final bool instanceFull,

  /// What the person may keep, in bytes.
  required final int limitBytes,
}) implements Exception {
  @override
  String toString() =>
      'FileLimitReached(instanceFull: $instanceFull, limit: $limitBytes)';
}

/// The server's copy of the person's files (Halkyon's ADR 0043), which
/// halkyone_base keeps for the app.
abstract interface class FileServerGateway() {
  /// How to upload the file with [sha256] of [byteSize] bytes; null when the
  /// server has it already. Throws [FileLimitReached] when it doesn't fit.
  Future<String?> startUpload(
    String sha256,
    int byteSize, {
    bool encrypted = false,
  });

  /// Uploads [bytes] as [description] says; whether that worked.
  Future<bool> upload(String description, Uint8List bytes);

  /// Completes the upload of the file with [sha256]; whether the server keeps
  /// it, which it does only if its content has that hash. Throws
  /// [FileLimitReached] when it no longer fits.
  Future<bool> finishUpload(String sha256, {bool encrypted = false});

  /// How much room the person's files take, and may take.
  Future<FileRoom> room();

  /// The file the app's row [id] names (Learn's asset, Todo's attachment);
  /// null when the server has none for this person (not uploaded yet, or
  /// not theirs).
  Future<Uint8List?> download(String id);
}
