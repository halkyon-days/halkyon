import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;

void main() {
  test("forgetting what a password unlocked zeroes SRP's x and the "
      'key-encryption key (the reading of the fixes)', () {
    final unlock = PasswordUnlock(
      salt: Uint8List(16),
      costs: protocol.PasswordCosts(
        algorithm: 'argon2id13',
        opsLimit: 3,
        memLimit: 64 * 1024 * 1024,
      ),
      srpSecret: Uint8List.fromList(List.filled(32, 7)),
      keyEncryptionKey: Uint8List.fromList(List.filled(32, 9)),
    );
    final x = unlock.srpSecret;
    final key = unlock.keyEncryptionKey;

    unlock.forget();

    expect(x, everyElement(0));
    expect(key, everyElement(0));
  });

  test('a forgotten unlock is spent: its secrets are read no more, so no '
      'proof is made of zeros (the short reading)', () {
    final unlock = PasswordUnlock(
      salt: Uint8List(16),
      costs: protocol.PasswordCosts(
        algorithm: 'argon2id13',
        opsLimit: 3,
        memLimit: 64 * 1024 * 1024,
      ),
      srpSecret: Uint8List.fromList(List.filled(32, 7)),
      keyEncryptionKey: Uint8List.fromList(List.filled(32, 9)),
    );
    expect(unlock.isForgotten, isFalse);

    unlock.forget();

    expect(unlock.isForgotten, isTrue);
    expect(() => unlock.srpSecret, throwsStateError);
    expect(() => unlock.keyEncryptionKey, throwsStateError);
  });
}
