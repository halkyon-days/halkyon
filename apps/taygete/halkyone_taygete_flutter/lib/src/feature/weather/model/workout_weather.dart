import 'dart:math' as math;

import 'package:equatable/equatable.dart';

/// An hour's weather where a workout was (ADR 0036): the hour's start in
/// UTC, then each figure Open-Meteo had, null where it had none: °C, %, mm,
/// the WMO weather code, m/s and the degrees the wind came from.
final class const WeatherHour({
  required final DateTime time,
  final double? temperature,
  final double? feelsLike,
  final int? humidity,
  final double? precipitation,
  final int? code,
  final double? wind,
  final double? gusts,
  final int? windFrom,
}) with Equatable {
  @override
  List<Object?> get props => [
    time,
    temperature,
    feelsLike,
    humidity,
    precipitation,
    code,
    wind,
    gusts,
    windFrom,
  ];
}

/// What the sky did, from the WMO weather code.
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

/// A workout's weather (ADR 0036, D3): the hours over it, from the one it
/// started in to the one it ended in.
final class const WorkoutWeather(final List<WeatherHour> hours) with Equatable {
  /// The hour it started in, else the first.
  WeatherHour? get _first => hours.firstOrNull;

  /// The lowest and the highest temperature over it; null without any.
  (double, double)? get temperatures {
    final known = [for (final hour in hours) ?hour.temperature];
    return known.isEmpty
        ? null
        : (known.reduce(math.min), known.reduce(math.max));
  }

  /// How the start felt.
  double? get feelsLike =>
      _first?.feelsLike ??
      hours.map((hour) => hour.feelsLike).nonNulls.firstOrNull;

  /// The most notable sky over it: the highest WMO code (thunder over snow
  /// over rain over drizzle over fog over clouds).
  Conditions? get conditions {
    final codes = [for (final hour in hours) ?hour.code];
    return codes.isEmpty ? null : Conditions.of(codes.reduce(math.max));
  }

  /// The windiest hour's wind and where it came from, and the strongest
  /// gust; null without wind.
  ({double wind, int? from, double? gusts})? get wind {
    final windy = [
      for (final hour in hours)
        if (hour.wind != null) hour,
    ];
    if (windy.isEmpty) {
      return null;
    }
    final strongest = windy.reduce(
      (a, b) => b.wind! > a.wind! ? b : a,
    );
    final gusts = [for (final hour in hours) ?hour.gusts];
    return (
      wind: strongest.wind!,
      from: strongest.windFrom,
      gusts: gusts.isEmpty ? null : gusts.reduce(math.max),
    );
  }

  /// What fell over its hours, in mm; null where nothing is known.
  double? get precipitation {
    final known = [for (final hour in hours) ?hour.precipitation];
    return known.isEmpty ? null : known.reduce((a, b) => a + b);
  }

  @override
  List<Object?> get props => [hours];
}
