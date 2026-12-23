# halkyone_browser

The browser's halves of what halkyone_app keeps on a device (Halkyon's ADR 0046), in pure
Dart, so that their tests run in a real browser with `dart test -p firefox` (or `-p chrome`),
which `flutter test` does in Chrome alone.

| Library | What it holds |
|---|---|
| `halkyone_browser.dart` | A person's place in the browser (`BrowserPersonPlaces`, D11): their shelf, `people/<id>` on the app's IndexedDB shelf, their sync database, `people/<id>/sync.sqlite`, and their files for the session alone (`SessionFileCache`, D5); everyone else's wiped as the place opens, through `BrowserDatabases`; a document kept sealed (`SealedDocument`, through a `TextSealer`, D14) |
| `web_databases.dart` | `Sqlite3WebDatabases`: the sync databases deleted through sqlite3_web, wherever the browser keeps them (OPFS or IndexedDB) |
| `web_keeping.dart` | `WebCryptoSealer`: what *Keep me signed in* keeps, sealed with the browser's own AES-GCM key, not extractable, kept as itself in an IndexedDB database of its own; a fresh IV each sealing, the name bound in (D14) |
| `worker_task.dart` | What a web worker does for the page (D17): a `WorkerTask`, its name and how its argument and result cross as plain values (`checkPlain`: strings, numbers, lists, maps, bytes), its errors as the codes it names; pure Dart, so each task's codec is tested on the VM |
| `web_worker.dart` | The task run in a fresh worker per call (`WebWorkerScript.run`, D17), started by `web/dart_worker.js` beside the page, which loads the worker's dart2js or dart2wasm build as the page's own is, sodium.js first where asked; the worker's side, `serveWorker` with a `handle` per task; results' buffers moved, not copied |

`halkyone_browser.dart` imports nothing of the browser's, so its tests run on the VM too
(`dart test`, as CI runs them); those of IndexedDB and SQLite are `@TestOn('browser')`. The
SQLite ones need the worker and the wasm of `tool/web_sqlite.dart` beside them:

```
dart run tool/web_sqlite.dart --output packages/halkyone_browser/test
```

(from the repository's root; the files are ignored), and skip themselves without. Those of the
workers need the test worker (`test/support/test_worker.dart`) built with `dart_worker.js`
beside them, and skip without too:

```
dart run tool/web_workers.dart --tests
```

All these files sit in `test/` itself, as the test runner serves a `.wasm` in a folder below
it as plain text, which the browser refuses to compile. On a machine with Firefox as a snap,
`TMPDIR` must lie under `~/snap/firefox/common/`.

Licensed under the AGPL-3.0, as the apps.
