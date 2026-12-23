import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_rows.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/data/plan_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/data/plan_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/stored_plan.dart';

/// The person's interval plans on Serverpod's sync engine (ADR 0030, D42), each
/// sealed with their key for its `plan` row (ADR 0030, D7,
/// [SealedRows]).
class SealedPlanGateway(
  final SealedRowGateway _gateway,
  final TaygeteKeys _keys,
) implements PlanGateway {
  late final _rows = SealedRows<PlanContent>(
    _gateway,
    _keys,
    table: 'plan',
    encode: encodePlan,
    decode: decodePlan,
  );

  @override
  Stream<void> get changes => _rows.changes;

  @override
  Future<List<StoredPlan>> all() async => [
    for (final (:id, :content) in await _rows.all()) StoredPlan(id, content),
  ];

  /// Throws [KeysMissing] where this device can't seal.
  @override
  Future<String> add(PlanContent content, {String? id}) =>
      _rows.insert(content, id: id);

  @override
  Future<void> update(String id, PlanContent content) =>
      _rows.update(id, content);

  @override
  Future<void> delete(String id) => _rows.delete(id);

  @override
  Future<void> dispose() => _rows.dispose();
}
