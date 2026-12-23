import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:halkyone_app/src/files/file_opener.dart';
import 'package:halkyone_app/src/files/file_saver.dart';
import 'package:web/web.dart' as web;

/// [FileOpener] in a browser (Halkyon's ADR 0046, D6): what the browser
/// shows itself ([opensInBrowserTab]) in a tab of its own, anything else
/// downloaded through [_saver], as the browser has no other app to hand it.
class BrowserFileOpener(final FileSaver _saver) implements FileOpener {
  @override
  Future<bool> open(
    Uint8List bytes, {
    required String name,
    required String mimeType,
  }) async {
    if (!opensInBrowserTab(mimeType)) {
      return await _saver.save(name: name, bytes: bytes, mimeType: mimeType);
    }
    final url = web.URL.createObjectURL(
      web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mimeType)),
    );
    // The tab has nothing of this page's window (noopener); the address goes
    // once it has had time to load.
    web.window.open(url, '_blank', 'noopener');
    Timer(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
    return true;
  }
}
