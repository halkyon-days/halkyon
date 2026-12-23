import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/core/sync/uuid_time.dart';

void main() {
  test('reads the time a UUID v7 was made', () {
    // RFC 9562, appendix A.6: 2022-02-22 19:22:22 UTC.
    expect(
      uuidV7Time('017f22e2-79b0-7cc3-98c4-dc0c0c07398f'),
      DateTime.utc(2022, 2, 22, 19, 22, 22),
    );
  });

  test('has no time for another version or no UUID', () {
    expect(uuidV7Time('f81d4fae-7dec-41d0-a765-00a0c91e6bf6'), isNull);
    expect(uuidV7Time('card-1'), isNull);
  });
}
