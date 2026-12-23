import 'package:halkyone_browser/worker_task.dart';
import 'package:halkyone_halkyon_flutter/src/app/worker/halkyon_tasks.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_collection_opener.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_archive.dart';

/// What Halkyon's worker does (Halkyon's ADR 0046, D17): each task of
/// `halkyon_tasks.dart` with what a device runs on an isolate, an Anki
/// package's collection opened by what [ankiOpener] gives, asked for only
/// when one is read (SQLite's WebAssembly build in the worker).
/// `web_worker/halkyon_worker.dart` serves them in a browser; `TasksHere` runs
/// them on the VM for tests.
List<WorkerHandler> halkyonHandlers({
  required Future<AnkiCollectionOpener> Function() ankiOpener,
}) => [
  handle(readArchiveTask, readArchives),
  handle(zipExportTask, zipExport),
  handle(
    readAnkiPackageTask,
    (bytes) async => readAnkiPackage(bytes, open: await ankiOpener()),
  ),
];
