import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_keys/src/key_refused.dart';
import 'package:halkyone_keys/src/passkey_wrapping.dart';
import 'package:sodium/sodium_sumo.dart';

/// What the instance's passkey page hands back to an app on Linux (Halkyon's
/// ADR 0077, D11), sealed to a key pair the app makes for that one sign-in:
/// X25519 between the app's key and one the page makes, through HKDF-SHA-256
/// under [_label] and both public keys, the key of an XChaCha20-Poly1305
/// seal whose associated data is the sign-in's random state. The page seals
/// with pure Dart (halkyone_passkey_page), the app opens with libsodium; the
/// two are held to each other in the page's tests.

const _label = 'halkyon passkey hand-back v1';

/// The bytes a hand-back adds to what it carries: the page's public key, a
/// 24-byte nonce and a 16-byte tag.
const handBackOverhead = 32 + 24 + 16;

/// A key pair for one hand-back: its public key goes to the page, its secret one
/// stays and is disposed of once the hand-back is opened.
typedef HandBackKeys = ({Uint8List publicKey, SecureKey secretKey});

/// A new [HandBackKeys].
HandBackKeys handBackKeys(SodiumSumo sodium) {
  final scalarmult = sodium.crypto.scalarmult;
  final secretKey = sodium.secureRandom(scalarmult.scalarBytes);
  return (
    publicKey: Uint8List.fromList(scalarmult.base(n: secretKey)),
    secretKey: secretKey,
  );
}

/// [message] sealed to [publicKey] for the sign-in [state], as the page seals
/// it: the page's public key, the nonce, the ciphertext and its tag.
Uint8List sealHandBack(
  SodiumSumo sodium,
  Uint8List publicKey,
  String state,
  List<int> message,
) {
  final page = handBackKeys(sodium);
  try {
    final aead = sodium.crypto.aeadXChaCha20Poly1305IETF;
    final key = _key(sodium, page.secretKey, page.publicKey, publicKey);
    try {
      final nonce = sodium.randombytes.buf(aead.nonceBytes);
      return Uint8List.fromList([
        ...page.publicKey,
        ...nonce,
        ...aead.encrypt(
          message: Uint8List.fromList(message),
          additionalData: Uint8List.fromList(utf8.encode(state)),
          nonce: nonce,
          key: key,
        ),
      ]);
    } finally {
      key.dispose();
    }
  } finally {
    page.secretKey.dispose();
  }
}

/// What [sealed] carries, opened by [keys] for the sign-in [state]: refused
/// as [KeyRefusal.malformed] for what is too short to be a hand-back, and
/// [KeyRefusal.wrongKeyOrTampered] for one sealed to another key, for
/// another state, or changed since.
Uint8List openHandBack(
  SodiumSumo sodium,
  HandBackKeys keys,
  String state,
  Uint8List sealed,
) {
  final aead = sodium.crypto.aeadXChaCha20Poly1305IETF;
  if (sealed.length < handBackOverhead) {
    throw const KeyRefused(KeyRefusal.malformed);
  }
  final pagePublic = Uint8List.sublistView(sealed, 0, 32);
  final SecureKey key;
  try {
    key = _key(sodium, keys.secretKey, keys.publicKey, null, pagePublic);
  } on SodiumException {
    // a public key of low order, which gives no shared secret
    throw const KeyRefused(KeyRefusal.wrongKeyOrTampered);
  }
  try {
    return Uint8List.fromList(
      aead.decrypt(
        cipherText: Uint8List.sublistView(sealed, 32 + aead.nonceBytes),
        additionalData: Uint8List.fromList(utf8.encode(state)),
        nonce: Uint8List.sublistView(sealed, 32, 32 + aead.nonceBytes),
        key: key,
      ),
    );
  } on SodiumException {
    throw const KeyRefused(KeyRefusal.wrongKeyOrTampered);
  } finally {
    key.dispose();
  }
}

/// The seal's key from X25519 of [secretKey] (whose public half is [own])
/// with the other side's public key: [appPublic] where [own] is the page's,
/// [pagePublic] where it is the app's. The info names the page's key first.
SecureKey _key(
  SodiumSumo sodium,
  SecureKey secretKey,
  Uint8List own,
  Uint8List? appPublic, [
  Uint8List? pagePublic,
]) {
  final other = appPublic ?? pagePublic!;
  final shared = sodium.crypto.scalarmult(n: secretKey, p: other);
  final sharedBytes = shared.extractBytes();
  shared.dispose();
  final page = appPublic != null ? own : pagePublic!;
  final app = appPublic ?? own;
  final bytes = hkdfSha256(
    sharedBytes,
    salt: Uint8List(0),
    info: [...utf8.encode(_label), ...page, ...app],
    length: sodium.crypto.aeadXChaCha20Poly1305IETF.keyBytes,
  );
  sharedBytes.fillRange(0, sharedBytes.length, 0);
  try {
    return sodium.secureCopy(bytes);
  } finally {
    bytes.fillRange(0, bytes.length, 0);
  }
}
