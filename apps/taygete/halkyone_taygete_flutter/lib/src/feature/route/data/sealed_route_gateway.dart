import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_rows.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';

/// The person's routes on Serverpod's sync engine (ADR 0030, D44), each
/// sealed with their key for its `route` row (ADR 0030, D7,
/// [SealedRows]).
class SealedRouteGateway(
  final SealedRowGateway _gateway,
  final TaygeteKeys _keys,
) implements RouteGateway {
  late final _rows = SealedRows<RouteContent>(
    _gateway,
    _keys,
    table: 'route',
    encode: encodeRoute,
    decode: decodeRoute,
  );

  @override
  Stream<void> get changes => _rows.changes;

  @override
  Future<List<StoredRoute>> all() async => [
    for (final (:id, :content) in await _rows.all()) StoredRoute(id, content),
  ];

  /// Throws [KeysMissing] where this device can't seal.
  @override
  Future<String> add(RouteContent content, {String? id}) =>
      _rows.insert(content, id: id);

  @override
  Future<void> update(String id, RouteContent content) =>
      _rows.update(id, content);

  @override
  Future<void> delete(String id) => _rows.delete(id);

  @override
  Future<void> dispose() => _rows.dispose();
}
