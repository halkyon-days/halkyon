import 'dart:developer';

import 'package:halkyone_taygete_client/halkyone_taygete_client.dart'
    as protocol;
import 'package:halkyone_taygete_flutter/src/feature/route/data/place_search_gateway.dart';
import 'package:latlong2/latlong.dart';

/// [PlaceSearchGateway] on Taygete's server (`search`).
class ServerpodPlaceSearchGateway(final protocol.Client _client)
    implements PlaceSearchGateway {
  @override
  Future<bool> offered() async {
    try {
      return await _client.search.offered();
    } on Object catch (error) {
      log('Search not asked: ${error.runtimeType}', name: 'Routes');
      return false;
    }
  }

  @override
  Future<List<FoundPlace>> places(
    String query, {
    LatLng? near,
    String? language,
  }) async {
    try {
      return [
        for (final place in await _client.search.places(
          query,
          near: near == null
              ? null
              : protocol.RoutePoint(lat: near.latitude, lon: near.longitude),
          language: language,
        ))
          FoundPlace(
            name: place.name,
            detail: place.detail,
            kind: place.kind,
            point: LatLng(place.lat, place.lon),
          ),
      ];
    } on protocol.SearchRefused catch (refused) {
      throw SearchRefused(
        SearchRefusal.values.asNameMap()[refused.reason] ??
            SearchRefusal.unreachable,
      );
    } on Exception catch (error) {
      log('Nothing searched: ${error.runtimeType}', name: 'Routes');
      throw const SearchRefused(SearchRefusal.unreachable);
    }
  }
}
