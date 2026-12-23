import 'package:halkyone_myrmex_server/src/generated/protocol.dart';
import 'package:halkyone_myrmex_server/src/search/place_search.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// Places found by the instance's Photon (ADR 0033, D32), for those signed
/// in: Photon has no sign-in of its own, so the server alone reaches it.
/// Neither the query nor the places are kept or logged, and a task's location
/// stays in its sealed payload. Refusals are `SearchRefused`.
class SearchEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// Whether the instance searches for places.
  Future<bool> offered(Session session) async =>
      PlaceSearch.of(session.serverpod).finder != null;

  /// The places [query] finds, nearest [near] first (the map's centre, or
  /// the person), named in [language] (`en`, `de`; else each its own name).
  /// Refused where the instance has no Photon or it fails, for a query of
  /// fewer than `PlaceSearch.minQuery` or more than `PlaceSearch.maxQuery`
  /// characters, and beyond `PlaceSearch.perMinute` searches a minute.
  Future<List<Place>> places(
    Session session,
    String query, {
    PlacePoint? near,
    String? language,
  }) => PlaceSearch.of(session.serverpod).places(
    session.authenticated!.authUserId,
    query,
    near: near,
    language: language,
  );

  /// What is around [at], a point on the map, named in [language]: the
  /// address that names a pin and the places to go to. Refused as [places]
  /// is, and counted among its searches; the point is neither kept nor
  /// logged.
  Future<Nearby> nearby(
    Session session,
    PlacePoint at, {
    String? language,
  }) => PlaceSearch.of(
    session.serverpod,
  ).nearby(session.authenticated!.authUserId, at, language: language);
}
