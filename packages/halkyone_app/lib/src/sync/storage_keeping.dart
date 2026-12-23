import 'package:flutter/foundation.dart';

/// Whether the browser keeps what the app stores in it (Halkyon's ADR 0046,
/// D5): a browser short of room may clear a site's storage, the synced rows
/// with it, unless it agreed to keep it (`navigator.storage.persist()`).
/// Settings › Sync says so where it didn't, and asks again. A device keeps
/// what an app stores, and has none.
abstract interface class StorageKeeping() implements Listenable {
  /// Whether the browser keeps it, as it last answered; null until it has.
  bool? get kept;

  /// Asks the browser to keep it: Firefox asks the person, Chrome decides
  /// by itself. Listeners hear the answer.
  Future<void> ask();
}
