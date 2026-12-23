import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_rows.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_plan_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_plan.dart';

/// The person's strength plans on Serverpod's sync engine (ADR 0035), each
/// sealed with their key for its `strength_plan` row (ADR 0030, D7,
/// [SealedRows]).
class SealedStrengthPlanGateway(
  final SealedRowGateway _gateway,
  final TaygeteKeys _keys,
) implements StrengthPlanGateway {
  late final _rows = SealedRows<StrengthPlanContent>(
    _gateway,
    _keys,
    table: 'strength_plan',
    encode: encodeStrengthPlan,
    decode: decodeStrengthPlan,
  );

  @override
  Stream<void> get changes => _rows.changes;

  @override
  Future<List<StoredStrengthPlan>> all() async => [
    for (final (:id, :content) in await _rows.all())
      StoredStrengthPlan(id, content),
  ];

  /// Throws [KeysMissing] where this device can't seal.
  @override
  Future<String> add(StrengthPlanContent content, {String? id}) =>
      _rows.insert(content, id: id);

  @override
  Future<void> update(String id, StrengthPlanContent content) =>
      _rows.update(id, content);

  @override
  Future<void> delete(String id) => _rows.delete(id);

  @override
  Future<void> dispose() => _rows.dispose();
}
