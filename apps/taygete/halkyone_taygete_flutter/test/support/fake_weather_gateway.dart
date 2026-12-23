import 'package:halkyone_taygete_flutter/src/feature/weather/data/weather_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/weather/model/workout_weather.dart';

/// The instance's weather as a test wants it (ADR 0036): [answer] for every
/// span, or [WeatherUnavailable] while [failing]; what it was asked.
class FakeWeatherGateway({var List<WeatherHour> answer = const []})
    implements WeatherGateway {
  bool failing = false;
  final asked = <({double lat, double lon, DateTime from, DateTime to})>[];

  @override
  Future<List<WeatherHour>> hours({
    required double lat,
    required double lon,
    required DateTime from,
    required DateTime to,
  }) async {
    asked.add((lat: lat, lon: lon, from: from, to: to));
    if (failing) {
      throw const WeatherUnavailable();
    }
    return answer;
  }
}
