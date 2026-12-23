import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_rows.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/data/weight_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/data/weight_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/model/weight.dart';

/// The person's weights on Serverpod's sync engine (ADR 0030, D64), each
/// sealed with their key for its `body_weight` row (ADR 0030, D7,
/// [SealedRows]).
class SealedWeightGateway(
  final SealedRowGateway _gateway,
  final TaygeteKeys _keys,
) implements WeightGateway {
  late final _rows = SealedRows<WeightContent>(
    _gateway,
    _keys,
    table: 'body_weight',
    encode: encodeWeight,
    decode: decodeWeight,
  );

  @override
  Stream<void> get changes => _rows.changes;

  @override
  Future<List<StoredWeight>> all() async => [
    for (final (:id, :content) in await _rows.all()) StoredWeight(id, content),
  ];

  /// Throws [KeysMissing] where this device can't seal.
  @override
  Future<String> add(WeightContent content, {String? id}) =>
      _rows.insert(content, id: id);

  @override
  Future<void> update(String id, WeightContent content) =>
      _rows.update(id, content);

  @override
  Future<void> delete(String id) => _rows.delete(id);

  @override
  Future<void> dispose() => _rows.dispose();
}
