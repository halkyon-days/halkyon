import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart' hide ZLibDecoder;
import 'package:crypto/crypto.dart';
import 'package:halkyone_halkyon_core/core/asset/data/file_source.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/model/import_archive.dart';

/// [ArchiveReader] of a device, on isolates of their own: an archive with
/// its PDFs can be large, and the app stays responsive while it is read.
/// From a file, only the entries besides its files are read at first; each
/// file is read from the zip as the import writes it, then let go (the
/// developer's, 5 Dec 2026: a library of 910 MB, read whole, took 11.5 GB
/// and was killed).
class IsolateArchiveReader() implements ArchiveReader {
  @override
  Future<List<ImportArchive>> read(Uint8List bytes) =>
      Isolate.run(() => readArchives(bytes), debugName: 'Archive');

  @override
  Future<List<ImportArchive>> readFile(String path) =>
      Isolate.run(() => readArchivesFromFile(path), debugName: 'Archive');
}

/// The archives in the `.zip` at [path] (see [readArchives]), their files
/// read from it when asked ([ZipFileSource]); [ArchiveUnreadable] as
/// [readArchives] throws it.
List<ImportArchive> readArchivesFromFile(String path) {
  final entries = <String, Uint8List>{};
  final files = <String, ZipEntry>{};
  final RandomAccessFile file;
  try {
    file = File(path).openSync();
  } on FileSystemException {
    throw const ArchiveUnreadable(ArchiveProblem.notAnArchive);
  }
  try {
    final List<ZipFileHeader> headers;
    final input = InputFileStream(path);
    try {
      headers = (ZipDirectory()..read(input)).fileHeaders;
    } on Object {
      throw const ArchiveUnreadable(ArchiveProblem.notAnArchive);
    } finally {
      input.closeSync();
    }
    for (final header in headers) {
      final name = header.filename;
      if (name.endsWith('/')) {
        continue;
      }
      final entry = ZipEntry.of(header);
      if (isArchiveFile(name)) {
        files[name] = entry;
      } else {
        entries[name] = entry.readFrom(file);
      }
    }
  } finally {
    file.closeSync();
  }
  return archivesIn(
    entries,
    (prefix) => ZipFileSource(path, {
      for (final MapEntry(:key, :value) in files.entries)
        if (key.startsWith('${prefix}files/'))
          key.substring('${prefix}files/'.length): value,
    }),
  );
}

/// Where an entry's content lies in a `.zip`: its local header's offset, how
/// it is compressed and its sizes, as the zip's central directory says.
final class const ZipEntry({
  required final int offset,
  required final int method,
  required final int compressedSize,
  required final int size,
  required final bool encrypted,
}) {
  factory of(ZipFileHeader header) => ZipEntry(
    offset: header.localHeaderOffset,
    method: header.compressionMethod,
    compressedSize: header.compressedSize,
    size: header.uncompressedSize,
    encrypted: header.generalPurposeBitFlag & 1 != 0,
  );

  /// Its content, read from [file] at its place and inflated: stored or
  /// deflated alone, as every zip an export makes is;
  /// [ArchiveUnreadable] for anything else, or for what isn't as the
  /// directory says.
  Uint8List readFrom(RandomAccessFile file) {
    if (encrypted || (method != _stored && method != _deflated)) {
      throw const ArchiveUnreadable(ArchiveProblem.unreadable);
    }
    try {
      file.setPositionSync(offset);
      final header = ByteData.sublistView(file.readSync(30));
      if (header.lengthInBytes != 30 ||
          header.getUint32(0, Endian.little) != _localHeader) {
        throw const ArchiveUnreadable(ArchiveProblem.unreadable);
      }
      file.setPositionSync(
        offset +
            30 +
            header.getUint16(26, Endian.little) +
            header.getUint16(28, Endian.little),
      );
      final compressed = file.readSync(compressedSize);
      final content = method == _stored
          ? compressed
          : Uint8List.fromList(ZLibDecoder(raw: true).convert(compressed));
      if (compressed.length != compressedSize || content.length != size) {
        throw const ArchiveUnreadable(ArchiveProblem.unreadable);
      }
      return content;
    } on FileSystemException {
      throw const ArchiveUnreadable(ArchiveProblem.unreadable);
    } on FormatException {
      throw const ArchiveUnreadable(ArchiveProblem.unreadable);
    }
  }

  static const _localHeader = 0x04034b50;
  static const _stored = 0;
  static const _deflated = 8;
}

/// An archive's files in its `.zip` at [path] on the device, each read when
/// asked, on an isolate of its own, and held to its hash.
class const ZipFileSource(final String path, final Map<String, ZipEntry> files)
    implements FileSource {
  @override
  Iterable<String> get hashes => files.keys;

  @override
  Future<Uint8List> read(String sha256) {
    final entry = files[sha256];
    if (entry == null) {
      throw StateError('no file $sha256');
    }
    final path = this.path;
    return Isolate.run(() {
      final file = File(path).openSync();
      try {
        final content = entry.readFrom(file);
        if (_sha256.convert(content).toString() != sha256) {
          throw StateError("the file $sha256 isn't what its name says");
        }
        return content;
      } finally {
        file.closeSync();
      }
    }, debugName: 'Archive file');
  }

  static const _sha256 = sha256;
}
