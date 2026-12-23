import 'package:halkyone_app/halkyone_app.dart' show PickedLargeFile;
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/model/import_archive.dart';

/// The archives in the file the person picked, by [reader]: from its path
/// where it has one and [reader] reads from paths (a device: the files
/// stay in the zip until each is written), else from its bytes (a
/// browser). Kept apart from archive_reader.dart, which a browser's worker
/// imports and so must not reach Flutter.
Future<List<ImportArchive>> readPicked(
  ArchiveReader reader,
  PickedLargeFile file,
) async {
  if (file.path case final path?) {
    if (reader.readFile(path) case final archives?) {
      return await archives;
    }
  }
  return await reader.read(await file.read());
}
