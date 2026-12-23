import 'dart:typed_data';

import 'package:halkyone_keys/halkyone_keys.dart';
import 'package:sodium/sodium_sumo.dart';
import 'package:test/test.dart';

Future<void> main() async {
  final sodium = await SodiumSumoInit.init();
  const cheap = PasswordKdf(opsLimit: 1, memLimit: 8192);
  final salt = Uint8List.fromList(List.generate(16, (i) => i));

  Matcher refusedFor(KeyRefusal reason) => throwsA(
    isA<KeyRefused>().having((refused) => refused.reason, 'reason', reason),
  );

  test('key pairs: X25519 to encrypt to, Ed25519 to sign with', () {
    final keys = AccountKeys.generate(sodium);
    expect(keys.encryptionPublicKey, hasLength(32));
    expect(keys.signingPublicKey, hasLength(32));
    expect(
      AccountKeys.generate(sodium).encryptionPublicKey,
      isNot(keys.encryptionPublicKey),
    );
  });

  test('come back from the secret keys a device kept, refused for others', () {
    final keys = AccountKeys.generate(sodium);
    final again = AccountKeys.fromSecretKeys(
      sodium,
      encryptionSecretKey: keys.encryption.secretKey.extractBytes(),
      signingSecretKey: keys.signing.secretKey.extractBytes(),
    );
    expect(again.encryptionPublicKey, keys.encryptionPublicKey);
    expect(again.signingPublicKey, keys.signingPublicKey);

    final tampered = keys.signing.secretKey.extractBytes();
    tampered[tampered.length - 1] ^= 1;
    expect(
      () => AccountKeys.fromSecretKeys(
        sodium,
        encryptionSecretKey: keys.encryption.secretKey.extractBytes(),
        signingSecretKey: tampered,
      ),
      refusedFor(KeyRefusal.notTheAccountsKeys),
    );
    expect(
      () => AccountKeys.fromSecretKeys(
        sodium,
        encryptionSecretKey: Uint8List(31),
        signingSecretKey: keys.signing.secretKey.extractBytes(),
      ),
      refusedFor(KeyRefusal.notTheAccountsKeys),
    );
  });

  group('wrapped under the password', () {
    final keys = AccountKeys.generate(sodium);
    final password = derivePasswordKeys(
      sodium,
      password: 'a password',
      salt: salt,
      kdf: cheap,
    );
    final wrapped = wrapAccountKeys(sodium, keys, password.keyEncryptionKey);

    AccountKeys unwrap(
      WrappedAccountKeys what,
      SecureKey key, {
      Uint8List? encryptionPublicKey,
      Uint8List? signingPublicKey,
    }) => unwrapAccountKeys(
      sodium,
      what,
      key,
      encryptionPublicKey: encryptionPublicKey ?? keys.encryptionPublicKey,
      signingPublicKey: signingPublicKey ?? keys.signingPublicKey,
    );

    test('the same password opens them on another device, the same keys', () {
      final again = derivePasswordKeys(
        sodium,
        password: 'a password',
        salt: salt,
        kdf: cheap,
      );
      final opened = unwrap(
        WrappedAccountKeys.fromJson(wrapped.toJson()),
        again.keyEncryptionKey,
      );
      expect(
        opened.encryption.secretKey.extractBytes(),
        keys.encryption.secretKey.extractBytes(),
      );
      expect(
        opened.signing.secretKey.extractBytes(),
        keys.signing.secretKey.extractBytes(),
      );
      // They work: a signature made with the opened key checks.
      final message = Uint8List.fromList([1, 2, 3]);
      expect(
        sodium.crypto.sign.verifyDetached(
          message: message,
          signature: sodium.crypto.sign.detached(
            message: message,
            secretKey: opened.signing.secretKey,
          ),
          publicKey: keys.signingPublicKey,
        ),
        isTrue,
      );
    });

    test('nothing secret is in what the register keeps', () {
      final json = wrapped.toJson();
      expect(json.keys, unorderedEquals(['nonce', 'cipherText']));
      expect(wrapped.nonce, hasLength(24));
      // 32 + 64 bytes of keys and Poly1305's 16-byte tag.
      expect(wrapped.cipherText, hasLength(112));
    });

    test('a wrong password is refused', () {
      final wrong = derivePasswordKeys(
        sodium,
        password: 'a passwort',
        salt: salt,
        kdf: cheap,
      );
      expect(
        () => unwrap(wrapped, wrong.keyEncryptionKey),
        refusedFor(KeyRefusal.wrongKeyOrTampered),
      );
    });

    test('a ciphertext or nonce changed is refused', () {
      final cipherText = Uint8List.fromList(wrapped.cipherText)..[5] ^= 1;
      final nonce = Uint8List.fromList(wrapped.nonce)..[0] ^= 1;
      for (final tampered in [
        WrappedAccountKeys(nonce: wrapped.nonce, cipherText: cipherText),
        WrappedAccountKeys(nonce: nonce, cipherText: wrapped.cipherText),
      ]) {
        expect(
          () => unwrap(tampered, password.keyEncryptionKey),
          refusedFor(KeyRefusal.wrongKeyOrTampered),
        );
      }
    });

    test("another account's public keys don't open them: they are bound to "
        'their own', () {
      final other = AccountKeys.generate(sodium);
      expect(
        () => unwrap(
          wrapped,
          password.keyEncryptionKey,
          encryptionPublicKey: other.encryptionPublicKey,
        ),
        refusedFor(KeyRefusal.wrongKeyOrTampered),
      );
      expect(
        () => unwrap(
          wrapped,
          password.keyEncryptionKey,
          signingPublicKey: other.signingPublicKey,
        ),
        refusedFor(KeyRefusal.wrongKeyOrTampered),
      );
      expect(
        () => unwrap(
          wrapped,
          password.keyEncryptionKey,
          signingPublicKey: Uint8List(31),
        ),
        refusedFor(KeyRefusal.notTheAccountsKeys),
      );
    });

    test('wrappings of other lengths, as an instance might send them, are '
        'refused rather than thrown on', () {
      for (final (nonce, cipherText) in [
        (Uint8List(23), wrapped.cipherText),
        (Uint8List(25), wrapped.cipherText),
        (Uint8List(0), Uint8List(0)),
        (wrapped.nonce, Uint8List(15)),
        (wrapped.nonce, wrapped.cipherText.sublist(1)),
        (wrapped.nonce, Uint8List(wrapped.cipherText.length + 1)),
      ]) {
        expect(
          () => unwrap(
            WrappedAccountKeys(nonce: nonce, cipherText: cipherText),
            password.keyEncryptionKey,
          ),
          throwsA(
            isA<KeyRefused>().having(
              (refused) => refused.reason,
              'reason',
              KeyRefusal.malformed,
            ),
          ),
          reason: '${nonce.length} / ${cipherText.length}',
        );
      }
    });
  });

  test('wrapped again under the recovery key, the phrase opens them', () {
    final keys = AccountKeys.generate(sodium);
    final phrase = newRecoveryPhrase(sodium);
    final wrapped = wrapAccountKeys(
      sodium,
      keys,
      recoveryKeyOf(sodium, phrase),
    );
    final opened = unwrapAccountKeys(
      sodium,
      wrapped,
      recoveryKeyOf(sodium, phrase),
      encryptionPublicKey: keys.encryptionPublicKey,
      signingPublicKey: keys.signingPublicKey,
    );
    expect(
      opened.encryption.secretKey.extractBytes(),
      keys.encryption.secretKey.extractBytes(),
    );
    expect(
      () => unwrapAccountKeys(
        sodium,
        wrapped,
        recoveryKeyOf(sodium, newRecoveryPhrase(sodium)),
        encryptionPublicKey: keys.encryptionPublicKey,
        signingPublicKey: keys.signingPublicKey,
      ),
      refusedFor(KeyRefusal.wrongKeyOrTampered),
    );
  });

  test('every wrapping takes a new nonce', () {
    final keys = AccountKeys.generate(sodium);
    final key = sodium.crypto.aeadXChaCha20Poly1305IETF.keygen();
    final first = wrapAccountKeys(sodium, keys, key);
    final second = wrapAccountKeys(sodium, keys, key);
    expect(first.nonce, isNot(second.nonce));
    expect(first.cipherText, isNot(second.cipherText));
  });

  test("what isn't wrapped account keys can't be read as such", () {
    expect(
      () => WrappedAccountKeys.fromJson({'nonce': 'AAAA'}),
      throwsFormatException,
    );
  });
}
