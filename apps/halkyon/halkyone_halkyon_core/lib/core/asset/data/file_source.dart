import 'dart:typed_data';

/// Files by the SHA-256 of their content, read one at a time when asked:
/// an archive's (hundreds of megabytes for a library's) is read from its
/// zip on the device as each is written, not held in memory whole.
abstract interface class FileSource() {
  /// The SHA-256 of every file it holds.
  Iterable<String> get hashes;

  /// The content of the file [sha256]; a [StateError] for one it doesn't
  /// hold, and for one whose content isn't what its hash says.
  Future<Uint8List> read(String sha256);
}

/// A [FileSource] of files already in memory: an archive a browser read, or
/// one made by an export without zipping it.
class const MemoryFileSource(final Map<String, Uint8List> files)
    implements FileSource {
  @override
  Iterable<String> get hashes => files.keys;

  @override
  Future<Uint8List> read(String sha256) async =>
      files[sha256] ?? (throw StateError('no file $sha256'));
}
