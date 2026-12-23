import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/model/forecast.dart';

/// No forecast came: the instance refused it (switched off, too often) or
/// couldn't be asked.
final class const WeatherUnavailable() implements Exception;

/// A place's forecast through the instance (ADR 0033, D40, as Taygete's ADR
/// 0036, D1), so that Open-Meteo never sees the person's address.
abstract interface class WeatherGateway() {
  /// Whether the instance gives forecasts; false where it can't be asked.
  Future<bool> offered();

  /// The hours of the coming days at [place], which leaves the device
  /// rounded to about a kilometre; [WeatherUnavailable] where none came.
  Future<List<ForecastHour>> forecast(LatLon place);
}

/// Gives no forecast, where none is given (tests that don't say).
class const NoWeather() implements WeatherGateway {
  @override
  Future<bool> offered() async => false;

  @override
  Future<List<ForecastHour>> forecast(LatLon place) async =>
      throw const WeatherUnavailable();
}
