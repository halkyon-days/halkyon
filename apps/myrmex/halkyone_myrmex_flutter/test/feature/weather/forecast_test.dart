import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/model/forecast.dart';

/// [hours] of fine weather from [start], [change] making any hour
/// otherwise.
List<ForecastHour> forecastFrom(
  DateTime start,
  int hours, {
  ForecastHour Function(ForecastHour hour)? change,
}) => [
  for (var i = 0; i < hours; i++)
    (change ?? (hour) => hour)(
      ForecastHour(
        time: start.add(Duration(hours: i)).toUtc(),
        temperature: 20,
        precipitation: 0,
        precipitationChance: 5,
        code: 1,
        wind: 2,
        gusts: 5,
      ),
    ),
];

ForecastHour _with(
  ForecastHour hour, {
  double? temperature,
  double? precipitation,
  int? chance,
  int? code,
  double? wind,
  double? gusts,
}) => ForecastHour(
  time: hour.time,
  temperature: temperature ?? hour.temperature,
  precipitation: precipitation ?? hour.precipitation,
  precipitationChance: chance ?? hour.precipitationChance,
  code: code ?? hour.code,
  wind: wind ?? hour.wind,
  gusts: gusts ?? hour.gusts,
);

/// What a task needs of the weather against a forecast (ADR 0033, D40).
void main() {
  const day = Day(2026, 11, 12);
  final midnight = day.toDate();
  const everything = WeatherNeeds(
    dry: true,
    sunny: true,
    calm: true,
    from: 1,
    to: 25,
  );

  group('a task needs its weather over', () {
    test('its time to its end, an hour at least', () {
      expect(weatherSpan(const TaskDate(day, time: 9 * 60)), (
        midnight.add(const Duration(hours: 9)),
        midnight.add(const Duration(hours: 10)),
      ));
      expect(
        weatherSpan(
          const TaskDate(day, time: 9 * 60, duration: Duration(hours: 3)),
        ),
        (
          midnight.add(const Duration(hours: 9)),
          midnight.add(const Duration(hours: 12)),
        ),
      );
    });

    test('8:00 to 20:00 without a time', () {
      expect(weatherSpan(const TaskDate(day)), (
        midnight.add(const Duration(hours: 8)),
        midnight.add(const Duration(hours: 20)),
      ));
    });
  });

  group('the forecast', () {
    final forecast = forecastFrom(midnight, 48);

    test('fits where every hour gives all a task needs', () {
      expect(missingOn(everything, const TaskDate(day), forecast), isEmpty);
    });

    test('misses what a single hour of the span lacks, the hours outside '
        'it not counting', () {
      List<ForecastHour> at(
        int hour,
        ForecastHour Function(ForecastHour) change,
      ) => forecastFrom(
        midnight,
        48,
        change: (h) => h.time == midnight.add(Duration(hours: hour)).toUtc()
            ? change(h)
            : h,
      );
      const morning = TaskDate(day, time: 9 * 60, duration: Duration(hours: 2));
      for (final (change, missed) in [
        ((ForecastHour h) => _with(h, precipitation: 0.3), WeatherNeed.dry),
        ((ForecastHour h) => _with(h, chance: 40), WeatherNeed.dry),
        ((ForecastHour h) => _with(h, code: 3), WeatherNeed.sunny),
        (
          (ForecastHour h) => _with(h, temperature: 0.5),
          WeatherNeed.temperature,
        ),
        (
          (ForecastHour h) => _with(h, temperature: 26),
          WeatherNeed.temperature,
        ),
        ((ForecastHour h) => _with(h, wind: 6), WeatherNeed.calm),
        ((ForecastHour h) => _with(h, gusts: 12), WeatherNeed.calm),
      ]) {
        expect(missingOn(everything, morning, at(10, change)), {missed});
        expect(
          missingOn(everything, morning, at(12, change)),
          isEmpty,
          reason: 'noon is after the task',
        );
      }
    });

    test('asks only what a task needs, and a figure it lacks counts as '
        'given', () {
      final rainy = forecastFrom(
        midnight,
        48,
        change: (h) => ForecastHour(time: h.time, precipitation: 2, code: 63),
      );
      expect(
        missingOn(const WeatherNeeds(calm: true), const TaskDate(day), rainy),
        isEmpty,
      );
      expect(
        missingOn(
          const WeatherNeeds(dry: true, sunny: true, from: 1),
          const TaskDate(day),
          rainy,
        ),
        {WeatherNeed.dry, WeatherNeed.sunny},
      );
    });

    test("says nothing of a day it doesn't reach, or a task needing "
        'nothing', () {
      expect(missingOn(everything, TaskDate(day.plus(2)), forecast), isNull);
      expect(
        missingOn(everything, TaskDate(day.plus(-1)), forecast),
        isNull,
      );
      expect(
        missingOn(const WeatherNeeds(), const TaskDate(day), forecast),
        isNull,
      );
    });
  });

  test("a day's weather: its worst sky by day, its lowest and highest "
      'temperature', () {
    final forecast = forecastFrom(
      midnight,
      24,
      change: (h) => switch (h.time.toLocal().hour) {
        3 => _with(h, code: 45, temperature: -2),
        14 => _with(h, code: 61, temperature: 11),
        _ => _with(h, temperature: 5),
      },
    );
    expect(weatherOn(day, forecast), (
      conditions: Conditions.rain,
      low: -2.0,
      high: 11.0,
    ));
    expect(weatherOn(day.plus(1), forecast), isNull);
  });

  test('the days that fit are those the forecast reaches and gives all '
      'a task needs on, at its time', () {
    final forecast = forecastFrom(
      midnight,
      72,
      change: (h) =>
          h.time.toLocal().day == day.plus(1).day && h.time.toLocal().hour == 9
          ? _with(h, precipitation: 1)
          : h,
    );
    const dry = WeatherNeeds(dry: true);
    expect(fittingDays(dry, null, forecast, day), [day, day.plus(2)]);
    expect(
      fittingDays(dry, const TaskDate(day, time: 15 * 60), forecast, day),
      [day, day.plus(1), day.plus(2)],
      reason: 'the rain at 9 is before 15:00',
    );
  });

  test('a place is rounded to about a kilometre', () {
    expect(roundedPlace(47.54567, 9.68321), (lat: 47.55, lon: 9.68));
  });
}
