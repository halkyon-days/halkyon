import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_file.dart';

/// Packs an export's files into a `.zip` (see [zipExport]).
abstract interface class ExportArchiver() {
  /// [files] as a `.zip`, in their order.
  Future<Uint8List> zip(List<ExportFile> files);
}

/// [ExportArchiver] on an isolate of its own: a studyset with many PDFs
/// takes a while to pack, and the app stays responsive meanwhile.
class IsolateExportArchiver() implements ExportArchiver {
  @override
  Future<Uint8List> zip(List<ExportFile> files) =>
      Isolate.run(() => zipExport(files), debugName: 'Export archive');
}

/// [files] as a `.zip`, in their order: PDFs, images and sounds stored as
/// they are, everything else deflated.
Uint8List zipExport(List<ExportFile> files) {
  final archive = Archive();
  for (final file in files) {
    archive.add(
      ArchiveFile.bytes(file.path, file.bytes)
        // PDFs, images and sounds are compressed already: deflating them
        // again takes long and saves nothing.
        ..compression = _compressed.hasMatch(file.path)
            ? CompressionType.none
            : null,
    );
  }
  return ZipEncoder().encodeBytes(archive);
}

/// Files whose content is compressed already, by their extension.
final _compressed = RegExp(
  r'\.(pdf|png|jpe?g|gif|webp|mp3|m4a|aac|ogg|opus|mp4|webm|zip)$',
  caseSensitive: false,
);
