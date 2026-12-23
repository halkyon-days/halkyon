import 'dart:developer';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:halkyone_app/src/sync/storage_keeping.dart';
import 'package:web/web.dart' as web;

/// [StorageKeeping] through `navigator.storage` (Halkyon's ADR 0046, D5).
/// Compiled for the web only.
class BrowserStorageKeeping() extends ChangeNotifier implements StorageKeeping {
  @override
  bool? kept;

  /// Asks to keep it, as the page opens: without waiting, as Firefox asks
  /// the person, and the page goes on meanwhile.
  @override
  Future<void> ask() async {
    try {
      kept = (await web.window.navigator.storage.persist().toDart).toDart;
      log('Storage kept: $kept', name: 'Home');
    } on Object catch (error) {
      log('Asking to keep the storage failed: $error', name: 'Home');
      kept ??= false;
    }
    notifyListeners();
  }
}
