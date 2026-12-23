import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_rows.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/data/label_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/data/label_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/model/label.dart';

/// The person's labels on Serverpod's sync engine (ADR 0033, D6), each sealed
/// with their key for its row (D5, [SealedRows]).
class SealedLabelGateway(
  final SealedRowGateway _gateway,
  final MyrmexKeys _keys,
) implements LabelGateway {
  late final _rows = SealedRows<LabelContent>(
    _gateway,
    _keys,
    table: 'label',
    encode: encodeLabel,
    decode: decodeLabel,
  );

  @override
  Stream<void> get changes => _rows.changes;

  @override
  Future<List<StoredLabel>> all() async => [
    for (final (:id, :content) in await _rows.all()) StoredLabel(id, content),
  ];

  /// Throws [KeysMissing] where this device can't seal.
  @override
  Future<String> add(LabelContent content) => _rows.insert(content);

  @override
  Future<void> update(String id, LabelContent content) =>
      _rows.update(id, content);

  @override
  Future<void> delete(String id) => _rows.delete([id]);

  @override
  Future<void> dispose() => _rows.dispose();
}
