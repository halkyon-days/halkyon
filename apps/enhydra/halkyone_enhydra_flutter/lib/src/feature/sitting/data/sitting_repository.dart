import 'package:halkyone_enhydra_flutter/src/core/privacy/enhydra_keys.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_enhydra_flutter/src/core/records/enhydra_records.dart';
import 'package:halkyone_enhydra_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_enhydra_flutter/src/core/sealed/sealed_rows.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/data/sitting_payload.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/model/sitting.dart';

/// The sittings the person kept (ADR 0038, D7): a record each
/// ([EnhydraRecords]: sealed rows on Serverpod's sync), written once and deleted by the person alone. One that
/// doesn't open here is left out, counting nowhere.
class SittingRepository(final EnhydraRecords<Sitting> _records) {
  /// The sittings sealed with [keys] on Serverpod's rows in [gateway].
  factory sealed(
    SealedRowGateway gateway,
    EnhydraKeys keys,
  ) => SittingRepository(
    SealedRows<Sitting>(
      gateway,
      keys,
      table: 'sitting',
      encode: encodeSitting,
      decode: decodeSitting,
    ),
  );

  /// Fires when the sittings changed, here or on another device.
  Stream<void> get changes => _records.changes;

  /// Every sitting that opens here, the newest first.
  Future<List<StoredSitting>> all() async {
    final opened = [
      for (final record in await _records.all())
        if (record.content case final sitting?)
          (id: record.id, sitting: sitting),
    ]..sort((a, b) => b.sitting.startedAt.compareTo(a.sitting.startedAt));
    return opened;
  }

  /// Keeps [sitting]; throws [KeysMissing] where this device can't seal.
  Future<void> keep(Sitting sitting) async {
    await _records.insert(sitting);
  }

  /// Keeps [sitting] under [id], the one it had where it was exported (ADR
  /// 0075, D4), unless a sitting [id] is kept already, read here or not;
  /// whether it was kept now.
  Future<bool> restore(String id, Sitting sitting) async {
    if (await _records.has(id)) {
      return false;
    }
    await _records.insert(sitting, id: id);
    return true;
  }

  /// How many sittings are kept that don't open here.
  Future<int> locked() async =>
      (await _records.all()).where((record) => record.content == null).length;

  /// Deletes the sitting [id].
  Future<void> delete(String id) => _records.delete([id]);

  /// Closes what it holds open.
  Future<void> dispose() => _records.dispose();
}
