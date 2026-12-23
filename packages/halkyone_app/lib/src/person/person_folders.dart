import 'dart:developer';
import 'dart:io';

import 'package:halkyone_content/halkyone_content.dart'
    show DirectoryFileCache, FileCache, PersonPlace, PersonPlaces;
import 'package:halkyone_core/file_documents.dart';
import 'package:halkyone_core/halkyone_core.dart' show DocumentShelf;
import 'package:path/path.dart' as p;

/// Each person's place on a device is a folder of its own under [_root]
/// (ADR 0046, D11).
class PersonFolders(final Directory _root) implements PersonPlaces {
  @override
  Future<PersonFolder> openOnly(String authUserId) async {
    await _root.create(recursive: true);
    await for (final entry in _root.list()) {
      if (entry is Directory && p.basename(entry.path) != authUserId) {
        try {
          await entry.delete(recursive: true);
        } on FileSystemException catch (error) {
          log('Could not wipe ${entry.path}', name: 'People', error: error);
        }
      }
    }
    return PersonFolder(
      await Directory(p.join(_root.path, authUserId)).create(recursive: true),
    );
  }
}

/// A person's place as a folder: `sync.sqlite`, the documents beside it
/// and their files in `files/`. Apps that stay off the web keep more of
/// their own in [folder].
class PersonFolder(
  /// The folder itself.
  final Directory folder,
) implements PersonPlace {
  @override
  late final DocumentShelf shelf = FileDocumentShelf(folder);

  @override
  String get database => p.join(folder.path, 'sync.sqlite');

  @override
  Future<void> deleteDatabase() async {
    // With the journal and shared memory SQLite keeps beside it.
    for (final suffix in ['', '-wal', '-shm', '-journal']) {
      final file = File('$database$suffix');
      if (file.existsSync()) {
        await file.delete();
      }
    }
  }

  @override
  FileCache files() =>
      DirectoryFileCache(Directory(p.join(folder.path, 'files')));
}
