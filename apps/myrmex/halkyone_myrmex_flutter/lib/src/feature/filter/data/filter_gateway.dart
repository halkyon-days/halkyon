import 'package:halkyone_myrmex_flutter/src/feature/filter/model/saved_filter.dart';

/// Where the person's filters are kept (ADR 0033, D6): sealed rows
/// synced with Serverpod's engine (`SealedFilterGateway`).
abstract interface class FilterGateway() {
  /// Every filter, by when it was made; one that doesn't open here with its
  /// content null.
  Future<List<StoredFilter>> all();

  /// Keeps a new filter and returns its ID.
  Future<String> add(FilterContent content);

  /// Replaces the filter [id]'s content.
  Future<void> update(String id, FilterContent content);

  Future<void> delete(String id);

  /// Fires when the filters changed, here or on another device.
  Stream<void> get changes;

  /// Closes what it holds open.
  Future<void> dispose();
}
