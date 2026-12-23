import 'package:halkyone_core/src/exceptions.dart';

/// A text kept on this device under a name, written whole or not at all.
///
/// The small things an app keeps beside its database (the look, the pinned
/// keys, the instances, what waits to sync) are each one document: JSON the
/// store above it reads and writes whole. Files on a device, IndexedDB in a
/// browser (ADR 0046).
abstract interface class StoredDocument() {
  /// The text kept; null when there is none.
  ///
  /// Throws a [DocumentStorageException] when there is one but it can't be
  /// read.
  Future<String?> read();

  /// Keeps [text] in place of what was kept before: a reader sees the one
  /// or the other, never part of each. Writes to one document happen one at
  /// a time, in the order asked for.
  Future<void> write(String text);

  /// Removes it; no error when there is none.
  Future<void> delete();
}

/// A folder of [StoredDocument]s and of further shelves: the device's own
/// things, and a shelf for each person (`PersonFolders`).
abstract interface class DocumentShelf() {
  /// The document [name] on this shelf, whether or not one is kept yet.
  ///
  /// A name is one step of a path (no `/` or `\`, not `.` or `..`, not
  /// empty) and never ends in `.new`, which the files keep a write in until
  /// it is renamed into place; any other throws an [ArgumentError].
  StoredDocument document(String name);

  /// The shelf [name] on this shelf, named as a document is; nothing is
  /// kept for it until a document on it is written.
  DocumentShelf shelf(String name);

  /// The names of the shelves on this one that hold anything.
  Future<List<String>> shelves();

  /// Removes the shelf [name] with everything on it; no error when there
  /// is none.
  Future<void> deleteShelf(String name);
}

/// What keeps the documents failed: a file that can't be read, a browser
/// refusing its storage.
final class DocumentStorageException(
  @override final String message, {
  final Object? cause,
}) implements HalkyonException {
  @override
  String toString() =>
      'DocumentStorageException: $message${cause == null ? '' : ' ($cause)'}';
}

/// [name] if it may name a document or a shelf; else an [ArgumentError].
String checkedDocumentName(String name) {
  if (name.isEmpty ||
      name == '.' ||
      name == '..' ||
      name.contains('/') ||
      name.contains(r'\') ||
      name.endsWith('.new')) {
    throw ArgumentError.value(name, 'name', 'not a document or shelf name');
  }
  return name;
}

/// A [DocumentShelf] in memory alone, gone with the app: for tests, and for
/// fakes of the stores built on shelves.
class MemoryDocumentShelf._(
  // Every document of the root shelf and those below it, by its path.
  final Map<String, String> _texts,
  final String _prefix,
) implements DocumentShelf {
  new() : this._(<String, String>{}, '');

  @override
  StoredDocument document(String name) =>
      _MemoryDocument(_texts, '$_prefix${checkedDocumentName(name)}');

  @override
  DocumentShelf shelf(String name) =>
      MemoryDocumentShelf._(_texts, '$_prefix${checkedDocumentName(name)}/');

  @override
  Future<List<String>> shelves() async => {
    for (final path in _texts.keys)
      if (path.startsWith(_prefix) && path.indexOf('/', _prefix.length) != -1)
        path.substring(_prefix.length, path.indexOf('/', _prefix.length)),
  }.toList();

  @override
  Future<void> deleteShelf(String name) async {
    final below = '$_prefix${checkedDocumentName(name)}/';
    _texts.removeWhere((path, _) => path.startsWith(below));
  }
}

class _MemoryDocument(final Map<String, String> _texts, final String _path)
    implements StoredDocument {
  @override
  Future<String?> read() async => _texts[_path];

  @override
  Future<void> write(String text) async => _texts[_path] = text;

  @override
  Future<void> delete() async => _texts.remove(_path);
}
