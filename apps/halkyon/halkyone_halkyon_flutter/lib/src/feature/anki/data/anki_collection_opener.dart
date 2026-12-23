import 'dart:typed_data';

import 'package:sqlite3/common.dart';

/// Opens an Anki collection's bytes as a SQLite database, read-only, for as
/// long as [read] takes: from a file on a device
/// (`FileAnkiCollectionOpener`), in memory in a browser.
abstract interface class AnkiCollectionOpener() {
  /// What [reading] reads of [collection]; throws a [SqliteException] where
  /// SQLite can't open it.
  T read<T>(Uint8List collection, T Function(CommonDatabase db) reading);
}
