import 'package:halkyone_taygete_server/src/generated/protocol.dart';
import 'package:halkyone_taygete_server/src/weather/workout_weather.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// A workout's weather from Open-Meteo (ADR 0036), for those signed in: the
/// server asks in their place, so Open-Meteo never sees their address.
/// Neither the place nor the weather is kept or logged. Refusals are
/// `WeatherRefused`.
class WeatherEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// Whether the instance answers the weather.
  Future<bool> offered(Session session) async =>
      WorkoutWeather.of(session.serverpod).source != null;

  /// The hours from [from] to [to] at [lat], [lon] (rounded to about a
  /// kilometre). Refused where the operator switched the weather off, for a
  /// place off the earth, a span empty, longer than `WorkoutWeather.maxSpan`,
  /// before 1940 or more than a day ahead, beyond `WorkoutWeather.perMinute`
  /// requests a minute, and where Open-Meteo doesn't answer.
  Future<List<WeatherHour>> hours(
    Session session, {
    required double lat,
    required double lon,
    required DateTime from,
    required DateTime to,
  }) => WorkoutWeather.of(session.serverpod).hours(
    session.authenticated!.authUserId,
    lat: lat,
    lon: lon,
    from: from,
    to: to,
  );
}
