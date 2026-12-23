import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// The curator's IPADIC pack, holding [names] (each its name as content).
List<int> ipadicPack({
  Iterable<String> names = const [
    'char.bin',
    'dicrc',
    'matrix.bin',
    'sys.dic',
    'unk.dic',
    'mecabrc',
    'COPYING',
  ],
}) {
  final archive = Archive();
  for (final name in names) {
    archive.add(
      ArchiveFile.bytes(
        name,
        Uint8List.fromList(utf8.encode('$name of IPADIC')),
      ),
    );
  }
  return const GZipEncoder().encodeBytes(TarEncoder().encodeBytes(archive));
}
