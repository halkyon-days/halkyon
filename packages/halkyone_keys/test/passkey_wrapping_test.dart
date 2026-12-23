import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:halkyone_keys/halkyone_keys.dart';
import 'package:halkyone_keys/src/passkey_wrapping.dart' show hkdfSha256;
import 'package:sodium/sodium_sumo.dart';
import 'package:test/test.dart';

/// An account's keys wrapped for a passkey (Halkyon's ADR 0077, D7; ADR 0084,
/// D15): the passkey's PRF output, through HKDF-SHA-256, is the wrapping key.
Future<void> main() async {
  final sodium = await SodiumSumoInit.init();
  final prf = Uint8List.fromList(List.generate(32, (i) => 100 + i));
  final id = Uint8List.fromList(utf8.encode('a passkey of Proton Pass'));

  Matcher refusedFor(KeyRefusal reason) => throwsA(
    isA<KeyRefused>().having((refused) => refused.reason, 'reason', reason),
  );

  test(
    'the salt is the SHA-256 of its label, as the server asks for it',
    () {
      expect(
        passkeyPrfSalt,
        sha256.convert(utf8.encode('halkyon passkey seal v1')).bytes,
      );
    },
  );

  test("HKDF-SHA-256 is RFC 5869's (its first test case)", () {
    Uint8List hex(String s) => Uint8List.fromList([
      for (var i = 0; i < s.length; i += 2)
        int.parse(s.substring(i, i + 2), radix: 16),
    ]);
    expect(
      hkdfSha256(
        hex('0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b'),
        salt: hex('000102030405060708090a0b0c'),
        info: hex('f0f1f2f3f4f5f6f7f8f9'),
        length: 42,
      ),
      hex(
        '3cb25f25faacd57a90434f64d0362f2a2d2d0a90cf1a5a4c5db02d56ecc4c5bf'
        '34007208d5b887185865',
      ),
    );
  });

  group('the key wrapping an account for a passkey (ADR 0084, D15)', () {
    test('opens what it wrapped, for that passkey and output alone', () {
      final account = AccountKeys.generate(sodium);
      addTearDown(account.dispose);
      final wrapping = passkeyWrappingKey(sodium, prf, id);
      addTearDown(wrapping.dispose);
      final wrapped = wrapAccountKeys(sodium, account, wrapping);

      AccountKeys open(Uint8List prf, Uint8List id) {
        final key = passkeyWrappingKey(sodium, prf, id);
        try {
          return unwrapAccountKeys(
            sodium,
            wrapped,
            key,
            encryptionPublicKey: account.encryptionPublicKey,
            signingPublicKey: account.signingPublicKey,
          );
        } finally {
          key.dispose();
        }
      }

      final opened = open(prf, id);
      addTearDown(opened.dispose);
      expect(opened.signingPublicKey, account.signingPublicKey);
      expect(
        () => open(Uint8List(32), id),
        refusedFor(KeyRefusal.wrongKeyOrTampered),
      );
      expect(
        () => open(prf, Uint8List.fromList([1, 2, 3])),
        refusedFor(KeyRefusal.wrongKeyOrTampered),
      );
    });

    test('is refused for an output or an ID of no length of its own', () {
      expect(
        () => passkeyWrappingKey(sodium, Uint8List(31), id),
        refusedFor(KeyRefusal.malformed),
      );
      expect(
        () => passkeyWrappingKey(sodium, prf, Uint8List(0)),
        refusedFor(KeyRefusal.malformed),
      );
    });
  });
}
