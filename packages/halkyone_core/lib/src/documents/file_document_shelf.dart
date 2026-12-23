import 'dart:io';

import 'package:halkyone_core/src/async/serial_queue.dart';
import 'package:halkyone_core/src/documents/document_shelf.dart';
import 'package:path/path.dart' as p;

/// A [DocumentShelf] as a folder: each document a file of its name, each
/// shelf a folder, where the stores kept their files before they were
/// built on shelves, so what a device kept reads as it was.
///
/// A write goes to `<name>.new` first and is renamed into place, so a crash
/// halfway leaves the document as it was.
class FileDocumentShelf(final Directory _folder) implements DocumentShelf {
  // One write at a time to each file, however many of its documents exist:
  // they share its `.new`.
  static final _queues = <String, SerialQueue>{};

  @override
  StoredDocument document(String name) {
    final path = p.join(_folder.path, checkedDocumentName(name));
    return _FileDocument(
      File(path),
      _queues.putIfAbsent(path, SerialQueue.new),
    );
  }

  @override
  DocumentShelf shelf(String name) => FileDocumentShelf(
    Directory(p.join(_folder.path, checkedDocumentName(name))),
  );

  @override
  Future<List<String>> shelves() async {
    try {
      return [
        await for (final entry in _folder.list())
          if (entry is Directory) p.basename(entry.path),
      ];
    } on PathNotFoundException {
      return const [];
    } on FileSystemException catch (error) {
      throw DocumentStorageException(
        "The shelf ${_folder.path} can't be listed",
        cause: error,
      );
    }
  }

  @override
  Future<void> deleteShelf(String name) async {
    final folder = Directory(p.join(_folder.path, checkedDocumentName(name)));
    try {
      await folder.delete(recursive: true);
    } on PathNotFoundException {
      // None to delete.
    } on FileSystemException catch (error) {
      throw DocumentStorageException(
        "The shelf ${folder.path} can't be deleted",
        cause: error,
      );
    }
  }
}

class _FileDocument(final File _file, final SerialQueue _queue)
    implements StoredDocument {
  @override
  Future<String?> read() async {
    try {
      return await _file.readAsString();
    } on PathNotFoundException {
      return null;
    } on FileSystemException catch (error) {
      throw DocumentStorageException(
        "${_file.path} can't be read",
        cause: error,
      );
    }
  }

  @override
  Future<void> write(String text) => _queue.run(() async {
    try {
      await _file.parent.create(recursive: true);
      final aside = File('${_file.path}.new');
      await aside.writeAsString(text, flush: true);
      await aside.rename(_file.path);
    } on FileSystemException catch (error) {
      throw DocumentStorageException(
        "${_file.path} can't be written",
        cause: error,
      );
    }
  });

  @override
  Future<void> delete() => _queue.run(() async {
    try {
      await _file.delete();
    } on PathNotFoundException {
      // None to delete.
    } on FileSystemException catch (error) {
      throw DocumentStorageException(
        "${_file.path} can't be deleted",
        cause: error,
      );
    }
  });
}
