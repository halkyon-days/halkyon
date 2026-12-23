import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/data/filter_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/data/sealed_filter_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/model/saved_filter.dart';

/// The person's filters (ADR 0033, D35), kept by their [FilterGateway]: sealed
/// rows on Serverpod's engine.
class FilterRepository(final FilterGateway _gateway) {
  /// The filters in sealed rows on Serverpod's engine ([SealedFilterGateway]).
  factory sealed(SealedRowGateway rows, MyrmexKeys keys) =>
      FilterRepository(SealedFilterGateway(rows, keys));

  /// Fires when the filters changed, here or on another device.
  Stream<void> get changes => _gateway.changes;

  /// Every filter, by when it was made.
  Future<List<StoredFilter>> all() => _gateway.all();

  /// Keeps a new filter and returns its ID; throws [KeysMissing] where this
  /// device can't seal on Serverpod's engine.
  Future<String> add(FilterContent content) => _gateway.add(content);

  Future<void> update(String id, FilterContent content) =>
      _gateway.update(id, content);

  Future<void> delete(String id) => _gateway.delete(id);

  /// Closes what it holds open.
  Future<void> dispose() => _gateway.dispose();
}
