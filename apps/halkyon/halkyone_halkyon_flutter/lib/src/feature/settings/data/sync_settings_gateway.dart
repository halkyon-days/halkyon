import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/feature/settings/data/settings_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [SettingsGateway] on the person's local database, which the sync engine
/// keeps in step with their other devices. The settings are sealed with
/// the person's key where this device holds it ([Privacy], ADR 0019, D2); a
/// row that doesn't open here is left out, so nothing here folds it away.
class SyncSettingsGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncService _sync,
  final Privacy _privacy,
) implements SettingsGateway {
  @override
  Future<List<SettingsRow>> rows() async {
    await _privacy.keys.refresh();
    final readable = <String, ByteData>{};
    final sealed = <String, ByteData>{};
    for (final row in await protocol.PersonSettings.db.find(_db)) {
      if (_privacy.openItem(
            (keyId: row.keyId, nonce: row.nonce, payload: row.payload),
            table: 'person_settings',
            bound: '',
            id: row.id!.uuid,
            item: 'settings:${row.id!.uuid}',
            treeKey: null,
            protected: _privacy.personalProtected,
          )
          case Readable(:final payload)) {
        (row.keyId != null ? sealed : readable)[row.id!.uuid] = payload;
      }
    }
    // The sealed ones as their versions allow, all read together, so one
    // older than another read with it is left out (the final reading of 22
    // Oct).
    return [
      for (final MapEntry(:key, :value) in {
        ...readable,
        ..._privacy.settingsWithoutCounters(sealed),
      }.entries)
        (id: key, payload: value),
    ];
  }

  ByteData _withCounter(String id, ByteData payload, String? keyId) =>
      keyId == null ? payload : _privacy.settingsWithCounter(id, payload);

  @override
  Future<String> insert(ByteData payload) async {
    final id = Privacy.newId();
    final keyId = await _privacy.personalKey();
    final sealed = _privacy.seal(
      _withCounter(id.uuid, payload, keyId),
      keyId: keyId,
      table: 'person_settings',
      bound: '',
      id: id.uuid,
    );
    final row = await protocol.PersonSettings.db.insertRow(
      _db,
      protocol.PersonSettings(
        id: id,
        keyId: sealed.keyId,
        nonce: sealed.nonce,
        payload: sealed.payload,
      ),
    );
    _sync.requestSync();
    return row.id!.uuid;
  }

  @override
  Future<void> updatePayload(String id, ByteData payload) async {
    final row = await protocol.PersonSettings.db.findById(_db, _uuid(id));
    if (row == null) {
      return;
    }
    final keyId = await _privacy.personalKey();
    final sealed = _privacy.seal(
      _withCounter(id, payload, keyId),
      keyId: keyId,
      table: 'person_settings',
      bound: '',
      id: id,
    );
    // Only the named columns change (ADR 0001, rule 1).
    await protocol.PersonSettings.db.updateRow(
      _db,
      row.copyWith(
        keyId: sealed.keyId,
        nonce: sealed.nonce,
        payload: sealed.payload,
      ),
      columns: (t) => [t.keyId, t.nonce, t.payload],
    );
    _sync.requestSync();
  }

  @override
  Future<void> delete(String id) async {
    // Folded away here: never read again, whatever the instance hands back
    // (the final reading of 22 Oct).
    _privacy.foldedSettings(id);
    await protocol.PersonSettings.db.deleteWhere(
      _db,
      where: (t) => t.id.equals(_uuid(id)),
    );
    _sync.requestSync();
  }

  @override
  Future<bool> seals() async {
    try {
      return await _privacy.personalKey() != null;
    } on PrivacyRefused {
      // An account with keys this device doesn't hold: it writes nothing.
      return false;
    }
  }

  @override
  Stream<void> get remoteChanges => _sync.merges;

  /// The id [id] as the database stores it.
  protocol.UuidValue _uuid(String id) => protocol.UuidValue.withValidation(id);
}
