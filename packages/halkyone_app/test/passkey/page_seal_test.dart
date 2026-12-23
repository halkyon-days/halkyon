import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_keys/halkyone_keys.dart' hide sealHandBack;
import 'package:halkyone_passkey_page/page_seal.dart';
import 'package:sodium/sodium_sumo.dart';

/// The page's seal in pure Dart, held to the app's libsodium (Halkyon's ADR
/// 0077, D11): what the page seals to the app's key for its state, the app
/// opens; for another state, or another app's key, nothing opens.
Future<void> main() async {
  final sodium = await SodiumSumoInit.init();
  final message = utf8.encode('{"response":{"id":"a passkey"}}');

  test("sealed by the page, it opens with the app's libsodium", () async {
    final app = handBackKeys(sodium);
    final sealed = await sealHandBack(app.publicKey, 'state-1', message);
    expect(sealed, hasLength(message.length + handBackOverhead));
    expect(openHandBack(sodium, app, 'state-1', sealed), message);
  });

  test("another state, or another sign-in's key, opens nothing", () async {
    final app = handBackKeys(sodium);
    final sealed = await sealHandBack(app.publicKey, 'state-1', message);
    expect(
      () => openHandBack(sodium, app, 'state-2', sealed),
      throwsA(isA<KeyRefused>()),
    );
    expect(
      () => openHandBack(sodium, handBackKeys(sodium), 'state-1', sealed),
      throwsA(isA<KeyRefused>()),
    );
  });

  test(
    "each seal is new: its key and nonce are the page's own each time",
    () async {
      final app = handBackKeys(sodium);
      final one = await sealHandBack(app.publicKey, 's', message);
      final two = await sealHandBack(app.publicKey, 's', message);
      expect(one.sublist(0, 56), isNot(two.sublist(0, 56)));
    },
  );

  test('a key of no X25519 point, or of low order, is refused', () async {
    await expectLater(
      sealHandBack(Uint8List(31), 's', message),
      throwsArgumentError,
    );
    await expectLater(
      sealHandBack(Uint8List(32), 's', message),
      throwsArgumentError,
    );
  });
}
