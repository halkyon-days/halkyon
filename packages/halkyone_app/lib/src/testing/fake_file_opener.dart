import 'dart:typed_data';

import 'package:halkyone_app/src/files/file_opener.dart';

/// A [FileOpener] that notes what it was asked to open.
class FakeFileOpener() implements FileOpener {
  /// What was opened, in order.
  final opened = <({String name, String mimeType, Uint8List bytes})>[];

  /// Whether an app takes what is opened.
  bool takes = true;

  @override
  Future<bool> open(
    Uint8List bytes, {
    required String name,
    required String mimeType,
  }) async {
    opened.add((name: name, mimeType: mimeType, bytes: bytes));
    return takes;
  }
}
