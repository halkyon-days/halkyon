@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:halkyone_browser/web_databases.dart';
import 'package:sqlite3_web/sqlite3_web.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

/// The sync databases deleted wherever the browser keeps them (ADR 0046,
/// D11), with the worker and wasm `tool/web_sqlite.dart` builds, put beside
/// these tests (see the README); skipped without them.
void main() {
  const worker = 'db_worker.js';
  const wasm = 'sqlite3.wasm';

  late WebSqlite sqlite;
  late String? missing;

  setUpAll(() async {
    final response = await web.window.fetch(wasm.toJS).toDart;
    missing = response.ok
        ? null
        : 'no $wasm: run tool/web_sqlite.dart --output '
              'packages/halkyone_browser/test';
    sqlite = WebSqlite.open(
      workers: WorkerConnector.defaultWorkers(worker),
      wasmModule: wasm,
    );
  });

  // The tables a database of [name] holds, as the browser opens it now.
  Future<List<Object?>> tables(String name) async {
    final connected = await sqlite.connectToRecommended(name);
    try {
      final rows = await connected.database.select(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      return [for (final row in rows.result) row['name']];
    } finally {
      await connected.database.dispose();
    }
  }

  test('a database written, then deleted, is gone', () async {
    if (missing != null) {
      markTestSkipped(missing!);
      return;
    }
    final name =
        'people/p-${DateTime.now().microsecondsSinceEpoch}/sync.sqlite';
    final connected = await sqlite.connectToRecommended(name);
    await connected.database.execute('CREATE TABLE t (x)');
    await connected.database.execute('INSERT INTO t VALUES (1)');
    await connected.database.dispose();
    expect(await tables(name), ['t']);

    await Sqlite3WebDatabases(sqlite).delete(name);

    expect(await tables(name), isEmpty, reason: 'it opens anew, empty');
  });

  test('deleting a database that never was is no error', () async {
    if (missing != null) {
      markTestSkipped(missing!);
      return;
    }
    await Sqlite3WebDatabases(sqlite).delete('people/nobody/sync.sqlite');
  });
}
