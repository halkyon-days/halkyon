import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';

/// Opens a file in the app the system picks for it (Halkyon's ADR 0043, D1):
/// an attachment's PDF in the PDF viewer, its spreadsheet in an office app.
/// A fake in tests.
abstract interface class FileOpener() {
  /// Opens [bytes], a file named [name] of [mimeType]; whether an app took
  /// it (false: none could, or the platform opens none, iOS).
  Future<bool> open(
    Uint8List bytes, {
    required String name,
    required String mimeType,
  });
}

/// Whether a browser opens a file of [mimeType] in a tab of its own (Halkyon's
/// ADR 0046, D6): what it shows itself and can't run, PDFs, raster images,
/// plain text, sound and video. A file opened so comes from a `blob:` URL,
/// which has the page's origin: HTML, SVG, XML or a script there would run
/// as the app, with its storage, so anything else is downloaded instead.
bool opensInBrowserTab(String mimeType) {
  final type = mimeType.split(';').first.trim().toLowerCase();
  return const {
        'application/pdf',
        'image/png',
        'image/jpeg',
        'image/gif',
        'image/webp',
        'image/avif',
        'text/plain',
      }.contains(type) ||
      type.startsWith('audio/') ||
      type.startsWith('video/');
}

/// [FileOpener] as the platform opens files: on Android through halkyone_app's
/// own plugin (`HalkyonAppPlugin.java`, a content URI from its FileProvider,
/// readable by the app it goes to alone), on the desktop as a `file:` URI.
/// Either way it opens a copy under its name, which other apps show, in
/// the cache's `halkyon_opened/` folder (Android's provider shares that folder
/// alone), and leaves the files the app keeps as they are; the copies go
/// with the cache, and each time this opens one.
class SystemFileOpener(final Directory _cache) implements FileOpener {
  static const _files = MethodChannel('one.halky/files');

  @override
  Future<bool> open(
    Uint8List bytes, {
    required String name,
    required String mimeType,
  }) async {
    if (!(Platform.isAndroid ||
        Platform.isLinux ||
        Platform.isMacOS ||
        Platform.isWindows)) {
      return false;
    }
    final folder = Directory(p.join(_cache.path, 'halkyon_opened'));
    if (folder.existsSync()) {
      // Those opened before are done with: an app holding one open keeps
      // reading it where the system allows.
      await folder.delete(recursive: true);
    }
    // A folder by its content, so two files of one name don't meet.
    final file = File(
      p.join(
        folder.path,
        sha256.convert(bytes).toString().substring(0, 16),
        _safeName(name),
      ),
    );
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
    if (Platform.isAndroid) {
      return await _files.invokeMethod<bool>('open', {
            'path': file.path,
            'mimeType': mimeType,
          }) ??
          false;
    }
    return await launchUrl(Uri.file(file.path));
  }

  /// [name] as one file name, nothing of a path in it.
  static String _safeName(String name) {
    final base = p.basename(name.replaceAll(r'\', '/')).trim();
    return base.isEmpty || base == '.' || base == '..' ? 'file' : base;
  }
}
