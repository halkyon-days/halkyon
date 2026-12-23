import 'dart:collection';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:halkyone_taygete_server/src/generated/protocol.dart';
import 'package:halkyone_taygete_server/src/weather/open_meteo.dart';
import 'package:serverpod/serverpod.dart';

/// A workout's weather on this instance (ADR 0036), from Open-Meteo unless
/// the operator switched it off, for a person as often as [perMinute]
/// allows. Neither the place nor the weather is kept or logged; the counts
/// live in memory alone.
class WorkoutWeather({final WeatherSource? source}) {
  /// The weather of [pod], made the first time it is asked for: off where
  /// the operator sets `WEATHER=off`, else Open-Meteo, its paid hosts where
  /// `OPEN_METEO_API_KEY` is set. Tests set their own.
  factory WorkoutWeather.of(Serverpod pod) => _ofPod[pod] ??= WorkoutWeather(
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
  static final _ofPod = Expando<WorkoutWeather>('WorkoutWeather');

  /// Makes [weather] the one of [pod].
  static void use(Serverpod pod, WorkoutWeather weather) =>
      _ofPod[pod] = weather;

  /// The longest span asked for at once.
  static const maxSpan = Duration(hours: 48);

  /// The most requests a person may make in a minute: a workout's page asks
  /// once as it opens.
  static const perMinute = 30;

  /// Spans that ended longer ago than this are the archive's (ERA5, five
  /// days behind); the forecast API holds three months back.
  static const archiveAfter = Duration(days: 7);

  /// The earliest the archive holds.
  static final earliest = DateTime.utc(1940);

  final _asked = HashMap<UuidValue, Queue<DateTime>>();

  /// The hours from the one [from] falls in to the one [to] falls in, at
  /// [lat], [lon] rounded to two decimals, for [person]. Refused
  /// ([WeatherRefused]) where it is off, for a place or a span it doesn't
  /// take, beyond [perMinute], where Open-Meteo doesn't answer.
  Future<List<WeatherHour>> hours(
    UuidValue person, {
    required double lat,
    required double lon,
    required DateTime from,
    required DateTime to,
  }) async {
    final source = this.source;
    if (source == null) {
      throw WeatherRefused(reason: 'off');
    }
    final now = clock.now().toUtc();
    final start = from.toUtc();
    final end = to.toUtc();
    if (!lat.isFinite ||
        !lon.isFinite ||
        lat.abs() > 90 ||
        lon.abs() > 180 ||
        !end.isAfter(start) ||
        end.difference(start) > maxSpan ||
        start.isBefore(earliest) ||
        end.isAfter(now.add(const Duration(days: 1)))) {
      throw WeatherRefused(reason: 'invalid');
    }
    _count(person, now);
    final firstHour = DateTime.utc(
      start.year,
      start.month,
      start.day,
      start.hour,
    );
    final List<WeatherHour> hours;
    try {
      hours = hoursOf(
        await source.hourly(
          lat: _rounded(lat),
          lon: _rounded(lon),
          from: DateTime.utc(start.year, start.month, start.day),
          to: DateTime.utc(end.year, end.month, end.day),
          archive: now.difference(end) > archiveAfter,
        ),
      );
    } on OpenMeteoFailed {
      throw WeatherRefused(reason: 'unreachable');
    }
    return [
      for (final hour in hours)
        if (!hour.time.isBefore(firstHour) && !hour.time.isAfter(end)) hour,
    ];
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
