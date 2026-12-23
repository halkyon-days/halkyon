import 'dart:convert';
import 'dart:developer';

import 'package:halkyone_core/halkyone_core.dart';

/// What sync keeps for a person on the device: how many of their changes
/// haven't reached the server yet, and whether a sync ever went through
/// here (before it has, an empty library may be on its way).
typedef KeptSync = ({int pending, bool synced});

/// Where the device keeps [KeptSync], so it outlives the app.
abstract interface class PendingChangesStore() {
  /// What is kept: none pending and never synced when there is nothing or
  /// it can't be read.
  Future<KeptSync> read();

  /// Keeps [kept].
  Future<void> write(KeptSync kept);
}

/// [PendingChangesStore] as a JSON document on the person's shelf
/// (`sync_pending.json`).
class DocumentPendingChangesStore(final StoredDocument _document)
    implements PendingChangesStore {
  @override
  Future<KeptSync> read() async {
    try {
      final text = await _document.read();
      if (text == null) {
        return (pending: 0, synced: false);
      }
      return switch (jsonDecode(text)) {
        // A document from before `synced` was kept is a device's that synced.
        {'pending': final int count} && final json when count >= 0 => (
          pending: count,
          synced: json['synced'] != false,
        ),
        _ => (pending: 0, synced: true),
      };
    } on DocumentStorageException {
      return (pending: 0, synced: false);
    } on FormatException catch (error) {
      log('The pending changes are unreadable', name: 'Sync', error: error);
      return (pending: 0, synced: true);
    }
  }

  @override
  Future<void> write(KeptSync kept) => _document.write(
    jsonEncode({'pending': kept.pending, 'synced': kept.synced}),
  );
}
