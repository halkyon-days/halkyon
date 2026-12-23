import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_rows.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/data/filter_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/data/filter_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/model/saved_filter.dart';

/// The person's filters on Serverpod's sync engine (ADR 0033, D35), each sealed
/// with their key for its row (D5, [SealedRows]).
class SealedFilterGateway(
  final SealedRowGateway _gateway,
  final MyrmexKeys _keys,
) implements FilterGateway {
  late final _rows = SealedRows<FilterContent>(
    _gateway,
    _keys,
    table: 'saved_filter',
    encode: encodeFilter,
    decode: decodeFilter,
  );

  @override
  Stream<void> get changes => _rows.changes;

  @override
  Future<List<StoredFilter>> all() async => [
    for (final (:id, :content) in await _rows.all()) StoredFilter(id, content),
  ];

  /// Throws [KeysMissing] where this device can't seal.
  @override
  Future<String> add(FilterContent content) => _rows.insert(content);

  @override
  Future<void> update(String id, FilterContent content) =>
      _rows.update(id, content);

  @override
  Future<void> delete(String id) => _rows.delete([id]);

  @override
  Future<void> dispose() => _rows.dispose();
}
