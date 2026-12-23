import 'dart:typed_data';

import 'package:halkyone_base_server/src/password/totp_secrets.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

void main() {
  const key = 'a TOTP key of the tests, 32 characters at least';
  final account = UuidValue.fromString('01a15902-7e93-77fd-9704-4a7dc81613f6');
  final authenticator = UuidValue.fromString(
    '01a15902-e6ca-758d-924f-4acd7867dd02',
  );
  final secret = Uint8List.fromList(List.generate(20, (i) => i * 7));

  Future<ByteData> seal() => sealTotpSecret(
    secret,
    totpKey: key,
    account: account,
    authenticator: authenticator,
  );

  group('A TOTP secret sealed under the instance key', () {
    test('opens for its row with the key, and holds no plain secret', () async {
      final sealed = await seal();

      expect(
        await openTotpSecret(
          sealed,
          totpKey: key,
          account: account,
          authenticator: authenticator,
        ),
        secret,
      );
      final bytes = Uint8List.sublistView(sealed);
      expect(bytes.first, 1);
      expect(bytes.length, 1 + 24 + secret.length + 16);
      expect(
        String.fromCharCodes(bytes),
        isNot(contains(String.fromCharCodes(secret))),
      );
    });

    test('is sealed anew each time: a random nonce', () async {
      expect(
        Uint8List.sublistView(await seal()),
        isNot(Uint8List.sublistView(await seal())),
      );
    });

    test('opens with no other key, for no other row, and not once '
        'changed', () async {
      final sealed = await seal();
      final otherId = UuidValue.fromString(
        '01a15902-e6ca-758d-924f-4acd7867dd03',
      );
      final changed = Uint8List.fromList(Uint8List.sublistView(sealed));
      changed[30] ^= 1;
      final opening = <String, Future<Uint8List> Function()>{
        'another key': () => openTotpSecret(
          sealed,
          totpKey: '${key}2',
          account: account,
          authenticator: authenticator,
        ),
        "another person's row": () => openTotpSecret(
          sealed,
          totpKey: key,
          account: otherId,
          authenticator: authenticator,
        ),
        'another authenticator': () => openTotpSecret(
          sealed,
          totpKey: key,
          account: account,
          authenticator: otherId,
        ),
        'changed': () => openTotpSecret(
          ByteData.sublistView(changed),
          totpKey: key,
          account: account,
          authenticator: authenticator,
        ),
        'another format': () => openTotpSecret(
          ByteData.sublistView(Uint8List.fromList([2, ...changed.skip(1)])),
          totpKey: key,
          account: account,
          authenticator: authenticator,
        ),
        'cut short': () => openTotpSecret(
          ByteData(30),
          totpKey: key,
          account: account,
          authenticator: authenticator,
        ),
      };
      for (final MapEntry(key: what, value: open) in opening.entries) {
        await expectLater(open(), throwsStateError, reason: what);
      }
    });
  });
}
