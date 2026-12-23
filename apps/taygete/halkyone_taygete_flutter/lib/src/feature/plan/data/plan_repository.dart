import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/data/plan_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/data/sealed_plan_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/stored_plan.dart';

/// The person's interval plans (ADR 0030, D42), kept by their [PlanGateway]: sealed
/// rows on Serverpod's engine (ADR 0030, D7).
class PlanRepository(final PlanGateway _gateway) {
  /// The interval plans in sealed rows on Serverpod's engine
  /// ([SealedPlanGateway]).
  factory sealed(SealedRowGateway rows, TaygeteKeys keys) =>
      PlanRepository(SealedPlanGateway(rows, keys));

  /// Fires when the interval plans changed, here or on the person's other
  /// devices.
  Stream<void> get changes => _gateway.changes;

  /// Every plan, in the order they were made; one that doesn't open
  /// here with its content null.
  Future<List<StoredPlan>> all() => _gateway.all();

  /// Keeps a new plan and returns its id; throws [KeysMissing] where
  /// this device can't seal on Serverpod's engine.
  Future<String> save(PlanContent content) => _gateway.add(content);

  Future<void> update(String id, PlanContent content) =>
      _gateway.update(id, content);

  /// Keeps [content] under [id], the one it had where it was exported (ADR
  /// 0075, D4): for an ID nothing is kept under.
  Future<void> restore(String id, PlanContent content) =>
      _gateway.add(content, id: id);

  Future<void> delete(String id) => _gateway.delete(id);

  /// Closes what it holds open.
  Future<void> dispose() => _gateway.dispose();
}
