import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/bloc/geo_map_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/data/geo_map_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/model/atlas.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Shows what [builder] makes of the bundled maps once they are read: a
/// spinner until then, and a note when the map [mapId] a card names is one
/// this app version doesn't have.
class const MapOf({
  /// What shows the maps.
  required final Widget Function(BuildContext context, Atlas atlas) builder,

  /// The map a card names; the world's countries, which hold every other,
  /// for a question being written.
  final String mapId = worldMapId,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey(mapId),
    create: (context) =>
        GeoMapBloc(Dependencies.of(context).maps, mapId)
          ..add(const GeoMapEventStarted()),
    child: BlocBuilder<GeoMapBloc, GeoMapState>(
      builder: (context, state) => switch (state) {
        GeoMapStateLoading() => const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: AppLoadingIndicator()),
        ),
        GeoMapStateUnknown() => Text(AppLocalizations.of(context).mapUnknown),
        GeoMapStateLoaded(:final atlas) => builder(context, atlas),
      },
    ),
  );
}
