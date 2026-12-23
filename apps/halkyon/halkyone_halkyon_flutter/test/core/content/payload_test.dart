import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';

void main() {
  ByteData bytes(Object json) =>
      ByteData.sublistView(utf8.encode(jsonEncode(json)));

  test('survives a round trip and names its schema version', () {
    final payload = encodePayload(2, {'title': '日本語'});

    expect(decodePayload(payload, newestSchema: 2), {
      'schemaVersion': 2,
      'title': '日本語',
    });
  });

  test('refuses a schema newer than this app knows', () {
    expect(
      () => decodePayload(bytes({'schemaVersion': 3}), newestSchema: 2),
      throwsFormatException,
    );
  });

  test('refuses what is not a payload, a blanked one included', () {
    expect(
      () => decodePayload(redactedPayload, newestSchema: 1),
      throwsFormatException,
    );
    expect(
      () => decodePayload(bytes({'title': 'no version'}), newestSchema: 1),
      throwsFormatException,
    );
    expect(
      () => decodePayload(bytes(['a', 'list']), newestSchema: 1),
      throwsFormatException,
    );
  });
}
