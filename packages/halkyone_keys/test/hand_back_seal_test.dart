import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_keys/halkyone_keys.dart';
import 'package:sodium/sodium_sumo.dart';
import 'package:test/test.dart';

/// What the passkey page hands back to an app on Linux (Halkyon's ADR 0077,
/// D11): sealed to the key the app made for that sign-in, for its state;
/// another key, another state or a changed byte opens nothing.
Future<void> main() async {
  final sodium = await SodiumSumoInit.init();
  final message = utf8.encode('{"response":"a passkey\'s"}');

  Matcher refusedFor(KeyRefusal reason) => throwsA(
    isA<KeyRefused>().having((refused) => refused.reason, 'reason', reason),
  );

  test('sealed to the app for its state, it opens there', () {
    final app = handBackKeys(sodium);
    final sealed = sealHandBack(sodium, app.publicKey, 'state-1', message);
    expect(sealed, hasLength(message.length + handBackOverhead));
    expect(openHandBack(sodium, app, 'state-1', sealed), message);
  });

  test('another sign-in, another state or a changed byte open nothing', () {
    final app = handBackKeys(sodium);
    final other = handBackKeys(sodium);
    final sealed = sealHandBack(sodium, app.publicKey, 'state-1', message);
    expect(
      () => openHandBack(sodium, other, 'state-1', sealed),
      refusedFor(KeyRefusal.wrongKeyOrTampered),
    );
    expect(
      () => openHandBack(sodium, app, 'state-2', sealed),
      refusedFor(KeyRefusal.wrongKeyOrTampered),
    );
    for (final at in [0, 40, sealed.length - 1]) {
      final changed = Uint8List.fromList(sealed)..[at] ^= 1;
      expect(
        () => openHandBack(sodium, app, 'state-1', changed),
        refusedFor(KeyRefusal.wrongKeyOrTampered),
      );
    }
  });

  test('too short, or a public key giving no shared secret, is refused', () {
    final app = handBackKeys(sodium);
    expect(
      () => openHandBack(sodium, app, 's', Uint8List(handBackOverhead - 1)),
      refusedFor(KeyRefusal.malformed),
    );
    // the all-zero point: X25519 with it gives zeros, which libsodium refuses
    expect(
      () => openHandBack(sodium, app, 's', Uint8List(handBackOverhead + 4)),
      refusedFor(KeyRefusal.wrongKeyOrTampered),
    );
  });
}
