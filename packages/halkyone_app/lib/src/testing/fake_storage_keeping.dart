import 'package:flutter/foundation.dart';
import 'package:halkyone_app/src/sync/storage_keeping.dart';

/// A browser's [StorageKeeping] whose answers a test sets: [kept] as it
/// stands, [answer] what the next [ask] gives.
class FakeStorageKeeping({
  @override var bool? kept,

  /// What the browser answers when asked.
  var bool answer = true,
}) extends ChangeNotifier implements StorageKeeping {
  /// How often it was asked.
  int asked = 0;

  /// Whether anything listens to it.
  bool get listened => hasListeners;

  @override
  Future<void> ask() async {
    asked++;
    kept = answer;
    notifyListeners();
  }
}
