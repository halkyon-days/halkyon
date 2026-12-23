import 'package:halkyone_myrmex_flutter/src/feature/label/model/label.dart';

/// Where the person's labels are kept (ADR 0033, D6): sealed rows
/// synced with Serverpod's engine (`SealedLabelGateway`).
abstract interface class LabelGateway() {
  /// Every label, by when it was made; one that doesn't open here with its
  /// content null.
  Future<List<StoredLabel>> all();

  /// Keeps a new label and returns its ID.
  Future<String> add(LabelContent content);

  /// Replaces the label [id]'s content.
  Future<void> update(String id, LabelContent content);

  Future<void> delete(String id);

  /// Fires when the labels changed, here or on another device.
  Stream<void> get changes;

  /// Closes what it holds open.
  Future<void> dispose();
}
