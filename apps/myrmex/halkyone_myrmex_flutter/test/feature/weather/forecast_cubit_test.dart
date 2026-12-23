import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/model/myrmex_settings.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/bloc/forecast_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/model/forecast.dart';

import '../../support/fake_weather.dart';

/// The forecasts the device follows (ADR 0033, D40).
void main() {
  const lindau = TaskLocation(name: 'Lindau', lat: 47.5461, lon: 9.6842);
  const garden = TaskLocation(name: 'Garden', lat: 47.6012, lon: 9.7333);
  final hours = [ForecastHour(time: DateTime.utc(2026, 11, 10))];

  OpenTask task(
    String id, {
    WeatherNeeds? weather = const WeatherNeeds(dry: true),
    List<TaskLocation> locations = const [garden],
    bool dated = true,
    bool done = false,
  }) => (
    id: id,
    content: TaskContent(
      title: id,
      projectId: 'p',
      weather: weather,
      locations: locations,
      date: dated ? const TaskDate(Day(2026, 11, 12)) : null,
      completedAt: done ? DateTime(2026, 11, 9) : null,
    ),
  );

  group('the places forecasts are for', () {
    test("the person's own alone, where they set one", () {
      expect(
        forecastPlaces(
          MyrmexState(
            settings: const MyrmexSettings(weatherPlace: lindau),
            tasks: [task('a')],
          ),
        ),
        {(lat: 47.55, lon: 9.68)},
      );
    });

    test('else the first place of each open dated task tied to the '
        'weather', () {
      expect(
        forecastPlaces(
          MyrmexState(
            tasks: [
              task('a', locations: const [garden, lindau]),
              task('b', weather: null, locations: const [lindau]),
              task('c', dated: false, locations: const [lindau]),
              task('d', done: true, locations: const [lindau]),
              task('e', locations: const []),
            ],
          ),
        ),
        {(lat: 47.6, lon: 9.73)},
      );
    });
  });

  group('the cubit', () {
    late FakeWeather weather;
    late ForecastCubit cubit;

    setUp(() {
      weather = FakeWeather();
      cubit = ForecastCubit(weather);
    });

    tearDown(() => cubit.close());

    test('asks for a place as it comes, once, again on refresh; forgets one '
        'no longer followed', () async {
      const here = (lat: 47.55, lon: 9.68);
      const there = (lat: 47.6, lon: 9.73);
      weather.forecasts[here] = hours;
      weather.forecasts[there] = hours;

      await cubit.follow({here});
      await cubit.follow({here, there});
      expect(weather.asked, [here, there]);
      expect(cubit.state.at(lindau), hours);

      await cubit.refresh();
      expect(weather.asked, [here, there, here, there]);

      await cubit.follow({there});
      expect(cubit.state.at(lindau), isNull);
      expect(cubit.state.at(garden), hours);
    });

    test('keeps the last forecast where the instance gives none', () async {
      const here = (lat: 47.55, lon: 9.68);
      weather.forecasts[here] = hours;
      await cubit.follow({here});
      weather.forecasts.clear();
      await cubit.refresh();
      expect(cubit.state.at(lindau), hours);
    });
  });
}
