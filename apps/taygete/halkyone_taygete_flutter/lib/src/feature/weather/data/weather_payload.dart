import 'package:halkyone_taygete_flutter/src/feature/weather/model/workout_weather.dart';

/// [weather] in a workout's payload (ADR 0036, D3): each hour a map of
/// short keys, its time in UTC milliseconds, the figures it has.
Map<String, Object?> workoutWeatherJson(WorkoutWeather weather) => {
  'hours': [
    for (final hour in weather.hours)
      {
        't': hour.time.toUtc().millisecondsSinceEpoch,
        'temp': ?hour.temperature,
        'feels': ?hour.feelsLike,
        'hum': ?hour.humidity,
        'prec': ?hour.precipitation,
        'code': ?hour.code,
        'wind': ?hour.wind,
        'gust': ?hour.gusts,
        'from': ?hour.windFrom,
      },
  ],
};

/// The weather [json] holds; null where there is none, or none readable.
WorkoutWeather? workoutWeatherOf(Object? json) {
  if (json case {'hours': final List<Object?> hours}) {
    double? real(Object? value) => (value as num?)?.toDouble();
    final read = [
      for (final hour in hours)
        if (hour case {'t': final int time})
          WeatherHour(
            time: DateTime.fromMillisecondsSinceEpoch(time, isUtc: true),
            temperature: real(hour['temp']),
            feelsLike: real(hour['feels']),
            humidity: hour['hum'] as int?,
            precipitation: real(hour['prec']),
            code: hour['code'] as int?,
            wind: real(hour['wind']),
            gusts: real(hour['gust']),
            windFrom: hour['from'] as int?,
          ),
    ];
    return read.isEmpty ? null : WorkoutWeather(read);
  }
  return null;
}
