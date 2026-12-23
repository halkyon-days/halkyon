import 'dart:convert';
import 'dart:io';

import 'package:halkyone_taygete_server/src/generated/protocol.dart';

/// Answers the weather's hours (ADR 0036): Open-Meteo, or a fake in tests.
/// Answers Open-Meteo's JSON, else throws [OpenMeteoFailed].
abstract interface class WeatherSource {
  /// The hours of the UTC dates [from] to [to] at [lat], [lon], from the
  /// archive where [archive], else from the forecast API.
  Future<Map<String, Object?>> hourly({
    required double lat,
    required double lon,
    required DateTime from,
    required DateTime to,
    required bool archive,
  });
}

/// Open-Meteo didn't answer, or not with its JSON.
final class const OpenMeteoFailed(final String reason) implements Exception {
  @override
  String toString() => 'OpenMeteoFailed: $reason';
}

/// What Open-Meteo is asked for each hour, in [WeatherHour]'s order.
const hourlyVariables = [
  'temperature_2m',
  'apparent_temperature',
  'relative_humidity_2m',
  'precipitation',
  'weather_code',
  'wind_speed_10m',
  'wind_gusts_10m',
  'wind_direction_10m',
];

/// Open-Meteo over HTTPS: its free hosts, or with [apiKey] its paid ones
/// (`customer-api.open-meteo.com`, `customer-archive-api.open-meteo.com`),
/// the same requests with the key.
class HttpOpenMeteo({final String? apiKey}) implements WeatherSource {
  static const _timeout = Duration(seconds: 10);

  @override
  Future<Map<String, Object?>> hourly({
    required double lat,
    required double lon,
    required DateTime from,
    required DateTime to,
    required bool archive,
  }) async {
    final paid = apiKey != null;
    final host = switch ((archive, paid)) {
      (true, false) => 'archive-api.open-meteo.com',
      (true, true) => 'customer-archive-api.open-meteo.com',
      (false, false) => 'api.open-meteo.com',
      (false, true) => 'customer-api.open-meteo.com',
    };
    String date(DateTime day) => day.toIso8601String().substring(0, 10);
    final uri = Uri.https(host, archive ? 'v1/archive' : 'v1/forecast', {
      'latitude': '$lat',
      'longitude': '$lon',
      'start_date': date(from),
      'end_date': date(to),
      'hourly': hourlyVariables.join(','),
      'timezone': 'GMT',
      'timeformat': 'unixtime',
      'wind_speed_unit': 'ms',
      'apikey': ?apiKey,
    });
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
List<WeatherHour> hoursOf(Map<String, Object?> json) {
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
        WeatherHour(
          time: DateTime.fromMillisecondsSinceEpoch(
            seconds * 1000,
            isUtc: true,
          ),
          temperature: at('temperature_2m', index)?.toDouble(),
          feelsLike: at('apparent_temperature', index)?.toDouble(),
          humidity: at('relative_humidity_2m', index)?.round(),
          precipitation: at('precipitation', index)?.toDouble(),
          code: at('weather_code', index)?.round(),
          wind: at('wind_speed_10m', index)?.toDouble(),
          gusts: at('wind_gusts_10m', index)?.toDouble(),
          windFrom: at('wind_direction_10m', index)?.round(),
        ),
  ];
}
