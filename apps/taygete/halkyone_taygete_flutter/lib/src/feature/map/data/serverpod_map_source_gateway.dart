import 'package:halkyone_taygete_client/halkyone_taygete_client.dart'
    as protocol;
import 'package:halkyone_taygete_flutter/src/feature/map/data/map_source_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/model/map_source.dart';

/// [MapSourceGateway] on Taygete's server (`map.source`), its answer read
/// as the app's own through the JSON both share (ADR 0080, D3).
class ServerpodMapSourceGateway(final protocol.Client _client)
    implements MapSourceGateway {
  @override
  Future<MapSource> source() async =>
      MapSource.fromJson((await _client.map.source()).toJson());
}
