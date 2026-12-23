import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/sealed_route_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';

/// The person's routes (ADR 0030, D44), kept by their [RouteGateway]: sealed
/// rows on Serverpod's engine (ADR 0030, D7).
class RouteRepository(final RouteGateway _gateway) {
  /// The routes in sealed rows on Serverpod's engine
  /// ([SealedRouteGateway]).
  factory sealed(SealedRowGateway rows, TaygeteKeys keys) =>
      RouteRepository(SealedRouteGateway(rows, keys));

  /// Fires when the routes changed, here or on the person's other
  /// devices.
  Stream<void> get changes => _gateway.changes;

  /// Every route, in the order they were made; one that doesn't open
  /// here with its content null.
  Future<List<StoredRoute>> all() => _gateway.all();

  /// Keeps a new route and returns its id; throws [KeysMissing] where
  /// this device can't seal on Serverpod's engine.
  Future<String> save(RouteContent content) => _gateway.add(content);

  Future<void> update(String id, RouteContent content) =>
      _gateway.update(id, content);

  /// Keeps [content] under [id], the one it had where it was exported (ADR
  /// 0075, D4): for an ID nothing is kept under.
  Future<void> restore(String id, RouteContent content) =>
      _gateway.add(content, id: id);

  Future<void> delete(String id) => _gateway.delete(id);

  /// Closes what it holds open.
  Future<void> dispose() => _gateway.dispose();
}
