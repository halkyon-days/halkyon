import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:halkyone_base_client/srp.dart' as device;
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/password/key_proof.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import '../../integration/support/curve25519.dart';

Uint8List _hex(String hex) => Uint8List.fromList([
  for (var i = 0; i < hex.length; i += 2)
    int.parse(hex.substring(i, i + 2), radix: 16),
]);

/// A phrase's proof for an authenticator's reset on learn.halkyon.eu.
Uint8List _message(UuidValue challenge, List<int> nonce) => keyProofMessage(
  challenge,
  nonce,
  instanceUrl: 'https://learn.halkyon.eu/',
  purpose: KeyProofPurpose.authenticatorReset,
);

void main() {
  group("The recovery phrase's proof", () {
    test("signs the bytes devices sign (halkyone_base_client's), for each "
        "purpose, and proves SRP's identity as they do", () {
      final challenge = UuidValue.fromString(
        '01994a3c-7b2e-7c00-8a1b-0123456789ab',
      );
      final nonce = List.generate(32, (i) => i * 7 % 256);
      final password = NewPassword(
        salt: ByteData.sublistView(Uint8List.fromList([1, 2, 3])),
        costs: PasswordCosts(
          algorithm: 'argon2id13',
          opsLimit: 3,
          memLimit: 64 * 1024 * 1024,
        ),
        verifier: ByteData.sublistView(Uint8List.fromList([4, 5])),
        passwordKeys: WrappedKeys(
          nonce: ByteData.sublistView(Uint8List.fromList([6])),
          cipherText: ByteData.sublistView(Uint8List.fromList([7, 8, 9])),
        ),
      );
      final digest = newPasswordDigest(password);

      expect(
        digest,
        device.newPasswordDigest(
          salt: [1, 2, 3],
          algorithm: 'argon2id13',
          opsLimit: 3,
          memLimit: 64 * 1024 * 1024,
          verifier: [4, 5],
          keysNonce: [6],
          keysCipherText: [7, 8, 9],
        ),
      );
      expect(
        keyProofMessage(
          challenge,
          nonce,
          instanceUrl: 'HTTPS://Learn.Halkyon.EU:443',
          purpose: KeyProofPurpose.passwordReset,
          digest: digest,
        ),
        device.keyProofMessage(
          challenge.toBytes(),
          nonce,
          instanceUrl: 'https://learn.halkyon.eu/',
          purpose: device.KeyProofPurpose.passwordReset,
          digest: digest,
        ),
      );
      expect(
        keyProofMessage(
          challenge,
          nonce,
          instanceUrl: 'https://learn.halkyon.eu/',
          purpose: KeyProofPurpose.authenticatorReset,
        ),
        device.keyProofMessage(
          challenge.toBytes(),
          nonce,
          instanceUrl: 'https://learn.halkyon.eu/',
          purpose: device.KeyProofPurpose.authenticatorReset,
        ),
      );
    });

    test("has the devices' purposes, each with a label of its own, and "
        'signs the bytes they sign for each', () {
      final challenge = UuidValue.fromString(
        '01994a3c-7b2e-7c00-8a1b-0123456789ab',
      );
      final nonce = List.generate(32, (i) => i * 3 % 256);
      final labels = KeyProofPurpose.values.map((purpose) => purpose.label);

      expect(
        labels,
        device.KeyProofPurpose.values.map((purpose) => purpose.label),
      );
      expect(labels.toSet(), hasLength(KeyProofPurpose.values.length));
      for (final (index, purpose) in KeyProofPurpose.values.indexed) {
        expect(
          keyProofMessage(
            challenge,
            nonce,
            instanceUrl: 'https://learn.halkyon.eu/',
            purpose: purpose,
            digest: [index],
          ),
          device.keyProofMessage(
            challenge.toBytes(),
            nonce,
            instanceUrl: 'https://learn.halkyon.eu/',
            purpose: device.KeyProofPurpose.values[index],
            digest: [index],
          ),
          reason: purpose.label,
        );
      }
    });

    test("binds SRP's identity as devices do, for every purpose, with the "
        'digest of what it sets', () {
      final challenge = UuidValue.fromString(
        '01994a3c-7b2e-7c00-8a1b-0123456789ab',
      );
      final digest = List.generate(32, (i) => 255 - i);

      expect(
        PasswordProofPurpose.values.map((purpose) => purpose.label),
        device.PasswordProofPurpose.values.map((purpose) => purpose.label),
      );
      for (final purpose in PasswordProofPurpose.values) {
        expect(
          passwordIdentity(
            challenge,
            'https://learn.halkyon.eu',
            purpose: purpose,
            digest: digest,
          ),
          device.passwordIdentity(
            challenge.toBytes(),
            'https://LEARN.halkyon.eu/',
            purpose: device.PasswordProofPurpose.values.byName(purpose.name),
            digest: digest,
          ),
          reason: purpose.name,
        );
      }
      expect(
        passwordIdentity(challenge, 'https://learn.halkyon.eu/'),
        device.passwordIdentity(
          challenge.toBytes(),
          'https://learn.halkyon.eu/',
        ),
      );
    });

    test("digests a new phrase and an authenticator's ID as devices do", () {
      final keys = WrappedKeys(
        nonce: ByteData.sublistView(Uint8List.fromList([1, 2])),
        cipherText: ByteData.sublistView(Uint8List.fromList([3, 4, 5])),
      );
      final proofKey = ByteData.sublistView(Uint8List.fromList([6, 7]));
      final id = UuidValue.fromString('01994a3c-7b2e-7c00-8a1b-0123456789ab');

      expect(
        newPhraseDigest(keys, proofKey),
        device.newPhraseDigest(
          keysNonce: [1, 2],
          keysCipherText: [3, 4, 5],
          proofKey: [6, 7],
        ),
      );
      expect(authenticatorDigest(id), device.authenticatorDigest(id.toBytes()));
      expect(
        passkeyDigest(id, '{"answer": "ä"}', keys),
        device.passkeyDigest(
          ceremony: id.toBytes(),
          response: '{"answer": "ä"}',
          keysNonce: [1, 2],
          keysCipherText: [3, 4, 5],
        ),
      );
      expect(
        passkeyRemovalDigest(id),
        device.passkeyRemovalDigest(id.toBytes()),
      );
    });

    test('proves nothing for what only SimpleLogin accounts proved (ADR '
        "0055, D7): the phrase's proofs are for an authenticator's reset and "
        "a password's alone, and no password proof sets the keys' proof "
        'key', () {
      expect(KeyProofPurpose.values.map((purpose) => purpose.label), [
        'authenticator reset',
        'password reset',
      ]);
      expect(
        PasswordProofPurpose.values.map((purpose) => purpose.label),
        isNot(contains('keys proof key')),
      );
    });

    test('writes base URLs as devices do', () {
      for (final url in [
        'https://learn.halkyon.eu/',
        'HTTPS://Learn.Halkyon.EU:443',
        'http://localhost:0',
        'http://localhost:80/',
        'https://example.org:8443/learn?x#y',
        'http://[::1]:8080/',
      ]) {
        expect(
          canonicalInstanceUrl(url),
          device.canonicalInstanceUrl(url),
          reason: url,
        );
      }
    });

    test("takes the base URL a device names only where it is the instance's "
        'own, written any way, but in development', () {
      expect(
        deviceInstanceUrl(
          runMode: ServerpodRunMode.production,
          publicUrl: 'https://learn.halkyon.eu:443/',
          claimed: ' HTTPS://Learn.Halkyon.eu ',
        ),
        'https://learn.halkyon.eu/',
      );
      for (final runMode in [
        ServerpodRunMode.production,
        ServerpodRunMode.staging,
        ServerpodRunMode.test,
      ]) {
        for (final claimed in [
          'https://learn.evil.example/',
          'https://learn.halkyon.eu:8443/',
          'https://learn.halkyon.eu/evil/',
          'http://learn.halkyon.eu/',
          'learn.halkyon.eu',
          'not a url at all',
        ]) {
          expect(
            () => deviceInstanceUrl(
              runMode: runMode,
              publicUrl: 'https://learn.halkyon.eu:443/',
              claimed: claimed,
            ),
            throwsA(
              isA<PasswordRefusedException>().having(
                (refused) => refused.reason,
                'reason',
                PasswordRefusal.otherInstance,
              ),
            ),
            reason: '$runMode $claimed',
          );
        }
      }
      expect(
        deviceInstanceUrl(
          runMode: ServerpodRunMode.development,
          publicUrl: 'http://localhost:8080/',
          claimed: 'http://10.0.2.2:8080',
        ),
        'http://10.0.2.2:8080/',
      );
      expect(
        () => deviceInstanceUrl(
          runMode: ServerpodRunMode.development,
          publicUrl: 'http://localhost:8080/',
          claimed: '10.0.2.2',
        ),
        throwsA(isA<PasswordRefusedException>()),
      );
    });

    test("checks Ed25519 signatures as RFC 8032's test vector 2", () async {
      // RFC 8032, 7.1, TEST 2.
      final publicKey = _hex(
        '3d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c',
      );
      final message = _hex('72');
      final signature = _hex(
        '92a009a9f0d4cab8720e820b5f642540a2b27b5416503f8fb3762223ebdb69da'
        '085ac1e43e15996e458f3613d0f11d8c387b2eaeb4302aeeb00d291612bb0c00',
      );

      expect(
        await isAccountSignature(
          message,
          signature: signature,
          publicKey: publicKey,
        ),
        isTrue,
      );
      expect(
        await isAccountSignature(
          _hex('73'),
          signature: signature,
          publicKey: publicKey,
        ),
        isFalse,
      );
      final changed = Uint8List.fromList(signature)..[0] ^= 1;
      expect(
        await isAccountSignature(
          message,
          signature: changed,
          publicKey: publicKey,
        ),
        isFalse,
      );
    });

    test('refuses what is malformed rather than failing', () async {
      final message = Uint8List(3);
      expect(
        await isAccountSignature(
          message,
          signature: Uint8List(63),
          publicKey: Uint8List(32),
        ),
        isFalse,
      );
      expect(
        await isAccountSignature(
          message,
          signature: Uint8List(64),
          publicKey: Uint8List(31),
        ),
        isFalse,
      );
      expect(
        await isAccountSignature(
          message,
          signature: Uint8List(64),
          publicKey: Uint8List(32)..fillRange(0, 32, 0xff),
        ),
        isFalse,
      );
    });

    test('signs its challenge alone: another challenge or nonce makes '
        'another message', () async {
      final keys = await Ed25519().newKeyPairFromSeed(List.filled(32, 3));
      final publicKey = (await keys.extractPublicKey()).bytes;
      final challenge = UuidValue.fromString(
        '01a15902-7e93-77fd-9704-4a7dc81613f6',
      );
      final nonce = List.filled(32, 9);
      final signature = (await Ed25519().sign(
        _message(challenge, nonce),
        keyPair: keys,
      )).bytes;

      expect(
        await isAccountSignature(
          _message(challenge, nonce),
          signature: signature,
          publicKey: publicKey,
        ),
        isTrue,
      );
      expect(
        await isAccountSignature(
          _message(
            UuidValue.fromString('01a15902-7e93-77fd-9704-4a7dc81613f7'),
            nonce,
          ),
          signature: signature,
          publicKey: publicKey,
        ),
        isFalse,
      );
      expect(
        await isAccountSignature(
          _message(challenge, List.filled(32, 8)),
          signature: signature,
          publicKey: publicKey,
        ),
        isFalse,
      );
    });

    test('decoy keys from a seed are points of the curve, the same for the '
        'same seed', () async {
      final seed = List.filled(32, 5);
      final key = await ed25519PublicKeyFromSeed(seed);

      expect(key, hasLength(32));
      expect(await ed25519PublicKeyFromSeed(seed), key);
      expect(
        key,
        (await (await Ed25519().newKeyPairFromSeed(
          seed,
        )).extractPublicKey()).bytes,
      );
    });

    test(
      'decoy X25519 keys from a seed are points of the prime-order '
      "subgroup, as devices' keys are, and random bytes mostly aren't",
      () async {
        for (var i = 0; i < 20; i++) {
          final seed = List.generate(32, (j) => (i * 31 + j * 17) % 256);
          final decoy = await x25519PublicKeyFromSeed(seed);
          expect(await x25519PublicKeyFromSeed(seed), decoy);
          expect(isX25519PublicKey(decoy), isTrue);
          final made = await (await X25519().newKeyPair()).extractPublicKey();
          expect(isX25519PublicKey(made.bytes), isTrue);
        }
        // The check itself: of byte strings that aren't keys, few pass.
        var passing = 0;
        for (var i = 0; i < 64; i++) {
          final bytes = List.generate(32, (j) => (i * 131 + j * 29 + 7) % 256);
          if (isX25519PublicKey(bytes)) {
            passing++;
          }
        }
        expect(passing, lessThan(16));
      },
    );
  });
}
