import 'package:clock/clock.dart';
import 'package:halkyone_content/halkyone_content.dart';
import 'package:test/test.dart';

/// A shared space's key's ID (Halkyon's ADR 0044, D21, D22).
void main() {
  const space = '01a1c000-0000-7000-8000-000000000001';

  test('it names its space and when it was made, and reads back', () {
    final id = withClock(
      Clock.fixed(DateTime.utc(2026, 11, 11)),
      () => SpaceKeyId.next(space),
    );

    expect(id.space, space);
    expect(id.madeAt, DateTime.utc(2026, 11, 11).millisecondsSinceEpoch);
    expect(SpaceKeyId.parse(id.value), id);
  });

  test('a key made after another is later, whatever the clock says', () {
    final later = DateTime.utc(2030).millisecondsSinceEpoch;
    final id = withClock(
      Clock.fixed(DateTime.utc(2026, 11, 11)),
      () => SpaceKeyId.next(space, after: later),
    );

    expect(id.madeAt, greaterThan(later));
  });

  test("other forms aren't a space key's", () {
    for (final other in [
      null,
      '',
      's1.$space.1.nonce',
      'p1.1.nonce',
      'h1..1.nonce',
      'h1.$space.soon.nonce',
      'h1.$space.1.',
      'h1.$space.1',
    ]) {
      expect(SpaceKeyId.parse(other), isNull, reason: other);
    }
  });
}
