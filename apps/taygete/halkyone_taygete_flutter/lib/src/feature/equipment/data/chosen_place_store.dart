import 'dart:convert';
import 'dart:io';

/// The place last chosen on this device (ADR 0034, D4), in the person's
/// `place.json`, never synced: where a phone is is the phone's. Without a
/// file (widget tests), kept in memory.
class ChosenPlaceStore([final File? _file]) {
  String? _memory;

  String? read() {
    final file = _file;
    if (file == null) {
      return _memory;
    }
    try {
      return switch (jsonDecode(file.readAsStringSync())) {
        {'id': final String id} => id,
        _ => null,
      };
    } on Object {
      // None yet, or unreadable: as if none was chosen.
      return null;
    }
  }

  Future<void> write(String id) async {
    final file = _file;
    if (file == null) {
      _memory = id;
      return;
    }
    await file.writeAsString(jsonEncode({'id': id}), flush: true);
  }
}
