import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/sealed_strength_plan_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_plan_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_plan.dart';

/// The person's strength plans (ADR 0035), kept by their [StrengthPlanGateway]: sealed
/// rows on Serverpod's engine (ADR 0030, D7).
class StrengthPlanRepository(final StrengthPlanGateway _gateway) {
  /// The strength plans in sealed rows on Serverpod's engine
  /// ([SealedStrengthPlanGateway]).
  factory sealed(SealedRowGateway rows, TaygeteKeys keys) =>
      StrengthPlanRepository(SealedStrengthPlanGateway(rows, keys));

  /// Fires when the strength plans changed, here or on the person's other
  /// devices.
  Stream<void> get changes => _gateway.changes;

  /// Every strength plan, in the order they were made; one that doesn't open
  /// here with its content null.
  Future<List<StoredStrengthPlan>> all() => _gateway.all();

  /// Keeps a new strength plan and returns its id; throws [KeysMissing] where
  /// this device can't seal on Serverpod's engine.
  Future<String> save(StrengthPlanContent content) => _gateway.add(content);

  Future<void> update(String id, StrengthPlanContent content) =>
      _gateway.update(id, content);

  /// Keeps [content] under [id], the one it had where it was exported (ADR
  /// 0075, D4): for an ID nothing is kept under.
  Future<void> restore(String id, StrengthPlanContent content) =>
      _gateway.add(content, id: id);

  Future<void> delete(String id) => _gateway.delete(id);

  /// Closes what it holds open.
  Future<void> dispose() => _gateway.dispose();
}
