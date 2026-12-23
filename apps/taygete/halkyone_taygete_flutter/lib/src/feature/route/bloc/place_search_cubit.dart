import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/place_search_gateway.dart';
import 'package:latlong2/latlong.dart';

/// The planner's search for places (ADR 0030, D50): asked once the person
/// pauses typing ([pause]), for queries of two characters or more, nearest
/// the map's centre first, in the app's language; an answer to an earlier
/// query dropped once a later one is asked.
class PlaceSearchCubit(
  final PlaceSearchGateway _search, {
  final Duration pause = const Duration(milliseconds: 400),
}) extends Cubit<PlaceSearchState> {
  this : super(const PlaceSearchState());

  /// The fewest characters searched for, as the instance takes.
  static const minQuery = 2;

  Timer? _waiting;

  /// Counts the searches asked, so that only the latest's answer counts.
  var _asked = 0;

  /// Asks whether the instance searches.
  Future<void> open() async {
    final offered = await _search.offered();
    if (!isClosed) {
      emit(state._with(offered: offered));
    }
  }

  /// The person typed [query] with the map at [near]: searched after
  /// [pause], or cleared where it is too short.
  void typed(String query, {LatLng? near, String? language}) {
    _waiting?.cancel();
    final trimmed = query.trim();
    if (trimmed.length < minQuery) {
      _asked++;
      emit(PlaceSearchState(offered: state.offered));
      return;
    }
    emit(state._with(query: trimmed, searching: true));
    _waiting = Timer(
      pause,
      () => unawaited(_find(trimmed, near: near, language: language)),
    );
  }

  /// Clears the query and the places found.
  void clear() => typed('');

  Future<void> _find(String query, {LatLng? near, String? language}) async {
    final asked = ++_asked;
    List<FoundPlace>? places;
    SearchRefusal? refusal;
    try {
      places = await _search.places(query, near: near, language: language);
    } on SearchRefused catch (refused) {
      refusal = refused.reason;
    }
    if (asked != _asked || isClosed) {
      return;
    }
    emit(
      PlaceSearchState(
        offered: state.offered,
        query: query,
        places: places ?? const [],
        refusal: refusal,
      ),
    );
  }

  @override
  Future<void> close() {
    _waiting?.cancel();
    return super.close();
  }
}

final class const PlaceSearchState({
  /// Whether the instance searches; null until asked.
  final bool? offered,

  /// What was searched for; empty for nothing.
  final String query = '',

  /// What it found, nearest the map first.
  final List<FoundPlace> places = const [],

  /// Whether it is waiting for the person to pause, or for the answer.
  final bool searching = false,

  /// Why it found nothing; null: it did, or nothing was asked.
  final SearchRefusal? refusal,
}) with Equatable {
  PlaceSearchState _with({bool? offered, String? query, bool? searching}) =>
      PlaceSearchState(
        offered: offered ?? this.offered,
        query: query ?? this.query,
        places: places,
        searching: searching ?? this.searching,
        refusal: refusal,
      );

  @override
  List<Object?> get props => [offered, query, places, searching, refusal];
}
