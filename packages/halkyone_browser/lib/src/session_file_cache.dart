import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart'
    show FileCache, checkedSha256;

/// A person's files in a browser, kept for the session alone (ADR 0046,
/// D5): fetched when shown and gone with the page, as a library's PDFs
/// would take hundreds of megabytes a browser may evict without asking.
class SessionFileCache() implements FileCache {
  final _files = <String, Uint8List>{};
  final _pending = <String>{};

  @override
  Future<Uint8List?> read(String sha256) async => _files[checkedSha256(sha256)];

  @override
  Future<void> write(String sha256, Uint8List bytes) async =>
      _files[checkedSha256(sha256)] = bytes;

  /// A browser keeps no file by a path: what opens files by one is a
  /// device's (D6 opens them in a tab or downloads them instead).
  @override
  String pathOf(String sha256) =>
      throw UnsupportedError('A browser keeps no file by a path (D6)');

  @override
  Future<Set<String>> pendingUploads() async => {..._pending};

  @override
  Future<void> markPending(String sha256) async =>
      _pending.add(checkedSha256(sha256));

  @override
  Future<void> clearPending(String sha256) async => _pending.remove(sha256);
}
