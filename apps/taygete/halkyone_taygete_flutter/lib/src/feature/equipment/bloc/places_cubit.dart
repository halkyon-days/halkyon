import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/chosen_place_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/place_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';

/// The places the person trains at (ADR 0034), by name, those this device
/// can't open last, read again whenever they change, here or on another
/// device; and the one chosen, remembered on this device (D4): the one last
/// chosen while it is there, else the first.
class PlacesCubit(
  final PlaceRepository _places,
  final ChosenPlaceStore _chosen,
) extends Cubit<PlacesState> {
  this : super(const PlacesState());

  StreamSubscription<void>? _changes;

  Future<void> open() async {
    _changes = _places.changes.listen((_) => unawaited(_read()));
    await _read();
  }

  /// Keeps a new place, chosen from then on, and returns its id.
  Future<String> add(PlaceContent content) async {
    final id = await _places.save(content);
    await choose(id);
    return id;
  }

  Future<void> update(String id, PlaceContent content) =>
      _places.update(id, content);

  Future<void> delete(String id) => _places.delete(id);

  Future<void> choose(String id) async {
    await _chosen.write(id);
    if (!isClosed) {
      emit(state._with(chosen: id));
    }
  }

  Future<void> _read() async {
    final all = await _places.all();
    final opened =
        [
          for (final place in all)
            if (place.content != null) place,
        ]..sort(
          (a, b) => a.content!.name.toLowerCase().compareTo(
            b.content!.name.toLowerCase(),
          ),
        );
    if (!isClosed) {
      emit(
        state._with(
          all: [
            ...opened,
            for (final place in all)
              if (place.content == null) place,
          ],
          chosen: state._chosen ?? _chosen.read(),
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    await super.close();
  }
}

final class const PlacesState({
  final bool loaded = false,
  final List<StoredPlace> all = const [],
  final String? _chosen,
}) with Equatable {
  /// The place chosen: the one last chosen while it opens here, else the
  /// first that does; null while none does.
  StoredPlace? get chosen {
    final open = [
      for (final place in all)
        if (place.content != null) place,
    ];
    return open.where((place) => place.id == _chosen).firstOrNull ??
        open.firstOrNull;
  }

  PlacesState _with({List<StoredPlace>? all, String? chosen}) => PlacesState(
    loaded: loaded || all != null,
    all: all ?? this.all,
    chosen: chosen ?? _chosen,
  );

  @override
  List<Object?> get props => [loaded, all, _chosen];
}
