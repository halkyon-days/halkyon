import 'package:halkyone_browser/src/browser_person_places.dart';
import 'package:sqlite3_web/sqlite3_web.dart';

/// The sync databases deleted through sqlite3_web (ADR 0046, D11), from
/// every storage it may have put them in: OPFS where the browser offers
/// it, IndexedDB otherwise, as sqlite_async chose when it opened them.
class Sqlite3WebDatabases(final WebSqlite _sqlite) implements BrowserDatabases {
  @override
  Future<void> delete(String name) async {
    for (final storage in [StorageMode.opfs, StorageMode.indexedDb]) {
      await _sqlite.deleteDatabase(name: name, storage: storage);
    }
  }
}
