import 'package:halkyone_content/src/files/file_cache.dart';
import 'package:halkyone_core/halkyone_core.dart' show DocumentShelf;

/// What the device keeps of one person (ADR 0046, D11): one person uses it
/// at a time. On a device their folder (halkyone_app's `PersonFolders`), in
/// a browser their shelf and database there (halkyone_browser's
/// `BrowserPersonPlaces`).
abstract interface class PersonPlaces() {
  /// The place of [authUserId], made if needed, once everyone else's are
  /// gone: their sessions ended here, whether they signed out, switched,
  /// were revoked or deleted. What can't be wiped now (a file or database
  /// still open) goes next time.
  Future<PersonPlace> openOnly(String authUserId);
}

/// One person's place.
abstract interface class PersonPlace() {
  /// Their small documents.
  DocumentShelf get shelf;

  /// Their sync database's path, as `createSyncSession` takes it.
  String get database;

  /// Deletes their sync database alone, their documents and files staying:
  /// for a copy replaced by another (Halkyon's ADR 0047, D18). Closed first;
  /// nothing happens when there is none.
  Future<void> deleteDatabase();

  /// Their files, by SHA-256: kept on a device, for the session alone in a
  /// browser (D5).
  FileCache files();
}
