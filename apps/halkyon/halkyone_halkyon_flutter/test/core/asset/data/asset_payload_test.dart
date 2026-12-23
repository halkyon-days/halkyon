import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_payload.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';

void main() {
  test('round-trips the name a file came with', () {
    expect(
      decodeAssetPayload(encodeAssetPayload(fileName: 'cat.png')),
      'cat.png',
    );
  });

  test('refuses what is not a file payload, or in a newer schema', () {
    expect(
      () => decodeAssetPayload(encodePayload(1, {'name': 'cat.png'})),
      throwsFormatException,
    );
    expect(
      () => decodeAssetPayload(encodePayload(3, {'fileName': 'cat.png'})),
      throwsFormatException,
    );
    expect(() => decodeAssetPayload(redactedPayload), throwsFormatException);
  });

  test("a sealed file's payload keeps the hash of what was sealed (ADR "
      '0019), in schema 2; a readable one has none', () {
    final hash = 'a' * 64;

    expect(
      decodeAssetInfo(
        encodeAssetPayload(fileName: 'cat.png', plainSha256: hash),
      ),
      (fileName: 'cat.png', plainSha256: hash),
    );
    expect(
      decodeAssetInfo(encodeAssetPayload(fileName: 'cat.png')),
      (fileName: 'cat.png', plainSha256: null),
    );
  });
}
