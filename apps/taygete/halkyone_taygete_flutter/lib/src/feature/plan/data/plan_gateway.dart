import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/stored_plan.dart';

/// Where the person's interval plans are kept (ADR 0030, D42):
/// sealed rows synced with Serverpod's engine (`SealedPlanGateway`).
abstract interface class PlanGateway() {
  /// Every plan, by when it was made; one that doesn't open here with
  /// its content null.
  Future<List<StoredPlan>> all();

  /// Keeps a new plan and returns its ID. [id] is the one it had where it was
  /// exported (ADR 0075, D4), which nothing is kept under yet.
  Future<String> add(PlanContent content, {String? id});

  /// Replaces the plan [id]'s content; nothing for one gone.
  Future<void> update(String id, PlanContent content);

  Future<void> delete(String id);

  /// Fires when the interval plans changed, here or on another device.
  Stream<void> get changes;

  /// Closes what it holds open.
  Future<void> dispose();
}
