import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_rows.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/data/settings_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/data/settings_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/model/myrmex_settings.dart';

/// The person's settings on Serverpod's sync engine (ADR 0033, D17): one row,
/// sealed with their key for its row (D5, [SealedRows]), under an ID keyed by
/// the account as the Inbox's, so every device of theirs writes the same one.
class SealedSettingsGateway(
  final SealedRowGateway _gateway,
  final MyrmexKeys _keys,
) implements SettingsGateway {
  late final _rows = SealedRows<MyrmexSettings>(
    _gateway,
    _keys,
    table: 'todo_settings',
    encode: encodeSettings,
    decode: decodeSettings,
  );

  /// The row's ID; throws [KeysMissing] without the account's keys.
  String get id => _rows.keys.rowId('todo/settings');

  @override
  Stream<void> get changes => _rows.changes;

  @override
  Future<MyrmexSettings> read() async {
    final rows = await _rows.all();
    if (!_rows.keys.unlocked) {
      return const MyrmexSettings();
    }
    final id = this.id;
    return rows.where((row) => row.id == id).firstOrNull?.content ??
        const MyrmexSettings();
  }

  /// Throws [KeysMissing] where this device can't seal.
  @override
  Future<void> write(MyrmexSettings settings) async {
    final id = this.id;
    if (await _rows.has(id)) {
      await _rows.update(id, settings);
    } else {
      await _rows.insert(settings, id: id);
    }
  }

  @override
  Future<void> dispose() => _rows.dispose();
}
