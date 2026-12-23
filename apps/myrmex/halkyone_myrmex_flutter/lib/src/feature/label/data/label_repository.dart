import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/data/label_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/data/sealed_label_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/model/label.dart';

/// The person's labels (ADR 0033, D6), kept by their [LabelGateway]: sealed
/// rows on Serverpod's engine. A task naming a label gone shows without it.
class LabelRepository(final LabelGateway _gateway) {
  /// The labels in sealed rows on Serverpod's engine ([SealedLabelGateway]).
  factory sealed(SealedRowGateway rows, MyrmexKeys keys) =>
      LabelRepository(SealedLabelGateway(rows, keys));

  /// Fires when the labels changed, here or on another device.
  Stream<void> get changes => _gateway.changes;

  /// Every label, by when it was made.
  Future<List<StoredLabel>> all() => _gateway.all();

  /// Keeps a new label and returns its ID; throws [KeysMissing] where this
  /// device can't seal on Serverpod's engine.
  Future<String> add(LabelContent content) => _gateway.add(content);

  Future<void> update(String id, LabelContent content) =>
      _gateway.update(id, content);

  Future<void> delete(String id) => _gateway.delete(id);

  /// Closes what it holds open.
  Future<void> dispose() => _gateway.dispose();
}
