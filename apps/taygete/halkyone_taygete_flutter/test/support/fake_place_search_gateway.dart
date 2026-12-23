import 'package:halkyone_taygete_flutter/src/feature/route/data/place_search_gateway.dart';
import 'package:latlong2/latlong.dart';

/// [PlaceSearchGateway] finding [found] for every query, or refusing with
/// [refusal]; what was asked listed.
class FakePlaceSearchGateway({
  var bool isOffered = true,
  var List<FoundPlace> found = const [],
  var SearchRefusal? refusal,
}) implements PlaceSearchGateway {
  final asked = <({String query, LatLng? near, String? language})>[];

  @override
  Future<bool> offered() async => isOffered;

  @override
  Future<List<FoundPlace>> places(
    String query, {
    LatLng? near,
    String? language,
  }) async {
    asked.add((query: query, near: near, language: language));
    if (refusal case final refusal?) {
      throw SearchRefused(refusal);
    }
    return found;
  }
}
