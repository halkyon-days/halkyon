import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/model/map_source.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/widget/map_tiles.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/bloc/routes_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/widget/route_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// The person's routes with a way to draw, each its planned way, else its
/// waypoints, by its id.
List<({String id, RouteContent content, List<LatLng> points})> drawnRoutes(
  RoutesState state,
) => [
  for (final route in state.visible)
    if (route.content case final content?)
      if (content.planned?.points ?? content.waypoints case final points
          when points.length > 1)
        (id: route.id, content: content, points: points),
];

/// Every route on the instance's map, as the Maps tab shows them (ADR 0030,
/// D60): the camera fitting them all, one tapped opening its planner; the
/// lines without tiles where the instance's map source can't be asked.
class const RoutesMap({super.key}) extends StatefulWidget {
  @override
  State<RoutesMap> createState() => _RoutesMapState();
}

class _RoutesMapState() extends State<RoutesMap> {
  late final Future<MapSource?> _source = PersonScope.of<TaygetePerson>(
    context,
  ).maps.source();

  /// Where a line was last hit, so that a tap knows which.
  final _hit = LayerHitNotifier<Object>(null);

  @override
  void dispose() {
    _hit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final taygete = PersonScope.of<TaygetePerson>(context);
    final routes = drawnRoutes(context.watch<RoutesCubit>().state);
    final all = [for (final route in routes) ...route.points];
    return FutureBuilder(
      future: _source,
      builder: (context, snapshot) => FlutterMap(
        // Fitted again as routes come and go.
        key: ValueKey({for (final route in routes) route.id}.join(' ')),
        options: MapOptions(
          maxZoom: mapMaxZoom,
          initialCameraFit: CameraFit.coordinates(
            coordinates: all,
            padding: const EdgeInsets.all(32),
            maxZoom: 16,
          ),
          interactionOptions: const InteractionOptions(
            flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
          ),
        ),
        children: [
          if (snapshot.data case final source?) taygete.mapTiles(source),
          GestureDetector(
            onTap: () {
              final id = _hit.value?.hitValues.firstOrNull;
              if (id == null) {
                return;
              }
              for (final route in routes) {
                if (route.id == id) {
                  openRouteScreen(context, route.content, id: route.id);
                }
              }
            },
            child: PolylineLayer(
              hitNotifier: _hit,
              // A finger's width: the lines are 4 wide.
              minimumHitbox: 20,
              polylines: [
                for (final route in routes)
                  Polyline<Object>(
                    points: route.points,
                    hitValue: route.id,
                    // Cobalt in either theme: the map's colours are the
                    // source's, not the app's.
                    color: PaletteColor.cobalt.background,
                    strokeWidth: 4,
                  ),
              ],
            ),
          ),
          if (snapshot.data case final source?) mapAttribution(context, source),
        ],
      ),
    );
  }
}
