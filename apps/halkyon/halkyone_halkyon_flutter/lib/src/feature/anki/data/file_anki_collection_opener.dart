import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_collection_opener.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/common.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

/// [AnkiCollectionOpener] on a device: the collection written to a file in
/// [_temp] for SQLite to open, deleted once read.
class FileAnkiCollectionOpener(final Directory _temp)
    implements AnkiCollectionOpener {
  @override
  T read<T>(Uint8List collection, T Function(CommonDatabase db) reading) {
    final file = File(
      p.join(_temp.path, 'anki-${Random().nextInt(1 << 32)}.sqlite'),
    )..writeAsBytesSync(collection, flush: true);
    try {
      final db = sqlite3.open(file.path, mode: OpenMode.readOnly);
      try {
        return reading(db);
      } finally {
        db.close();
      }
    } finally {
      try {
        file.deleteSync();
      } on FileSystemException {
        // The system cleans its temporary files up.
      }
    }
  }
}
