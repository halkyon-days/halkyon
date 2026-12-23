/// The page's half of the hand-back seal (Halkyon's ADR 0077, D11), in pure
/// Dart for the browser: X25519 between a key pair the page makes for this
/// one hand-back and the app's public key, through HKDF-SHA-256 under the
/// label and both public keys (the page's first), the key of an
/// XChaCha20-Poly1305 seal whose associated data is the hand-off's state.
/// The app opens it with libsodium (halkyone_keys' `openHandBack`); the tests
/// hold the two to each other.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

const _label = 'halkyon passkey hand-back v1';

/// [message] sealed to the app's [publicKey] for the hand-off's [state]: the
/// page's public key, the 24-byte nonce, the ciphertext and its 16-byte tag.
Future<Uint8List> sealHandBack(
  Uint8List publicKey,
  String state,
  List<int> message,
) async {
  if (publicKey.length != 32) {
    throw ArgumentError.value(publicKey.length, 'publicKey', 'not 32 bytes');
  }
  const x25519 = DartX25519();
  final page = await x25519.newKeyPair();
  final pagePublic = (await page.extractPublicKey()).bytes;
  final shared = Uint8List.fromList(
    await (await x25519.sharedSecretKey(
      keyPair: page,
      remotePublicKey: SimplePublicKey(publicKey, type: KeyPairType.x25519),
    )).extractBytes(),
  );
  if (shared.every((byte) => byte == 0)) {
    // a public key of low order, which libsodium refuses too
    throw ArgumentError.value(publicKey, 'publicKey', 'gives no secret');
  }
  final key = _hkdf(shared, [
    ...utf8.encode(_label),
    ...pagePublic,
    ...publicKey,
  ]);
  shared.fillRange(0, shared.length, 0);
  const aead = DartXchacha20.poly1305Aead();
  final box = await aead.encrypt(
    message,
    secretKey: SecretKey(key),
    nonce: aead.newNonce(),
    aad: utf8.encode(state),
  );
  key.fillRange(0, key.length, 0);
  return Uint8List.fromList([
    ...pagePublic,
    ...box.nonce,
    ...box.cipherText,
    ...box.mac.bytes,
  ]);
}

/// HKDF-SHA-256 (RFC 5869) to 32 bytes, its salt empty (HashLen zeros), as
/// halkyone_keys' `hkdfSha256` makes it.
Uint8List _hkdf(List<int> input, List<int> info) {
  final pseudoRandom = crypto.Hmac(
    crypto.sha256,
    Uint8List(32),
  ).convert(input).bytes;
  return Uint8List.fromList(
    crypto.Hmac(crypto.sha256, pseudoRandom).convert([...info, 1]).bytes,
  );
}
