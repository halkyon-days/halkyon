import 'dart:typed_data';

import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package.dart';

/// Reads Anki packages (see [readAnkiPackage]).
abstract interface class AnkiPackageReader() {
  /// The package in [bytes]; throws an [AnkiPackageException] for anything
  /// else.
  Future<AnkiPackage> read(Uint8List bytes);
}
