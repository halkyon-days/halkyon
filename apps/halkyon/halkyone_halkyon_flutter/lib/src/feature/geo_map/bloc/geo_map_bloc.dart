import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/data/geo_map_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/model/atlas.dart';

/// Loads the bundled maps for what shows them, a card's map [_id] among
/// them: unknown when this app doesn't bundle it.
class GeoMapBloc(final GeoMapRepository _maps, final String _id)
    extends Bloc<GeoMapEvent, GeoMapState> {
  this : super(const GeoMapStateLoading()) {
    on<GeoMapEventStarted>((event, emit) async {
      if (!bundledMaps.containsKey(_id)) {
        emit(const GeoMapStateUnknown());
        return;
      }
      emit(GeoMapStateLoaded(await _maps.atlas()));
    });
  }
}

/// What happens to a map shown.
sealed class const GeoMapEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The map shows: load it.
final class const GeoMapEventStarted() extends GeoMapEvent;

/// A map, as it shows.
sealed class const GeoMapState() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Reading the maps.
final class const GeoMapStateLoading() extends GeoMapState;

/// A map this app doesn't bundle, e.g. one a newer version added.
final class const GeoMapStateUnknown() extends GeoMapState;

/// The maps.
final class const GeoMapStateLoaded(
  /// The bundled maps, as one.
  final Atlas atlas,
) extends GeoMapState {
  @override
  List<Object?> get props => [atlas];
}
