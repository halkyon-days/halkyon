// The worker that runs the sync engine's SQLite in a browser (ADR 0046,
// D13): `tool/web_sqlite.dart` compiles it to `db_worker.js`, which
// sqlite_async opens beside the page, with the `sqlite3.wasm` it builds.
import 'package:sqlite3_web/sqlite3_web.dart';
import 'package:sqlite_async/sqlite3_web_worker.dart';

void main() {
  WebSqlite.workerEntrypoint(controller: AsyncSqliteController());
}
