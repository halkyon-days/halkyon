import 'dart:typed_data';

import 'package:file_picker/file_picker.dart' as file_picker;
import 'package:halkyone_app/src/files/file_saver.dart';

/// [FileSaver] in a browser (Halkyon's ADR 0046, D6): the file is
/// downloaded, as `file_picker` downloads it on the web, where the browser
/// keeps it as it keeps every download. Nothing tells the page whether the
/// person kept it, so it counts as kept.
class PlatformFileSaver() implements FileSaver {
  @override
  Future<bool> save({
    required String name,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    await file_picker.FilePicker.saveFile(
      fileName: name,
      bytes: bytes,
      mimeType: mimeType,
    );
    return true;
  }
}
