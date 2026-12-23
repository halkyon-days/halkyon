import 'package:halkyone_taygete_flutter/src/feature/weight/model/weight.dart';

/// Where the person's weights are kept (ADR 0030, D64):
/// sealed rows synced with Serverpod's engine (`SealedWeightGateway`).
abstract interface class WeightGateway() {
  /// Every weight, by when it was made; one that doesn't open here with
  /// its content null.
  Future<List<StoredWeight>> all();

  /// Keeps a new weight and returns its ID. [id] is the one it had where it was
  /// exported (ADR 0075, D4), which nothing is kept under yet.
  Future<String> add(WeightContent content, {String? id});

  /// Replaces the weight [id]'s content; nothing for one gone.
  Future<void> update(String id, WeightContent content);

  Future<void> delete(String id);

  /// Fires when the weights changed, here or on another device.
  Stream<void> get changes;

  /// Closes what it holds open.
  Future<void> dispose();
}
