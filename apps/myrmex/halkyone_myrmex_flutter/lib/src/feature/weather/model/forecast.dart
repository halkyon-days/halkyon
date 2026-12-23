import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/model/weather_needs.dart';

export 'weather_needs.dart';

/// An hour of a place's forecast (ADR 0033, D40), from the instance: the
/// hour starting at [time] (UTC), each figure null where it has none.
final class const ForecastHour({
  required final DateTime time,

  /// At two metres, in °C.
  final double? temperature,

  /// What is to fall over the hour, in mm.
  final double? precipitation,

  /// The chance that anything falls, in percent.
  final int? precipitationChance,

  /// The WMO weather code.
  final int? code,

  /// The wind at ten metres, in m/s, and its gusts.
  final double? wind,
  final double? gusts,
}) with Equatable {
  @override
  List<Object?> get props => [
    time,
    temperature,
    precipitation,
    precipitationChance,
    code,
    wind,
    gusts,
  ];
}

/// What the sky does, from the WMO weather code, as Taygete's (ADR 0036).
enum Conditions() {
  clear,
  partlyCloudy,
  cloudy,
  fog,
  drizzle,
  rain,
  freezingRain,
  snow,
  rainShowers,
  snowShowers,
  thunderstorm;

  /// The conditions [code] names; null for one WMO doesn't define.
  static Conditions? of(int code) => switch (code) {
    0 => clear,
    1 || 2 => partlyCloudy,
    3 => cloudy,
    45 || 48 => fog,
    51 || 53 || 55 || 56 || 57 => drizzle,
    61 || 63 || 65 => rain,
    66 || 67 => freezingRain,
    71 || 73 || 75 || 77 => snow,
    80 || 81 || 82 => rainShowers,
    85 || 86 => snowShowers,
    95 || 96 || 99 => thunderstorm,
    _ => null,
  };
}

/// Dry: under this much an hour, in mm, and a chance of rain under
/// [dryChance] percent (D40, the agent's).
const dryUnder = 0.1;
const dryChance = 40;

/// Sunny: clear, mainly clear or partly cloudy (WMO codes up to this).
const sunnyCodes = 2;

/// Calm: wind under 20 km/h and gusts under 40 km/h, in m/s.
const calmWind = 20 / 3.6;
const calmGusts = 40 / 3.6;

/// The hours of a day a task without a time needs its weather over: 8:00
/// to 20:00.
const dayFrom = 8;
const dayUntil = 20;

/// A place's position rounded as it leaves the device, about a kilometre
/// (as Taygete's, ADR 0036, D2): forecasts are held by it.
LatLon roundedPlace(double lat, double lon) =>
    (lat: (lat * 100).round() / 100, lon: (lon * 100).round() / 100);

/// When [date] needs its weather, on the device's clock: from its time to
/// its end, an hour at least; a day without a time from [dayFrom] to
/// [dayUntil].
(DateTime, DateTime) weatherSpan(TaskDate date) {
  final midnight = date.day.toDate();
  if (date.time case final time?) {
    final from = midnight.add(Duration(minutes: time));
    final length = date.duration ?? Duration.zero;
    return (
      from,
      from.add(
        length < const Duration(hours: 1) ? const Duration(hours: 1) : length,
      ),
    );
  }
  return (
    midnight.add(const Duration(hours: dayFrom)),
    midnight.add(const Duration(hours: dayUntil)),
  );
}

/// The hours of [forecast] that [from] to [until] runs into; none where
/// the forecast doesn't reach over all of it.
List<ForecastHour>? hoursOver(
  List<ForecastHour> forecast,
  DateTime from,
  DateTime until,
) {
  if (forecast.isEmpty ||
      forecast.first.time.isAfter(from) ||
      forecast.last.time.add(const Duration(hours: 1)).isBefore(until)) {
    return null;
  }
  return [
    for (final hour in forecast)
      if (hour.time.isBefore(until) &&
          hour.time.add(const Duration(hours: 1)).isAfter(from))
        hour,
  ];
}

/// What of [needs] [hours] don't give; a figure the forecast lacks counts
/// as given.
Set<WeatherNeed> missing(WeatherNeeds needs, List<ForecastHour> hours) {
  bool any(bool Function(ForecastHour hour) misses) => hours.any(misses);
  return {
    if (needs.dry &&
        any(
          (hour) =>
              (hour.precipitation ?? 0) >= dryUnder ||
              (hour.precipitationChance ?? 0) >= dryChance,
        ))
      WeatherNeed.dry,
    if (needs.sunny && any((hour) => (hour.code ?? 0) > sunnyCodes))
      WeatherNeed.sunny,
    if ((needs.from, needs.to) case (final from, final to)
        when (from != null || to != null) &&
            any(
              (hour) => switch (hour.temperature) {
                final t? =>
                  (from != null && t < from) || (to != null && t > to),
                null => false,
              },
            ))
      WeatherNeed.temperature,
    if (needs.calm &&
        any(
          (hour) =>
              (hour.wind ?? 0) >= calmWind || (hour.gusts ?? 0) >= calmGusts,
        ))
      WeatherNeed.calm,
  };
}

/// What [needs] miss on [date] by [forecast]; none where the forecast
/// doesn't reach that far, or the task needs nothing.
Set<WeatherNeed>? missingOn(
  WeatherNeeds needs,
  TaskDate date,
  List<ForecastHour> forecast,
) {
  if (needs.isEmpty) {
    return null;
  }
  final (from, until) = weatherSpan(date);
  return switch (hoursOver(forecast, from, until)) {
    final hours? => missing(needs, hours),
    null => null,
  };
}

/// A day's weather as its heading shows it: the conditions of its worst
/// hour by day ([dayFrom] to [dayUntil]), and its lowest and highest
/// temperature.
typedef DayWeather = ({Conditions? conditions, double? low, double? high});

/// [day]'s weather by [forecast]; none where the forecast doesn't hold all
/// of it.
DayWeather? weatherOn(Day day, List<ForecastHour> forecast) {
  final midnight = day.toDate();
  final hours = hoursOver(forecast, midnight, day.plus(1).toDate());
  if (hours == null || hours.isEmpty) {
    return null;
  }
  final daytime = hoursOver(
    hours,
    midnight.add(const Duration(hours: dayFrom)),
    midnight.add(const Duration(hours: dayUntil)),
  );
  final codes = [for (final hour in daytime ?? hours) ?hour.code];
  final temperatures = [for (final hour in hours) ?hour.temperature];
  return (
    conditions: codes.isEmpty ? null : Conditions.of(codes.reduce(math.max)),
    low: temperatures.isEmpty ? null : temperatures.reduce(math.min),
    high: temperatures.isEmpty ? null : temperatures.reduce(math.max),
  );
}

/// The days from [today] on whose forecast gives all of [needs] (D40), as
/// the date picker marks them: each judged at [date]'s time and for its
/// duration, or by day where it has none; the days the forecast doesn't
/// reach left out.
List<Day> fittingDays(
  WeatherNeeds needs,
  TaskDate? date,
  List<ForecastHour> forecast,
  Day today,
) => [
  for (var i = 0; i <= 16; i++)
    if (missingOn(
          needs,
          TaskDate(today.plus(i), time: date?.time, duration: date?.duration),
          forecast,
        )
        case final missed? when missed.isEmpty)
      today.plus(i),
];
