import 'dart:convert';
import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:halkyone_core/halkyone_core.dart' show StoredDocument;

/// The projects whose sub-projects are folded away in Browse and the
/// sidebar (decided by the developer, 10 Nov 2026): kept per device, in the
/// person's shelf, as how a list shows is the device's matter, neither
/// sealed nor synced. Written to [_document], where there is one, at every
/// change; for this session alone without.
class FoldedProjects([final StoredDocument? _document]) extends ChangeNotifier {
  final _folded = <String>{};

  /// Opens what [document] holds; nothing folded where it can't be read.
  static Future<FoldedProjects> open(StoredDocument document) async {
    final folded = FoldedProjects(document);
    try {
      if (await document.read() case final text?) {
        final json = jsonDecode(text);
        if (json is List<Object?>) {
          folded._folded.addAll(json.whereType<String>());
        }
      }
    } on Object catch (error) {
      log('Folds not read: ${error.runtimeType}', name: 'Projects');
    }
    return folded;
  }

  /// Whether the project [id]'s sub-projects are folded away.
  bool isFolded(String id) => _folded.contains(id);

  /// Folds the project [id]'s sub-projects away, or shows them again, and
  /// keeps it.
  Future<void> toggle(String id) async {
    if (!_folded.remove(id)) {
      _folded.add(id);
    }
    notifyListeners();
    try {
      await _document?.write(jsonEncode([..._folded]));
    } on Object catch (error) {
      log('Folds not kept: ${error.runtimeType}', name: 'Projects');
    }
  }
}
