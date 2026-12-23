import 'dart:typed_data';

import 'package:halkyone_app/src/files/file_saver.dart';

/// [FileSaver] keeping every file in memory, as if the person chose where.
class MemoryFileSaver() implements FileSaver {
  /// The files kept, in order.
  final saved = <({String name, Uint8List bytes, String mimeType})>[];

  @override
  Future<bool> save({
    required String name,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    saved.add((name: name, bytes: bytes, mimeType: mimeType));
    return true;
  }
}
