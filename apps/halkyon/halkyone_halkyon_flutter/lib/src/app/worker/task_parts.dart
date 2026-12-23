import 'dart:typed_data';

import 'package:halkyone_browser/worker_task.dart';
import 'package:halkyone_halkyon_flutter/src/app/worker/halkyon_tasks.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/model/import_archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_file.dart';

// What runs on an isolate on a device, each call run by a [TaskRunner]
// (Halkyon's ADR 0046, D17): in a browser, a fresh Halkyon worker each
// (`web_worker/halkyon_worker.dart`); in tests, here through the same codecs
// (`TasksHere` with `halkyonHandlers`).

/// [ArchiveReader] through a [TaskRunner]. A worker failing otherwise than
/// the archive refuses (out of memory, say) fails the read as
/// [ArchiveProblem.unreadable], so that every refusal stays an
/// [ArchiveUnreadable].
class TaskArchiveReader(final TaskRunner _runner) implements ArchiveReader {
  @override
  Future<List<ImportArchive>> read(Uint8List bytes) async {
    try {
      return await _runner.run(readArchiveTask, bytes);
    } on WorkerFailed {
      throw const ArchiveUnreadable(ArchiveProblem.unreadable);
    }
  }

  /// A browser's file has no path: its bytes go to the worker.
  @override
  Future<List<ImportArchive>>? readFile(String path) => null;
}

/// [ExportArchiver] through a [TaskRunner].
class TaskExportArchiver(final TaskRunner _runner) implements ExportArchiver {
  @override
  Future<Uint8List> zip(List<ExportFile> files) =>
      _runner.run(zipExportTask, files);
}

/// [AnkiPackageReader] through a [TaskRunner], the package's media decoded
/// there at once. A worker failing otherwise than the package refuses
/// fails the read as [AnkiPackageProblem.unreadable], so that every refusal
/// stays an [AnkiPackageException].
class TaskAnkiPackageReader(final TaskRunner _runner)
    implements AnkiPackageReader {
  @override
  Future<AnkiPackage> read(Uint8List bytes) async {
    try {
      return await _runner.run(readAnkiPackageTask, bytes);
    } on WorkerFailed catch (failed) {
      throw AnkiPackageException(AnkiPackageProblem.unreadable, failed);
    }
  }
}
