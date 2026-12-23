import 'dart:typed_data';

import 'package:halkyone_content/src/files/file_cache.dart';

/// A [FileCache] in memory.
class MemoryFileCache() implements FileCache {
  /// The files on the "device", by hash.
  final files = <String, Uint8List>{};

  /// The hashes of the files waiting to be uploaded.
  final pending = <String>{};

  @override
  Future<Uint8List?> read(String sha256) async => files[sha256];

  @override
  Future<void> write(String sha256, Uint8List bytes) async =>
      files[checkedSha256(sha256)] = bytes;

  @override
  String pathOf(String sha256) => '/cache/${checkedSha256(sha256)}';

  @override
  Future<Set<String>> pendingUploads() async => {...pending};

  @override
  Future<void> markPending(String sha256) async => pending.add(sha256);

  @override
  Future<void> clearPending(String sha256) async => pending.remove(sha256);
}
