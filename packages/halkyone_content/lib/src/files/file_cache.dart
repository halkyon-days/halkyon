import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// The files on this device, by their SHA-256, and which of them wait to be
/// uploaded.
abstract interface class FileCache() {
  /// The file with [sha256]; null if this device hasn't got it.
  Future<Uint8List?> read(String sha256);

  /// Keeps [bytes], whose SHA-256 is [sha256].
  Future<void> write(String sha256, Uint8List bytes);

  /// Where the file with [sha256] is, or would be.
  String pathOf(String sha256);

  /// The files that wait to be uploaded.
  Future<Set<String>> pendingUploads();

  /// Notes that the file with [sha256] waits to be uploaded.
  Future<void> markPending(String sha256);

  /// Notes that the file with [sha256] doesn't wait any more.
  Future<void> clearPending(String sha256);
}

/// [FileCache] in a folder of the person's: each file named by its hash,
/// and an empty file of the same name in `uploads/` for each that waits.
///
/// A hash is part of a path here, and rows synced from elsewhere carry them,
/// so anything but 64 lowercase hex digits is refused.
class DirectoryFileCache(final Directory _folder) implements FileCache {
  Directory get _uploads => Directory(p.join(_folder.path, 'uploads'));

  @override
  Future<Uint8List?> read(String sha256) async {
    try {
      return await File(pathOf(sha256)).readAsBytes();
    } on PathNotFoundException {
      return null;
    }
  }

  @override
  Future<void> write(String sha256, Uint8List bytes) async {
    final file = File(pathOf(sha256));
    if (file.existsSync()) {
      return;
    }
    await _folder.create(recursive: true);
    // Written aside and renamed, so no half-written file ever has the name.
    final partial = File('${file.path}.partial');
    await partial.writeAsBytes(bytes, flush: true);
    await partial.rename(file.path);
  }

  @override
  String pathOf(String sha256) => p.join(_folder.path, checkedSha256(sha256));

  @override
  Future<Set<String>> pendingUploads() async {
    if (!_uploads.existsSync()) {
      return {};
    }
    return {
      await for (final entry in _uploads.list())
        if (entry is File && isSha256(p.basename(entry.path)))
          p.basename(entry.path),
    };
  }

  @override
  Future<void> markPending(String sha256) async {
    await _uploads.create(recursive: true);
    await File(
      p.join(_uploads.path, checkedSha256(sha256)),
    ).writeAsBytes(const []);
  }

  @override
  Future<void> clearPending(String sha256) async {
    try {
      await File(p.join(_uploads.path, checkedSha256(sha256))).delete();
    } on PathNotFoundException {
      // Not waiting.
    }
  }
}

/// Whether [value] is a SHA-256 as files are named by: 64 lowercase hex
/// digits.
bool isSha256(String value) => _sha256.hasMatch(value);

/// [value], if it [isSha256]; throws an [ArgumentError] otherwise.
String checkedSha256(String value) => isSha256(value)
    ? value
    : throw ArgumentError.value(value, 'sha256', 'is no SHA-256 in hex');

final _sha256 = RegExp(r'^[0-9a-f]{64}$');
