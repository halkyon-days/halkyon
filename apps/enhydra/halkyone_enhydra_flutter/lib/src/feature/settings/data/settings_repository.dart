import 'package:halkyone_enhydra_flutter/src/core/privacy/enhydra_keys.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_enhydra_flutter/src/core/records/enhydra_records.dart';
import 'package:halkyone_enhydra_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_enhydra_flutter/src/core/sealed/sealed_rows.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/data/settings_payload.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/model/enhydra_settings.dart';

/// The person's settings of Enhydra's (ADR 0038, D7): one record, under an
/// ID every device of theirs writes alike ([EnhydraRecords.idOf],
/// keyed by the account as the Inbox's), sealed with their key, made the
/// first time
/// anything is set. None kept, or one that doesn't open here, reads as at
/// first.
class SettingsRepository(final EnhydraRecords<EnhydraSettings> _records) {
  /// The settings sealed with [keys] on Serverpod's rows in [gateway].
  factory sealed(
    SealedRowGateway gateway,
    EnhydraKeys keys,
  ) => SettingsRepository(
    SealedRows<EnhydraSettings>(
      gateway,
      keys,
      table: 'meditate_settings',
      encode: encodeSettings,
      decode: decodeSettings,
    ),
  );

  /// The record's ID; throws [KeysMissing] without the account's keys.
  String get id => _records.idOf(const ['settings']);

  /// Fires when the settings changed, here or on another device.
  Stream<void> get changes => _records.changes;

  /// The settings as kept, or as at first.
  Future<EnhydraSettings> read() async {
    final records = await _records.all();
    if (!_records.readable) {
      return const EnhydraSettings();
    }
    final id = this.id;
    return records.where((record) => record.id == id).firstOrNull?.content ??
        const EnhydraSettings();
  }

  /// The settings as kept, where any are and open here; null where nothing
  /// was ever set: what an export holds, and what an import leaves alone
  /// (ADR 0075, D3, D4).
  Future<EnhydraSettings?> kept() async {
    final records = await _records.all();
    if (!_records.readable) {
      return null;
    }
    final id = this.id;
    return records.where((record) => record.id == id).firstOrNull?.content;
  }

  /// Whether settings are kept, opening here or not; throws [KeysMissing]
  /// without the account's keys.
  Future<bool> areKept() => _records.has(id);

  /// Keeps [settings]; throws [KeysMissing] where this device can't seal.
  Future<void> write(EnhydraSettings settings) async {
    final id = this.id;
    if (await _records.has(id)) {
      await _records.update(id, settings);
    } else {
      await _records.insert(settings, id: id);
    }
  }

  /// Closes what it holds open.
  Future<void> dispose() => _records.dispose();
}
