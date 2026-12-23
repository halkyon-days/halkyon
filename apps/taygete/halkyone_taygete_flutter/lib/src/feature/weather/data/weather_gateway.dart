import 'package:halkyone_taygete_flutter/src/feature/weather/model/workout_weather.dart';

/// No weather came: the instance refused it (switched off, too often) or
/// couldn't be asked.
final class const WeatherUnavailable() implements Exception;

/// A workout's weather through the instance (ADR 0036, D1).
abstract interface class WeatherGateway() {
  /// The hours from [from] to [to] at [lat], [lon], which leave the phone
  /// rounded to about a kilometre (D2); [WeatherUnavailable] where none
  /// came.
  Future<List<WeatherHour>> hours({
    required double lat,
    required double lon,
    required DateTime from,
    required DateTime to,
  });
}

/// Degrees of latitude or longitude to two decimals, about a kilometre (D2).
double roundedDegrees(double degrees) => (degrees * 100).round() / 100;
