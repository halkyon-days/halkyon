import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_plan.dart';

/// Where the person's strength plans are kept (ADR 0035):
/// sealed rows synced with Serverpod's engine (`SealedStrengthPlanGateway`).
abstract interface class StrengthPlanGateway() {
  /// Every strength plan, by when it was made; one that doesn't open here with
  /// its content null.
  Future<List<StoredStrengthPlan>> all();

  /// Keeps a new strength plan and returns its ID. [id] is the one it had where it was
  /// exported (ADR 0075, D4), which nothing is kept under yet.
  Future<String> add(StrengthPlanContent content, {String? id});

  /// Replaces the strength plan [id]'s content; nothing for one gone.
  Future<void> update(String id, StrengthPlanContent content);

  Future<void> delete(String id);

  /// Fires when the strength plans changed, here or on another device.
  Stream<void> get changes;

  /// Closes what it holds open.
  Future<void> dispose();
}
