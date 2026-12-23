import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/file_anki_collection_opener.dart';

/// [AnkiPackageReader] on an isolate of its own: a large collection takes a
/// while to decompress and read, and the app stays responsive meanwhile.
class IsolateAnkiPackageReader() implements AnkiPackageReader {
  @override
  Future<AnkiPackage> read(Uint8List bytes) => Isolate.run(
    () => readAnkiPackage(
      bytes,
      open: FileAnkiCollectionOpener(Directory.systemTemp),
    ),
    debugName: 'Anki package',
  );
}
