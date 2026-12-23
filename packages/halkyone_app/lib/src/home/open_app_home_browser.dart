import 'dart:async';

import 'package:halkyone_app/src/home/app_home.dart';
import 'package:halkyone_app/src/home/browser_app_home.dart';
import 'package:halkyone_app/src/instance/instance.dart';
import 'package:halkyone_app/src/sync/browser_storage_keeping.dart';
import 'package:halkyone_browser/web_databases.dart';
import 'package:halkyone_browser/web_keeping.dart';
import 'package:halkyone_core/indexed_db_documents.dart';
import 'package:sqlite3_web/sqlite3_web.dart';

/// The browser's home for [instance], the one serving the app (D10): the
/// IndexedDB database [appName] (D11), the browser's key of *Keep me
/// signed in* in `<appName>_keeping` (D14), the people's databases through
/// the SQLite that `tool/web_sqlite.dart` builds, served beside the page
/// (D13). Asks the browser to keep it all (D5), without waiting
/// ([BrowserAppHome.storage]): Firefox asks the person, and the page goes
/// on meanwhile.
Future<AppHome> openAppHome({
  required String appName,
  required Instance instance,
}) => openBrowserAppHome(appName: appName, instance: instance);

/// [openAppHome] in a browser, as its own type: for a web app's start-up,
/// which keeps more beside the session (`BrowserSignInKeeping.text`); with
/// [otherInstances], [instance] is the build's, and any other is kept too
/// (Halkyon's ADR 0047, D12).
Future<BrowserAppHome> openBrowserAppHome({
  required String appName,
  required Instance instance,
  bool otherInstances = false,
}) async {
  final storage = BrowserStorageKeeping();
  unawaited(storage.ask());
  final shelf = await IndexedDbDocumentShelf.open(appName);
  final sealer = await WebCryptoSealer.load('${appName}_keeping');
  final sqlite = WebSqlite.open(
    workers: WorkerConnector.defaultWorkers('db_worker.js'),
    wasmModule: 'sqlite3.wasm',
  );
  return BrowserAppHome(
    shelf,
    builtIn: instance,
    otherInstances: otherInstances,
    databases: Sqlite3WebDatabases(sqlite),
    sealer: sealer,
    storage: storage,
  );
}
