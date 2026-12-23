import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_file.dart';

final markdown = Uint8List.fromList(utf8.encode('# Spanish\n' * 100));
final pdf = Uint8List.fromList(utf8.encode('%PDF-1.7 ' * 100));

final files = <ExportFile>[
  (path: 'Spanish.md', bytes: markdown),
  (path: 'files/pdfs/Grammar.PDF', bytes: pdf),
];

void main() {
  test('packs the files in their order: what is compressed already as it '
      'is, the rest deflated', () {
    final zip = ZipDecoder().decodeBytes(zipExport(files));

    expect(
      [for (final file in zip.files) file.name],
      [
        'Spanish.md',
        'files/pdfs/Grammar.PDF',
      ],
    );
    expect(zip.files[0].content, markdown);
    expect(zip.files[0].compression, CompressionType.deflate);
    expect(zip.files[1].content, pdf);
    expect(zip.files[1].compression, CompressionType.none);
  });

  test('packs the same on an isolate of its own', () async {
    final zip = ZipDecoder().decodeBytes(
      await IsolateExportArchiver().zip(files),
    );

    expect(zip.files[0].content, markdown);
    expect(zip.files[1].content, pdf);
  });
}
