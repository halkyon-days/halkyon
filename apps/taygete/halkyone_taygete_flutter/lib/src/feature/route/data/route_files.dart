import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_app/halkyone_app.dart' show FileSaver;

/// A file the person handed Taygete: its name and what it holds.
typedef OpenedFile = ({String name, Uint8List bytes});

/// The media type of a GPX file.
const gpxMimeType = 'application/gpx+xml';

/// Routes' files on the device (ADR 0030, D45): GPX opened with Taygete or
/// shared to it, one the person picks, and a route handed on, as a workout
/// is (D49).
abstract interface class RouteFiles() {
  /// The files opened with Taygete or shared to it (Android's), each once.
  Stream<OpenedFile> get opened;

  /// Whether [share] hands a file to the system's share sheet (Android)
  /// rather than saving it where the person chooses.
  bool get shares;

  /// A GPX file the person picks; null where they cancel.
  Future<OpenedFile?> pick();

  /// Hands [bytes] on as the file [name] of [mimeType] (GPX by default);
  /// false where the person cancelled saving it.
  Future<bool> share({
    required String name,
    required Uint8List bytes,
    String mimeType = gpxMimeType,
  });
}

/// [RouteFiles] on the platform: Android's through the app's own
/// `RouteFiles.kt` (the share sheet, the files Android hands Taygete), the
/// file dialog `file_selector`'s, and elsewhere a route saved with
/// [_saver].
class PlatformRouteFiles(final FileSaver _saver) implements RouteFiles {
  static const _channel = MethodChannel('one.halky.taygete/files');
  static const _opened = EventChannel('one.halky.taygete/files/opened');

  @override
  late final Stream<OpenedFile> opened = Platform.isAndroid
      ? _opened.receiveBroadcastStream().map(
          (event) => switch (event) {
            {'name': final String name, 'bytes': final Uint8List bytes} => (
              name: name,
              bytes: bytes,
            ),
            _ => throw const FormatException('An opened file unread'),
          },
        )
      : const Stream.empty();

  @override
  bool get shares => Platform.isAndroid;

  @override
  Future<OpenedFile?> pick() async {
    final file = await openFile(
      acceptedTypeGroups: [
        const XTypeGroup(
          label: 'GPX',
          extensions: ['gpx'],
          // Android names a GPX file by its type alone, which many senders
          // leave as a file's.
          mimeTypes: [gpxMimeType, 'application/octet-stream', 'text/xml'],
          uniformTypeIdentifiers: ['com.topografix.gpx', 'public.xml'],
        ),
      ],
    );
    if (file == null) {
      return null;
    }
    return (name: file.name, bytes: await file.readAsBytes());
  }

  @override
  Future<bool> share({
    required String name,
    required Uint8List bytes,
    String mimeType = gpxMimeType,
  }) async {
    if (!shares) {
      return await _saver.save(name: name, bytes: bytes, mimeType: mimeType);
    }
    await _channel.invokeMethod<void>('share', {
      'name': name,
      'bytes': bytes,
      'mimeType': mimeType,
    });
    return true;
  }
}
