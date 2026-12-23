import 'dart:typed_data';

import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_collection_opener.dart';
import 'package:sqlite3/common.dart';

/// [AnkiCollectionOpener] without files: each collection in a file system of
/// the opener's own in memory, registered with [_sqlite] as it is first
/// read from and kept, the collection deleted from it once read. In a
/// browser's worker, on SQLite's WebAssembly build (Halkyon's ADR 0046,
/// D17), which has no files to write; any SQLite reads so.
///
/// Its file system is never unregistered: that fails in a worker of
/// dart2wasm's (sqlite3 3.6.0, Firefox 15 Nov 2026), and the worker ends
/// with its one call anyway.
class MemoryAnkiCollectionOpener(final CommonSqlite3 _sqlite)
    implements AnkiCollectionOpener {
  static var _made = 0;

  late final _files = (() {
    final files = InMemoryFileSystem(name: 'anki-collections-${_made++}');
    _sqlite.registerVirtualFileSystem(files);
    return files;
  })();

  var _read = 0;

  @override
  T read<T>(Uint8List collection, T Function(CommonDatabase db) reading) {
    final path = '/collection-${_read++}.anki';
    final (:file, outFlags: _) = _files.xOpen(
      Sqlite3Filename(path),
      SqlFlag.SQLITE_OPEN_CREATE | SqlFlag.SQLITE_OPEN_READWRITE,
    );
    file
      ..xWrite(collection, 0)
      ..xClose();
    try {
      final db = _sqlite.open(path, vfs: _files.name, mode: OpenMode.readOnly);
      try {
        return reading(db);
      } finally {
        db.close();
      }
    } finally {
      _files.xDelete(path, 0);
    }
  }
}
