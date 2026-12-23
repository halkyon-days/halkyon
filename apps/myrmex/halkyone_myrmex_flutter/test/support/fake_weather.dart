import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/data/weather_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/model/forecast.dart';

/// Forecasts as the instance would give them (ADR 0033, D40): the hours
/// [forecasts] holds for a place, none for one it doesn't (refused); and
/// each place asked for.
class FakeWeather() implements WeatherGateway {
  final forecasts = <LatLon, List<ForecastHour>>{};
  final asked = <LatLon>[];
  bool isOffered = true;

  @override
  Future<bool> offered() async => isOffered;

  @override
  Future<List<ForecastHour>> forecast(LatLon place) async {
    asked.add(place);
    return forecasts[place] ?? (throw const WeatherUnavailable());
  }
}
