import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';

/// Where the person's routes are kept (ADR 0030, D44):
/// sealed rows synced with Serverpod's engine (`SealedRouteGateway`).
abstract interface class RouteGateway() {
  /// Every route, by when it was made; one that doesn't open here with
  /// its content null.
  Future<List<StoredRoute>> all();

  /// Keeps a new route and returns its ID. [id] is the one it had where it was
  /// exported (ADR 0075, D4), which nothing is kept under yet.
  Future<String> add(RouteContent content, {String? id});

  /// Replaces the route [id]'s content; nothing for one gone.
  Future<void> update(String id, RouteContent content);

  Future<void> delete(String id);

  /// Fires when the routes changed, here or on another device.
  Stream<void> get changes;

  /// Closes what it holds open.
  Future<void> dispose();
}
