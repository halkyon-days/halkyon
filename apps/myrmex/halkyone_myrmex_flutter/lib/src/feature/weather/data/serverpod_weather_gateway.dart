import 'dart:developer';

import 'package:halkyone_myrmex_client/halkyone_myrmex_client.dart' as protocol;
import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/data/weather_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/model/forecast.dart';

/// [WeatherGateway] on Todo's server (`weather`).
class InstanceWeather(final protocol.Client _client) implements WeatherGateway {
  @override
  Future<bool> offered() async {
    try {
      return await _client.weather.offered();
    } on Object {
      return false;
    }
  }

  @override
  Future<List<ForecastHour>> forecast(LatLon place) async {
    final (:lat, :lon) = roundedPlace(place.lat, place.lon);
    try {
      return [
        for (final hour in await _client.weather.forecast(lat: lat, lon: lon))
          ForecastHour(
            time: hour.time.toUtc(),
            temperature: hour.temperature,
            precipitation: hour.precipitation,
            precipitationChance: hour.precipitationChance,
            code: hour.code,
            wind: hour.wind,
            gusts: hour.gusts,
          ),
      ];
    } on protocol.WeatherRefused catch (refused) {
      log('No forecast: ${refused.reason}', name: 'Weather');
      throw const WeatherUnavailable();
    } on Exception catch (error) {
      log('No forecast: ${error.runtimeType}', name: 'Weather');
      throw const WeatherUnavailable();
    }
  }
}
