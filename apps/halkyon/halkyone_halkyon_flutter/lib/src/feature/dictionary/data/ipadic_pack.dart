import 'dart:io';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;

// The curator's IPADIC pack, unpacked for MeCab (ADR 0012).

/// The files of IPADIC MeCab reads, and its licence.
const _ipadicFiles = {
  'char.bin',
  'dicrc',
  'matrix.bin',
  'sys.dic',
  'unk.dic',
  'mecabrc',
  'COPYING',
};

/// Unpacks the curator's IPADIC [pack] (a gzipped tar) into [into]: only
/// the files MeCab reads and the licence, whatever else it holds, beside
/// its place first, then renamed into it. Throws a [FormatException] when a
/// file MeCab reads is missing.
void unpackIpadic(File pack, Directory into) {
  final part = Directory('${into.path}.part');
  if (part.existsSync()) {
    part.deleteSync(recursive: true);
  }
  part.createSync(recursive: true);
  final unpacked = <String>{};
  for (final file in TarDecoder().decodeBytes(
    const GZipDecoder().decodeBytes(pack.readAsBytesSync()),
  )) {
    if (file.isFile && _ipadicFiles.contains(file.name)) {
      File(p.join(part.path, file.name)).writeAsBytesSync(file.content);
      unpacked.add(file.name);
    }
  }
  if (!unpacked.containsAll(_ipadicFiles.difference({'COPYING'}))) {
    part.deleteSync(recursive: true);
    throw const FormatException('IPADIC lacks a file MeCab reads');
  }
  if (into.existsSync()) {
    into.deleteSync(recursive: true);
  }
  part.renameSync(into.path);
}
