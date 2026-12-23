import 'package:halkyone_core/halkyone_core.dart';
import 'package:test/test.dart';

void main() {
  group('generateUuid', () {
    test('produces a non-empty string', () {
      expect(generateUuid(), isNotEmpty);
    });

    test('produces a valid v4 UUID format', () {
      // v4 UUID: 8-4-4-4-12 hex characters, with version 4 in the third group.
      final uuid = generateUuid();
      expect(
        uuid,
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
    });

    test('produces different values on successive calls', () {
      final a = generateUuid();
      final b = generateUuid();
      expect(a, isNot(equals(b)));
    });
  });

  group('generateUuidV7', () {
    test('produces a valid v7 UUID format', () {
      // v7 UUID: 8-4-4-4-12 hex characters, with version 7 in the third group.
      expect(
        generateUuidV7(),
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
    });

    test('produces different values on successive calls', () {
      expect(generateUuidV7(), isNot(equals(generateUuidV7())));
    });

    test('orders by time: one made a millisecond later sorts after', () async {
      final earlier = generateUuidV7();
      await Future<void>.delayed(const Duration(milliseconds: 2));
      final later = generateUuidV7();
      expect(earlier.compareTo(later), isNegative);
    });
  });

  group('ConsoleLogger', () {
    test('can be instantiated as const', () {
      const logger = ConsoleLogger();
      expect(logger, isA<Logger>());
    });

    // Note: we don't test that ConsoleLogger actually prints, because
    // capturing stdout in tests is fragile and the implementation is trivial.
    // If we add structured logging later, we'll test that more carefully.
  });

  group('HalkyonException', () {
    test('is implementable', () {
      final ex = _TestException('boom');
      expect(ex, isA<HalkyonException>());
      expect(ex, isA<Exception>());
      expect(ex.message, equals('boom'));
    });
  });
}

class _TestException(@override final String message)
    implements HalkyonException;
