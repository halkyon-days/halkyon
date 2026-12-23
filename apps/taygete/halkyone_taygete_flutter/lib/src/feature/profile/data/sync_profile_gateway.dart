import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_client/halkyone_taygete_client.dart'
    as protocol;
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_row_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [ProfileRowGateway] on the person's local database, which the sync engine
/// keeps in step with their other devices.
class SyncProfileGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncService _sync,
) implements ProfileRowGateway {
  @override
  Future<Envelope?> read(String id) async => switch (await protocol.Profile.db
      .findById(_db, protocol.UuidValue.withValidation(id))) {
    final row? => (keyId: row.keyId, nonce: row.nonce, payload: row.payload),
    null => null,
  };

  @override
  Future<void> write(String id, Envelope envelope) async {
    final uuid = protocol.UuidValue.withValidation(id);
    if (await protocol.Profile.db.findById(_db, uuid) case final row?) {
      // Only the named columns change (ADR 0001, rule 1).
      await protocol.Profile.db.updateRow(
        _db,
        row.copyWith(
          keyId: envelope.keyId,
          nonce: envelope.nonce,
          payload: envelope.payload,
        ),
        columns: (t) => [t.keyId, t.nonce, t.payload],
      );
    } else {
      await protocol.Profile.db.insertRow(
        _db,
        protocol.Profile(
          id: uuid,
          keyId: envelope.keyId,
          nonce: envelope.nonce,
          payload: envelope.payload,
        ),
      );
    }
    _sync.requestSync();
  }

  @override
  Stream<void> get remoteChanges => _sync.merges;
}
