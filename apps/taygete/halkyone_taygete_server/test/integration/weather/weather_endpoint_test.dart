import 'package:clock/clock.dart';
import 'package:halkyone_taygete_server/src/generated/protocol.dart';
import 'package:halkyone_taygete_server/src/weather/open_meteo.dart';
import 'package:halkyone_taygete_server/src/weather/workout_weather.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import '../../unit/weather/open_meteo_test.dart' show openMeteoAnswer;
import '../test_tools/serverpod_test_tools.dart';

typedef _Asked = ({
  double lat,
  double lon,
  DateTime from,
  DateTime to,
  bool archive,
});

/// Open-Meteo as the tests want it: a day's hours from midnight of the date
/// asked for, and what it was asked.
class _FakeOpenMeteo implements WeatherSource {
  final asked = <_Asked>[];
  bool failing = false;

  @override
  Future<Map<String, Object?>> hourly({
    required double lat,
    required double lon,
    required DateTime from,
    required DateTime to,
    required bool archive,
  }) async {
    asked.add((lat: lat, lon: lon, from: from, to: to, archive: archive));
    if (failing) {
      throw const OpenMeteoFailed('down');
    }
    return openMeteoAnswer(from, 24 * (to.difference(from).inDays + 1));
  }
}

Matcher _refused(String reason) =>
    throwsA(isA<WeatherRefused>().having((r) => r.reason, 'reason', reason));

/// A workout's weather from Open-Meteo (ADR 0036): for the people signed in,
/// unless the operator switched it off, its place rounded, within a limit a
/// minute.
void main() {
  withServerpod("A workout's weather", (sessionBuilder, endpoints) {
    late _FakeOpenMeteo openMeteo;
    final now = DateTime.utc(2026, 11, 2, 12);
    final alice = sessionBuilder.copyWith(
      authentication: AuthenticationOverride.authenticationInfo(
        const Uuid().v7(),
        {},
      ),
    );
    final bob = sessionBuilder.copyWith(
      authentication: AuthenticationOverride.authenticationInfo(
        const Uuid().v7(),
        {},
      ),
    );

    void useWeather(WorkoutWeather weather) =>
        WorkoutWeather.use(sessionBuilder.build().serverpod, weather);

    Future<List<WeatherHour>> ask(
      TestSessionBuilder session, {
      double lat = 52.47123,
      double lon = 13.40456,
      DateTime? from,
      DateTime? to,
    }) => withClock(
      Clock.fixed(now),
      () => endpoints.weather.hours(
        session,
        lat: lat,
        lon: lon,
        from: from ?? DateTime.utc(2026, 11, 2, 7, 40),
        to: to ?? DateTime.utc(2026, 11, 2, 9, 5),
      ),
    );

    setUp(() {
      openMeteo = _FakeOpenMeteo();
      useWeather(WorkoutWeather(source: openMeteo));
    });

    test('answers the hours over a recent workout from the forecast, the '
        'place rounded to about a kilometre', () async {
      expect(await endpoints.weather.offered(alice), isTrue);
      final hours = await ask(alice);
      expect(
        [for (final hour in hours) hour.time.hour],
        [7, 8, 9],
        reason: 'from the hour it started in to the one it ended in',
      );
      final [asked] = openMeteo.asked;
      expect((asked.lat, asked.lon), (52.47, 13.4));
      expect(
        (asked.from, asked.to),
        (
          DateTime.utc(2026, 11, 2),
          DateTime.utc(2026, 11, 2),
        ),
      );
      expect(asked.archive, isFalse);
    });

    test('asks the archive for a workout more than a week ago, and every '
        'date a workout over midnight runs over', () async {
      final hours = await ask(
        alice,
        from: DateTime.utc(2025, 6, 21, 22, 30),
        to: DateTime.utc(2025, 6, 22, 1, 10),
      );
      expect([for (final hour in hours) hour.time.hour], [22, 23, 0, 1]);
      final [asked] = openMeteo.asked;
      expect(asked.archive, isTrue);
      expect(
        (asked.from, asked.to),
        (
          DateTime.utc(2025, 6, 21),
          DateTime.utc(2025, 6, 22),
        ),
      );
    });

    test('answers nobody signed in', () async {
      final nobody = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.unauthenticated(),
      );
      await expectLater(
        ask(nobody),
        throwsA(isA<ServerpodUnauthenticatedException>()),
      );
      await expectLater(
        endpoints.weather.offered(nobody),
        throwsA(isA<ServerpodUnauthenticatedException>()),
      );
      expect(openMeteo.asked, isEmpty);
    });

    test('refuses every request where the operator switched it off', () async {
      useWeather(WorkoutWeather());
      expect(await endpoints.weather.offered(alice), isFalse);
      await expectLater(ask(alice), _refused('off'));
    });

    test('refuses a place off the earth and a span it does not take, '
        'without asking Open-Meteo', () async {
      for (final (lat, lon) in [(91.0, 0.0), (0.0, -181.0)]) {
        await expectLater(ask(alice, lat: lat, lon: lon), _refused('invalid'));
      }
      final start = DateTime.utc(2026, 11, 1, 8);
      for (final (from, to) in [
        (start, start),
        (start, start.subtract(const Duration(hours: 1))),
        (start, start.add(WorkoutWeather.maxSpan + const Duration(minutes: 1))),
        (DateTime.utc(1939, 12, 31, 23), DateTime.utc(1940, 1, 1, 1)),
        (
          now.add(const Duration(days: 1)),
          now.add(const Duration(days: 1, hours: 1)),
        ),
      ]) {
        await expectLater(
          ask(alice, from: from, to: to),
          _refused('invalid'),
          reason: '$from to $to',
        );
      }
      expect(openMeteo.asked, isEmpty);
    });

    test('refuses a person beyond the limit a minute, not others', () async {
      for (var i = 0; i < WorkoutWeather.perMinute; i++) {
        await ask(alice);
      }
      await expectLater(ask(alice), _refused('tooOften'));
      await ask(bob);
    });

    test("says Open-Meteo didn't answer where it fails", () async {
      openMeteo.failing = true;
      await expectLater(ask(alice), _refused('unreachable'));
    });
  });
}
