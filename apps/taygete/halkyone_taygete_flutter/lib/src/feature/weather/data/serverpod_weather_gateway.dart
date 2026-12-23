import 'dart:developer';

import 'package:halkyone_taygete_client/halkyone_taygete_client.dart'
    as protocol;
import 'package:halkyone_taygete_flutter/src/feature/weather/data/weather_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/weather/model/workout_weather.dart';

/// [WeatherGateway] on Taygete's server (`weather`).
class ServerpodWeatherGateway(final protocol.Client _client)
    implements WeatherGateway {
  @override
  Future<List<WeatherHour>> hours({
    required double lat,
    required double lon,
    required DateTime from,
    required DateTime to,
  }) async {
    try {
      return [
        for (final hour in await _client.weather.hours(
          lat: roundedDegrees(lat),
          lon: roundedDegrees(lon),
          from: from.toUtc(),
          to: to.toUtc(),
        ))
          WeatherHour(
            time: hour.time.toUtc(),
            temperature: hour.temperature,
            feelsLike: hour.feelsLike,
            humidity: hour.humidity,
            precipitation: hour.precipitation,
            code: hour.code,
            wind: hour.wind,
            gusts: hour.gusts,
            windFrom: hour.windFrom,
          ),
      ];
    } on protocol.WeatherRefused catch (refused) {
      log('No weather: ${refused.reason}', name: 'Weather');
      throw const WeatherUnavailable();
    } on Exception catch (error) {
      log('No weather: ${error.runtimeType}', name: 'Weather');
      throw const WeatherUnavailable();
    }
  }
}
