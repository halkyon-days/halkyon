import 'dart:convert';
import 'dart:io';

import 'package:halkyone_myrmex_server/src/generated/protocol.dart';

/// Answers a place's forecast (ADR 0033, D40): Open-Meteo, or a fake in
/// tests. Answers Open-Meteo's JSON, else throws [OpenMeteoFailed].
abstract interface class ForecastSource {
  /// The hours of the next [days] days at [lat], [lon].
  Future<Map<String, Object?>> forecast({
    required double lat,
    required double lon,
    required int days,
  });
}

/// Open-Meteo didn't answer, or not with its JSON.
final class const OpenMeteoFailed(final String reason) implements Exception {
  @override
  String toString() => 'OpenMeteoFailed: $reason';
}

/// What Open-Meteo is asked for each hour, in [ForecastHour]'s order.
const hourlyVariables = [
  'temperature_2m',
  'precipitation',
  'precipitation_probability',
  'weather_code',
  'wind_speed_10m',
  'wind_gusts_10m',
];

/// Open-Meteo's forecast over HTTPS: its free host, or with [apiKey] its
/// paid one (`customer-api.open-meteo.com`), the same request with the key,
/// as Taygete's (ADR 0036).
class HttpOpenMeteo({final String? apiKey}) implements ForecastSource {
  static const _timeout = Duration(seconds: 10);

  @override
  Future<Map<String, Object?>> forecast({
    required double lat,
    required double lon,
    required int days,
  }) async {
    final uri = Uri.https(
      apiKey == null ? 'api.open-meteo.com' : 'customer-api.open-meteo.com',
      'v1/forecast',
      {
        'latitude': '$lat',
        'longitude': '$lon',
        'forecast_days': '$days',
        'hourly': hourlyVariables.join(','),
        'timezone': 'GMT',
        'timeformat': 'unixtime',
        'wind_speed_unit': 'ms',
        'apikey': ?apiKey,
      },
    );
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final HttpClientResponse response;
      final String body;
      try {
        response = await (await client.getUrl(uri)).close().timeout(_timeout);
        body = await utf8.decodeStream(response).timeout(_timeout);
      } on Object catch (error) {
        throw OpenMeteoFailed(error.runtimeType.toString());
      }
      if (response.statusCode != HttpStatus.ok) {
        throw OpenMeteoFailed('HTTP ${response.statusCode}');
      }
      try {
        return jsonDecode(body) as Map<String, Object?>;
      } on Object {
        throw const OpenMeteoFailed('no JSON');
      }
    } finally {
      client.close(force: true);
    }
  }
}

/// The hours in Open-Meteo's [json] (`timeformat=unixtime`), in its order:
/// each figure from its own array at the hour's index, null where it is
/// missing or not a number; an answer without its times has none.
List<ForecastHour> forecastOf(Map<String, Object?> json) {
  final hourly = switch (json['hourly']) {
    final Map<String, Object?> hourly => hourly,
    _ => const <String, Object?>{},
  };
  final times = switch (hourly['time']) {
    final List<Object?> times => times,
    _ => const <Object?>[],
  };
  num? at(String variable, int index) => switch (hourly[variable]) {
    final List<Object?> values when index < values.length =>
      switch (values[index]) {
        final num value when value.isFinite => value,
        _ => null,
      },
    _ => null,
  };
  return [
    for (final (index, time) in times.indexed)
      if (time case final int seconds)
        ForecastHour(
          time: DateTime.fromMillisecondsSinceEpoch(
            seconds * 1000,
            isUtc: true,
          ),
          temperature: at('temperature_2m', index)?.toDouble(),
          precipitation: at('precipitation', index)?.toDouble(),
          precipitationChance: at('precipitation_probability', index)?.round(),
          code: at('weather_code', index)?.round(),
          wind: at('wind_speed_10m', index)?.toDouble(),
          gusts: at('wind_gusts_10m', index)?.toDouble(),
        ),
  ];
}
