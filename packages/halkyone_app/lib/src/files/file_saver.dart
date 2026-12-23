import 'dart:typed_data';

export 'device_file_saver.dart'
    if (dart.library.js_interop) 'browser_file_saver.dart';

/// Lets the person keep a file the app made, where they choose.
abstract interface class FileSaver() {
  /// Asks where to keep [bytes], a file of the media type [mimeType] named
  /// [name] for a start; completes with whether it was kept, false when the
  /// person cancelled.
  Future<bool> save({
    required String name,
    required Uint8List bytes,
    required String mimeType,
  });
}
