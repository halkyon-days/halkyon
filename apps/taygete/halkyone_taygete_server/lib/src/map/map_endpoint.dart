import 'package:halkyone_taygete_server/src/generated/protocol.dart';
import 'package:halkyone_taygete_server/src/map/instance_map.dart';
import 'package:serverpod/serverpod.dart';

/// The map workouts are drawn on (ADR 0030, D11, D22, D50), for the people
/// signed in: an operator's provider may have its key in the style's
/// address, and the instance's own tiles are theirs alone.
class MapEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// The instance's map source, as its operator sets it, with a key for its
  /// own tiles.
  Future<MapSource> source(Session session) async =>
      InstanceMap.of(session.serverpod).source();
}
