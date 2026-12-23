import 'dart:typed_data';

import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:halkyone_content/src/files/file_server_gateway.dart';

/// [FileServerGateway] on halkyone_base's `files` endpoint (Halkyon's ADR
/// 0043), uploading through Serverpod's own upload route: every app's files
/// (Learn's assets, Todo's attachments). Learn's own `asset` endpoint stays
/// for its released apps alone (D7).
class ServerpodFileServerGateway(final protocol.Caller _base)
    implements FileServerGateway {
  @override
  Future<String?> startUpload(
    String sha256,
    int byteSize, {
    bool encrypted = false,
  }) => _refusing(
    () => _base.files.startUpload(
      sha256,
      byteSize,
      encrypted: encrypted,
    ),
  );

  @override
  Future<bool> upload(String description, Uint8List bytes) =>
      protocol.FileUploader(description)
          .uploadByteData(ByteData.sublistView(bytes));

  @override
  Future<bool> finishUpload(String sha256, {bool encrypted = false}) =>
      _refusing(
        () => _base.files.finishUpload(
          sha256,
          encrypted: encrypted,
        ),
      );

  @override
  Future<FileRoom> room() async {
    final usage = await _base.files.usage();
    return (usedBytes: usage.usedBytes, limitBytes: usage.limitBytes);
  }

  /// [call], its refusal for want of room as a [FileLimitReached].
  Future<T> _refusing<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on protocol.FileLimitExceededException catch (error) {
      throw FileLimitReached(
        instanceFull: error.instanceFull,
        limitBytes: error.limitBytes,
      );
    }
  }

  @override
  Future<Uint8List?> download(String id) async {
    try {
      return Uint8List.sublistView(
        await _base.files.download(
          protocol.UuidValue.withValidation(id),
        ),
      );
    } on protocol.StoredFileNotFoundException {
      return null;
    }
  }
}
