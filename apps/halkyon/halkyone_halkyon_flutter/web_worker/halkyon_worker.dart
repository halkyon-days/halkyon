// Halkyon's worker (Halkyon's ADR 0046, D17): reading archives and Anki
// packages and zipping exports in the browser, each call in a fresh worker,
// started by halkyone_browser's dart_worker.js. An Anki package's
// collection is read by SQLite's WebAssembly build, sqlite3.wasm beside the
// page, loaded only when one is, with nothing but memory to keep files in.
// The repository's `tool/web_workers.dart` compiles it; it lies outside
// web/, which Flutter leaves out of the app's analysis.
import 'package:halkyone_browser/web_worker.dart';
import 'package:halkyone_halkyon_flutter/src/app/worker/halkyon_handlers.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/memory_anki_collection_opener.dart';
import 'package:sqlite3/wasm.dart';

void main() {
  serveWorker(
    halkyonHandlers(
      ankiOpener: () async {
        final sqlite = await WasmSqlite3.loadFromUrl(Uri.parse('sqlite3.wasm'))
          // Its WebAssembly build has no file system: what SQLite opens
          // beside the collection (none read-only, but asked for) in memory.
          ..registerVirtualFileSystem(InMemoryFileSystem(), makeDefault: true);
        return MemoryAnkiCollectionOpener(sqlite);
      },
    ),
  );
}
