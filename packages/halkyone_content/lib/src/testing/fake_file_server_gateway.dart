import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:halkyone_content/src/files/file_server_gateway.dart';

/// A [FileServerGateway] in memory, holding files by hash as the server
/// does, and the rows' files by id for downloads.
class FakeFileServerGateway() implements FileServerGateway {
  /// The files the server keeps, by hash.
  final files = <String, Uint8List>{};

  /// The hash of each row naming a file the server knows, by id: what a download
  /// serves.
  final rows = <String, String>{};

  /// What was uploaded and not finished yet, by hash.
  final _uploaded = <String, Uint8List>{};

  /// The hashes uploads were started for, in order.
  final started = <String>[];

  /// The ids downloads were asked for, in order.
  final downloads = <String>[];

  /// The hashes of the uploads said to be encrypted (ADR 0019).
  final encrypted = <String>{};

  /// When set, every call fails with it, as without a connection.
  Exception? failCalls;

  /// When true, uploads don't arrive.
  bool failUploads = false;

  /// When set, uploads arrive with this content instead of what was sent.
  Uint8List? corruptUploads;

  /// What the person may keep, in bytes; past it, uploads are refused.
  int limitBytes = 1 << 30;

  int get _usedBytes =>
      files.values.fold(0, (sum, bytes) => sum + bytes.length);

  @override
  Future<String?> startUpload(
    String sha256,
    int byteSize, {
    bool encrypted = false,
  }) async {
    _check();
    started.add(sha256);
    if (encrypted) {
      this.encrypted.add(sha256);
    }
    if (files.containsKey(sha256)) {
      return null;
    }
    if (_usedBytes + byteSize > limitBytes) {
      throw FileLimitReached(instanceFull: false, limitBytes: limitBytes);
    }
    return 'upload:$sha256';
  }

  @override
  Future<bool> upload(String description, Uint8List bytes) async {
    _check();
    if (failUploads) {
      return false;
    }
    _uploaded[description.substring('upload:'.length)] =
        corruptUploads ?? bytes;
    return true;
  }

  @override
  Future<bool> finishUpload(String sha256, {bool encrypted = false}) async {
    _check();
    final bytes = _uploaded.remove(sha256);
    if (bytes == null || sha256Of(bytes) != sha256) {
      return false;
    }
    files[sha256] = bytes;
    return true;
  }

  @override
  Future<FileRoom> room() async {
    _check();
    return (usedBytes: _usedBytes, limitBytes: limitBytes);
  }

  @override
  Future<Uint8List?> download(String id) async {
    _check();
    downloads.add(id);
    return files[rows[id]];
  }

  void _check() {
    if (failCalls case final error?) {
      throw error;
    }
  }
}

/// The SHA-256 of [bytes] in lowercase hex.
String sha256Of(List<int> bytes) => sha256.convert(bytes).toString();
