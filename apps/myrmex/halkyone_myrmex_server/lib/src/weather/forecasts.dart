import 'dart:collection';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:halkyone_myrmex_server/src/generated/protocol.dart';
import 'package:halkyone_myrmex_server/src/weather/open_meteo.dart';
import 'package:serverpod/serverpod.dart';

/// Forecasts on this instance (ADR 0033, D40), from Open-Meteo unless the
/// operator switched them off, for a person as often as [perMinute] allows.
/// Neither the place nor the forecast is kept or logged; the counts live in
/// memory alone.
class Forecasts({final ForecastSource? source}) {
  /// The forecasts of [pod], made the first time they are asked for: off
  /// where the operator sets `WEATHER=off`, else Open-Meteo, its paid host
  /// where `OPEN_METEO_API_KEY` is set. Tests set their own.
  factory Forecasts.of(Serverpod pod) => _ofPod[pod] ??= Forecasts(
    source: switch (Platform.environment['WEATHER']?.trim().toLowerCase()) {
      'off' => null,
      _ => HttpOpenMeteo(
        apiKey: switch (Platform.environment['OPEN_METEO_API_KEY']?.trim()) {
          final key? when key.isNotEmpty => key,
          _ => null,
        },
      ),
    },
  );
  static final _ofPod = Expando<Forecasts>('Forecasts');

  /// Makes [forecasts] those of [pod].
  static void use(Serverpod pod, Forecasts forecasts) =>
      _ofPod[pod] = forecasts;

  /// How many days a forecast runs over: Open-Meteo's furthest.
  static const days = 16;

  /// The most requests a person may make in a minute: a device asks once a
  /// place as the app opens and hourly, for ten places at most.
  static const perMinute = 30;

  final _asked = HashMap<UuidValue, Queue<DateTime>>();

  /// The hours of the next [days] days at [lat], [lon] rounded to two
  /// decimals, for [person]. Refused ([WeatherRefused]) where it is off, for
  /// a place off the earth, beyond [perMinute], where Open-Meteo doesn't
  /// answer.
  Future<List<ForecastHour>> forecast(
    UuidValue person, {
    required double lat,
    required double lon,
  }) async {
    final source = this.source;
    if (source == null) {
      throw WeatherRefused(reason: 'off');
    }
    if (!lat.isFinite || !lon.isFinite || lat.abs() > 90 || lon.abs() > 180) {
      throw WeatherRefused(reason: 'invalid');
    }
    _count(person, clock.now());
    try {
      return forecastOf(
        await source.forecast(
          lat: _rounded(lat),
          lon: _rounded(lon),
          days: days,
        ),
      );
    } on OpenMeteoFailed {
      throw WeatherRefused(reason: 'unreachable');
    }
  }

  static double _rounded(double degrees) => (degrees * 100).round() / 100;

  /// Counts a request of [person]'s, refusing it beyond [perMinute] in the
  /// last minute.
  void _count(UuidValue person, DateTime now) {
    final asked = _asked.putIfAbsent(person, Queue.new);
    while (asked.isNotEmpty &&
        now.difference(asked.first) >= const Duration(minutes: 1)) {
      asked.removeFirst();
    }
    if (asked.length >= perMinute) {
      throw WeatherRefused(reason: 'tooOften');
    }
    asked.addLast(now);
    // Those who asked nothing for a minute are forgotten.
    _asked.removeWhere(
      (_, times) =>
          times.isEmpty ||
          now.difference(times.last) >= const Duration(minutes: 1),
    );
  }
}
