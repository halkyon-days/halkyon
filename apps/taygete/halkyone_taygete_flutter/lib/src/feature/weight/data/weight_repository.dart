import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/data/sealed_weight_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/data/weight_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/model/weight.dart';

/// The weights the person measured (ADR 0030, D64), kept by their [WeightGateway]:
/// sealed rows on Serverpod's engine (ADR 0030, D7).
class WeightRepository(final WeightGateway _gateway) {
  /// The weights in sealed rows on Serverpod's engine
  /// ([SealedWeightGateway]).
  factory sealed(SealedRowGateway rows, TaygeteKeys keys) =>
      WeightRepository(SealedWeightGateway(rows, keys));

  /// Fires when the weights changed, here or on the person's other
  /// devices.
  Stream<void> get changes => _gateway.changes;

  /// Every weight, the earliest first; those that don't open here last,
  /// with their content null.
  Future<List<StoredWeight>> all() async =>
      (await _gateway.all())..sort((a, b) {
        final (first, second) = (a.content, b.content);
        if (first == null || second == null) {
          return first == null && second == null
              ? a.id.compareTo(b.id)
              : (first == null ? 1 : -1);
        }
        return first.at.compareTo(second.at);
      });

  /// Keeps a new weight and returns its id; throws [KeysMissing] where
  /// this device can't seal on Serverpod's engine.
  Future<String> save(WeightContent content) => _gateway.add(content);

  Future<void> update(String id, WeightContent content) =>
      _gateway.update(id, content);

  /// Keeps [content] under [id], the one it had where it was exported (ADR
  /// 0075, D4): for an ID nothing is kept under.
  Future<void> restore(String id, WeightContent content) =>
      _gateway.add(content, id: id);

  Future<void> delete(String id) => _gateway.delete(id);

  /// Closes what it holds open.
  Future<void> dispose() => _gateway.dispose();
}
