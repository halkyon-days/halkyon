import 'package:halkyone_enhydra_flutter/src/core/privacy/enhydra_keys.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_enhydra_flutter/src/core/records/enhydra_records.dart';
import 'package:halkyone_enhydra_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_enhydra_flutter/src/core/sealed/sealed_rows.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/data/dream_payload.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/model/dream.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/model/journal.dart';

/// The dreams the person wrote down (ADR 0038, D14): a record each
/// ([EnhydraRecords]: sealed rows on Serverpod's sync), as the sittings,
/// changed and deleted by the person alone.
/// One that doesn't open here is left out.
class DreamRepository(final EnhydraRecords<Dream> _records) {
  /// The dreams sealed with [keys] on Serverpod's rows in [gateway].
  factory sealed(SealedRowGateway gateway, EnhydraKeys keys) => DreamRepository(
    SealedRows<Dream>(
      gateway,
      keys,
      table: 'dream',
      encode: encodeDream,
      decode: decodeDream,
    ),
  );

  /// Fires when the dreams changed, here or on another device.
  Stream<void> get changes => _records.changes;

  /// Every dream that opens here, the newest night first.
  Future<List<StoredDream>> all() async => [
    for (final record in await _records.all())
      if (record.content case final dream?) (id: record.id, dream: dream),
  ]..sort(newestDreamFirst);

  /// Keeps a new [dream] and returns its ID; throws [KeysMissing] where
  /// this device can't seal.
  Future<String> add(Dream dream) => _records.insert(dream);

  /// Replaces the dream [id] with [dream]; throws [KeysMissing] where this
  /// device can't seal.
  Future<void> update(String id, Dream dream) => _records.update(id, dream);

  /// Keeps [dream] under [id], the one it had where it was exported (ADR
  /// 0075, D4), unless a dream [id] is kept already, read here or not;
  /// whether it was kept now.
  Future<bool> restore(String id, Dream dream) async {
    if (await _records.has(id)) {
      return false;
    }
    await _records.insert(dream, id: id);
    return true;
  }

  /// How many dreams are kept that don't open here.
  Future<int> locked() async =>
      (await _records.all()).where((record) => record.content == null).length;

  /// Deletes the dream [id].
  Future<void> delete(String id) => _records.delete([id]);

  /// Closes what it holds open.
  Future<void> dispose() => _records.dispose();
}
