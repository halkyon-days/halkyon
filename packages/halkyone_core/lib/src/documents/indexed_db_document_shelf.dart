import 'dart:async';
import 'dart:js_interop';

import 'package:halkyone_core/src/documents/document_shelf.dart';
import 'package:web/web.dart' as web;

/// A [DocumentShelf] in the browser's IndexedDB (ADR 0046): one database,
/// one object store whose keys are the documents' paths
/// (`ana/key_pins.json`), as a device's files are named under its folder.
///
/// Writes are transactions: IndexedDB runs those touching the same store
/// one after another, in the order they were made, so a read made after a
/// write sees it, and none sees half of one.
class IndexedDbDocumentShelf._(
  final web.IDBDatabase _database,
  // The paths of this shelf's documents and shelves start with it: empty at
  // the root, `ana/` for the shelf ana.
  final String _prefix,
) implements DocumentShelf {
  /// The root shelf of the database [name], made on first use.
  static Future<IndexedDbDocumentShelf> open(String name) async {
    final request = web.window.indexedDB.open(name, _version);
    request.onupgradeneeded = ((web.Event _) {
      final database = request.result! as web.IDBDatabase;
      if (!database.objectStoreNames.contains(_store)) {
        database.createObjectStore(_store);
      }
    }).toJS;
    final database =
        (await _completion(request, 'open $name'))! as web.IDBDatabase;
    return IndexedDbDocumentShelf._(database, '');
  }

  static const _version = 1;
  static const _store = 'documents';

  @override
  StoredDocument document(String name) =>
      _IndexedDbDocument(this, '$_prefix${checkedDocumentName(name)}');

  @override
  DocumentShelf shelf(String name) => IndexedDbDocumentShelf._(
    _database,
    '$_prefix${checkedDocumentName(name)}/',
  );

  @override
  Future<List<String>> shelves() async {
    final store = _transaction('readonly');
    final keys = await _completion(
      _prefix.isEmpty ? store.getAllKeys() : store.getAllKeys(_below(_prefix)),
      'list $_prefix',
    );
    return {
      for (final key in (keys! as JSArray<JSString>).toDart)
        if (key.toDart.indexOf('/', _prefix.length) case final end
            when end != -1)
          key.toDart.substring(_prefix.length, end),
    }.toList();
  }

  @override
  Future<void> deleteShelf(String name) => _written(
    (store) => store.delete(_below('$_prefix${checkedDocumentName(name)}/')),
    'delete the shelf $_prefix$name',
  );

  web.IDBObjectStore _transaction(String mode) =>
      _database.transaction(_store.toJS, mode).objectStore(_store);

  /// Makes a change with [change] and completes once its transaction is
  /// committed, not merely once the request succeeded.
  Future<void> _written(
    web.IDBRequest Function(web.IDBObjectStore store) change,
    String what,
  ) {
    final transaction = _database.transaction(_store.toJS, 'readwrite');
    final done = Completer<void>();
    transaction
      ..oncomplete = ((web.Event _) => done.complete()).toJS
      ..onerror = ((web.Event _) => done.completeError(
        DocumentStorageException(
          "IndexedDB couldn't $what",
          cause: transaction.error?.message,
        ),
      )).toJS
      ..onabort = ((web.Event _) {
        if (!done.isCompleted) {
          done.completeError(
            DocumentStorageException(
              'IndexedDB gave up on $what',
              cause: transaction.error?.message,
            ),
          );
        }
      }).toJS;
    change(transaction.objectStore(_store));
    return done.future;
  }

  /// Every key starting with [prefix]: from it to it followed by the last
  /// character there is.
  static web.IDBKeyRange _below(String prefix) =>
      web.IDBKeyRange.bound(prefix.toJS, '$prefix\u{FFFF}'.toJS);

  static Future<JSAny?> _completion(web.IDBRequest request, String what) {
    final done = Completer<JSAny?>();
    request
      ..onsuccess = ((web.Event _) => done.complete(request.result)).toJS
      ..onerror = ((web.Event _) => done.completeError(
        DocumentStorageException(
          "IndexedDB couldn't $what",
          cause: request.error?.message,
        ),
      )).toJS;
    return done.future;
  }
}

class _IndexedDbDocument(
  final IndexedDbDocumentShelf _shelf,
  final String _path,
) implements StoredDocument {
  @override
  Future<String?> read() async {
    final text = await IndexedDbDocumentShelf._completion(
      _shelf._transaction('readonly').get(_path.toJS),
      'read $_path',
    );
    return text.isUndefinedOrNull ? null : (text! as JSString).toDart;
  }

  @override
  Future<void> write(String text) => _shelf._written(
    (store) => store.put(text.toJS, _path.toJS),
    'write $_path',
  );

  @override
  Future<void> delete() =>
      _shelf._written((store) => store.delete(_path.toJS), 'delete $_path');
}
