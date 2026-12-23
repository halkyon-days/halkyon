import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/data/weather_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/model/forecast.dart';

/// The forecasts held (ADR 0033, D40): each place's hours, by its position
/// rounded ([roundedPlace]).
final class const ForecastState({
  final Map<LatLon, List<ForecastHour>> forecasts = const {},
}) with Equatable {
  /// The forecast for [place]; none where none is held.
  List<ForecastHour>? at(TaskLocation place) =>
      forecasts[roundedPlace(place.lat, place.lon)];

  @override
  List<Object?> get props => [forecasts];
}

/// The most places forecasts are asked for: a person's own place, else
/// those of their tasks tied to the weather.
const maxForecastPlaces = 10;

/// The places [state] needs forecasts for (D40): the one set in Settings,
/// else the first place of each open task with a date tied to the weather,
/// [maxForecastPlaces] at most.
Set<LatLon> forecastPlaces(MyrmexState state) {
  if (state.settings.weatherPlace case final place?) {
    return {roundedPlace(place.lat, place.lon)};
  }
  return {
    for (final task in state.tasks)
      if (task.content case final content
          when !content.completed &&
              content.date != null &&
              !(content.weather?.isEmpty ?? true))
        if (content.locations.firstOrNull case final place?)
          roundedPlace(place.lat, place.lon),
  }.take(maxForecastPlaces).toSet();
}

/// The place [content]'s forecast is for (D40): the person's own, else its
/// first place; none without either.
TaskLocation? forecastPlaceOf(MyrmexState state, TaskContent content) =>
    state.settings.weatherPlace ?? content.locations.firstOrNull;

/// Follows the forecasts of the places [forecastPlaces] names (D40): asked
/// for as a place is followed, every hour while the app is open ([start])
/// and when a list is pulled down ([refresh]); held in memory alone.
class ForecastCubit(final WeatherGateway _weather)
    extends Cubit<ForecastState> {
  this : super(const ForecastState());

  var _places = <LatLon>{};
  Timer? _hourly;

  /// Asks for every forecast again every hour, until closed.
  void start() {
    _hourly?.cancel();
    _hourly = Timer.periodic(const Duration(hours: 1), (_) => refresh());
  }

  /// Follows [places]: a new one's forecast is asked for, one no longer
  /// followed forgotten.
  Future<void> follow(Set<LatLon> places) async {
    final fresh = places.difference(_places);
    _places = places;
    if (state.forecasts.keys.any((place) => !places.contains(place))) {
      _emit({
        for (final MapEntry(:key, :value) in state.forecasts.entries)
          if (places.contains(key)) key: value,
      });
    }
    await Future.wait([for (final place in fresh) _fetch(place)]);
  }

  /// Asks for every forecast followed again.
  Future<void> refresh() async {
    await Future.wait([for (final place in _places) _fetch(place)]);
  }

  Future<void> _fetch(LatLon place) async {
    final List<ForecastHour> hours;
    try {
      hours = await _weather.forecast(place);
    } on WeatherUnavailable {
      // The last forecast stays, where there was one.
      return;
    }
    if (!isClosed && _places.contains(place)) {
      _emit({...state.forecasts, place: hours});
    }
  }

  void _emit(Map<LatLon, List<ForecastHour>> forecasts) {
    if (!isClosed) {
      emit(ForecastState(forecasts: forecasts));
    }
  }

  @override
  Future<void> close() {
    _hourly?.cancel();
    return super.close();
  }
}
