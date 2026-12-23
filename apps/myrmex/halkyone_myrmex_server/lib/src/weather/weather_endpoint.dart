import 'package:halkyone_myrmex_server/src/generated/protocol.dart';
import 'package:halkyone_myrmex_server/src/weather/forecasts.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// A place's forecast from Open-Meteo (ADR 0033, D40), for those signed in:
/// the server asks in their place, so Open-Meteo never sees their address.
/// Neither the place nor the forecast is kept or logged. Refusals are
/// `WeatherRefused`.
class WeatherEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// Whether the instance answers forecasts.
  Future<bool> offered(Session session) async =>
      Forecasts.of(session.serverpod).source != null;

  /// The hours of the next `Forecasts.days` days at [lat], [lon] (rounded to
  /// about a kilometre). Refused where the operator switched the weather
  /// off, for a place off the earth, beyond `Forecasts.perMinute` requests a
  /// minute, and where Open-Meteo doesn't answer.
  Future<List<ForecastHour>> forecast(
    Session session, {
    required double lat,
    required double lon,
  }) => Forecasts.of(
    session.serverpod,
  ).forecast(session.authenticated!.authUserId, lat: lat, lon: lon);
}
