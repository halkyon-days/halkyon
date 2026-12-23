import 'package:halkyone_myrmex_client/halkyone_myrmex_client.dart' as protocol;
import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/place_search_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';

/// The instance's search (D32), on Todo's server (`search`), which leaves
/// out what is no place to go itself.
class InstancePlaceSearch({
  required final Future<bool> Function() asked,
  required final Future<List<protocol.Place>> Function(
    String query,
    protocol.PlacePoint? near,
    String? language,
  )
  find,
  required final Future<protocol.Nearby> Function(
    protocol.PlacePoint at,
    String? language,
  )
  nearby,
}) implements PlaceSearchGateway {
  factory of(protocol.Client client) => InstancePlaceSearch(
    asked: client.search.offered,
    find: (query, near, language) =>
        client.search.places(query, near: near, language: language),
    nearby: (at, language) => client.search.nearby(at, language: language),
  );

  @override
  Future<bool> offered() async {
    try {
      return await asked();
    } on Object {
      return false;
    }
  }

  @override
  Future<List<TaskLocation>> search(
    String query, {
    LatLon? near,
    String? language,
  }) async {
    final places = await find(
      query,
      switch (near) {
        final at? => protocol.PlacePoint(lat: at.lat, lon: at.lon),
        null => null,
      },
      language,
    );
    return [for (final place in places) _location(place)];
  }

  @override
  Future<PlacesAround> around(LatLon point, {String? language}) async {
    final found = await nearby(
      protocol.PlacePoint(lat: point.lat, lon: point.lon),
      language,
    );
    return PlacesAround(
      spot: switch (found.spot) {
        final spot? => _location(spot),
        null => null,
      },
      places: [for (final place in found.places) _location(place)],
    );
  }

  TaskLocation _location(protocol.Place place) => TaskLocation(
    name: place.name,
    lat: place.lat,
    lon: place.lon,
    address: place.detail ?? '',
    osmType: place.osmType,
    osmId: place.osmId,
    kind: place.osmValue ?? place.kind,
  );
}
