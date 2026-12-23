import 'dart:convert';
import 'dart:developer';

import 'package:halkyone_core/halkyone_core.dart' show StoredDocument;

/// The studyset the person reads for in the reading companion (Halkyon's
/// ADR 0047, D13), kept on this browser on the person's shelf
/// (`companion.json`), as a studyset's tab is: read once as their data
/// opens, written as it is chosen. One that can't be read counts as none.
class ChosenStudyset(final StoredDocument _document) {
  String? _id;

  /// Reads what was chosen, before the sidebar shows.
  Future<void> open() async {
    try {
      final text = await _document.read();
      _id = switch (text == null ? null : jsonDecode(text)) {
        {'studyset': final String id} => id,
        _ => null,
      };
    } on Object catch (error) {
      log('The chosen studyset is unreadable', name: 'Companion', error: error);
      _id = null;
    }
  }

  /// The studyset's id; null while none was chosen.
  String? get id => _id;

  /// Keeps [id] as the studyset chosen.
  Future<void> choose(String id) {
    _id = id;
    return _document.write(jsonEncode({'studyset': id}));
  }
}
