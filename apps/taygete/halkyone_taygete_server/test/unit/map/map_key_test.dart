import 'package:clock/clock.dart';
import 'package:halkyone_taygete_server/src/map/map_key.dart';
import 'package:test/test.dart';

/// The keys the instance's own tiles are asked with (ADR 0030, D50): valid
/// 30 days, naming no one, refused once expired or changed.
void main() {
  final keys = MapKeys('s' * mapKeySecretMinLength);
  final day = DateTime.utc(2026, 10, 29, 12);

  test('a key issued is valid, and the same all day', () {
    withClock(Clock.fixed(day), () {
      final key = keys.issue();
      expect(key, startsWith('m1.'));
      expect(keys.valid(key), isTrue);
      withClock(Clock.fixed(day.add(const Duration(hours: 11))), () {
        expect(keys.issue(), key);
      });
    });
  });

  test('a key is valid for 30 days, and refused after', () {
    final key = withClock(Clock.fixed(day), keys.issue);
    withClock(Clock.fixed(day.add(const Duration(days: 30))), () {
      expect(keys.valid(key), isTrue);
    });
    withClock(Clock.fixed(day.add(const Duration(days: 31))), () {
      expect(keys.valid(key), isFalse);
    });
  });

  test('a key changed, made under another secret, or naming a day beyond '
      "a key's lifetime is refused", () {
    withClock(Clock.fixed(day), () {
      final key = keys.issue();
      final [prefix, issuedDay, mac] = key.split('.');
      final otherSecret = MapKeys('t' * mapKeySecretMinLength).issue();
      final later = '$prefix.${int.parse(issuedDay) + 400}.$mac';
      final changed =
          '$prefix.$issuedDay.${mac.substring(1)}${mac[0] == 'A' ? 'B' : 'A'}';
      for (final refused in [
        otherSecret,
        later,
        changed,
        '$prefix.$issuedDay',
        'm2.$issuedDay.$mac',
        '',
      ]) {
        expect(keys.valid(refused), isFalse, reason: refused);
      }
    });
  });

  test("the key is a bearer's in the Authorization header", () {
    expect(MapKeys.bearerOf(['Bearer m1.1.abc']), 'm1.1.abc');
    expect(MapKeys.bearerOf(['Basic dXNlcjpwdw==']), isNull);
    expect(MapKeys.bearerOf(['Bearer']), isNull);
    expect(MapKeys.bearerOf(null), isNull);
  });
}
