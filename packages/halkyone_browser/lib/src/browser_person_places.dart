import 'dart:developer';

import 'package:halkyone_browser/src/session_file_cache.dart';
import 'package:halkyone_content/halkyone_content.dart'
    show FileCache, PersonPlace, PersonPlaces;
import 'package:halkyone_core/halkyone_core.dart'
    show DocumentShelf, checkedDocumentName;

/// Where a browser keeps the sync databases, deleted by their names.
abstract interface class BrowserDatabases() {
  /// Deletes the database [name] wherever it is kept; no error where there
  /// is none. Throws where it can't now (still open in another tab).
  Future<void> delete(String name);
}

/// Each person's place in a browser (ADR 0046, D11): their shelf
/// `people/<id>` on the app's [_root] shelf, and their sync database
/// `people/<id>/sync.sqlite`, the layout of the devices' folders. Another
/// instance's people, where an app keeps several (Halkyon's ADR 0047, D12),
/// are on that instance's own shelf, their databases named under its
/// [prefix] (`instances/<name>/`), so one instance's person opening wipes
/// nobody of another.
class BrowserPersonPlaces(
  final DocumentShelf _root,
  final BrowserDatabases _databases, {

  /// What every database's name starts with: empty for the first instance,
  /// `instances/<name>/` for another, ending in a slash.
  final String prefix = '',
}) implements PersonPlaces {
  DocumentShelf get _people => _root.shelf('people');

  @override
  Future<PersonPlace> openOnly(String authUserId) async {
    checkedDocumentName(authUserId);
    for (final other in await _people.shelves()) {
      if (other == authUserId) {
        continue;
      }
      try {
        await _wipe(other);
      } on Object catch (error) {
        // Its shelf stays, so the next opening tries again.
        log('Could not wipe $other', name: 'People', error: error);
      }
    }
    final shelf = _people.shelf(authUserId);
    // Lists the place from the start, so that its database is wiped with
    // it even should every other document of it be gone.
    await shelf.document('place.json').write('{}');
    return _BrowserPersonPlace(shelf, _databaseOf(authUserId), _databases);
  }

  /// Deletes every person's place and database, as the instance is
  /// forgotten. A database that can't be deleted now (open in another tab)
  /// keeps its place, the others still go, and the first such error is
  /// thrown once all were tried.
  Future<void> wipeAll() async {
    Object? failed;
    StackTrace? trace;
    for (final person in await _people.shelves()) {
      try {
        await _wipe(person);
      } on Object catch (error, st) {
        failed ??= error;
        trace ??= st;
      }
    }
    if (failed != null) {
      Error.throwWithStackTrace(failed, trace!);
    }
  }

  Future<void> _wipe(String person) async {
    await _databases.delete(_databaseOf(person));
    await _people.deleteShelf(person);
  }

  String _databaseOf(String authUserId) =>
      '${prefix}people/$authUserId/sync.sqlite';
}

class _BrowserPersonPlace(
  @override final DocumentShelf shelf,
  @override final String database,
  final BrowserDatabases _databases,
) implements PersonPlace {
  @override
  Future<void> deleteDatabase() => _databases.delete(database);

  // One for the place's session: what is fetched stays until the person's
  // data closes.
  late final _files = SessionFileCache();

  @override
  FileCache files() => _files;
}
