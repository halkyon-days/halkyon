import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:halkyone_keys/src/key_refused.dart';
import 'package:sodium/sodium_sumo.dart';

// What a passkey opens an account's keys with (Halkyon's ADR 0077, D7; ADR
// 0084, D15): its PRF output, which never leaves the device.

/// The PRF salt every passkey is asked for (`prf.eval.first`), the same on
/// every instance: a SHA-256 of a label. Never changed: another salt opens
/// nothing wrapped before.
final Uint8List passkeyPrfSalt = Uint8List.fromList(
  sha256.convert(utf8.encode('halkyon passkey seal v1')).bytes,
);

/// The PRF output's length (HMAC-SHA-256's, as WebAuthn's PRF gives it).
const _prfBytes = 32;

/// The key that wraps an account's private keys (`wrapAccountKeys`) for the
/// passkey [passkeyId], from its PRF output [prf] for [passkeyPrfSalt] (ADR
/// 0084, D15): HKDF-SHA-256 under a label of its own and the passkey's ID, so
/// keys wrapped for one passkey never open as another's. Refused
/// ([KeyRefusal.malformed]) for a PRF output of another length. The caller
/// disposes of it.
SecureKey passkeyWrappingKey(
  SodiumSumo sodium,
  Uint8List prf,
  Uint8List passkeyId,
) {
  if (prf.length != _prfBytes || passkeyId.isEmpty) {
    throw const KeyRefused(KeyRefusal.malformed);
  }
  final bytes = hkdfSha256(
    prf,
    salt: Uint8List(0),
    info: [...utf8.encode('halkyon passkey keys v1'), 0, ...passkeyId],
    length: sodium.crypto.aeadXChaCha20Poly1305IETF.keyBytes,
  );
  try {
    return sodium.secureCopy(bytes);
  } finally {
    bytes.fillRange(0, bytes.length, 0);
  }
}

/// HKDF-SHA-256 (RFC 5869): [length] bytes from [input] under [salt] and
/// [info]; an empty salt is HashLen zeros, as the RFC has it.
Uint8List hkdfSha256(
  List<int> input, {
  required List<int> salt,
  required List<int> info,
  required int length,
}) {
  final pseudoRandom = Hmac(
    sha256,
    salt.isEmpty ? Uint8List(32) : salt,
  ).convert(input).bytes;
  final out = BytesBuilder(copy: false);
  var block = <int>[];
  for (var i = 1; out.length < length; i++) {
    block = Hmac(sha256, pseudoRandom).convert([...block, ...info, i]).bytes;
    out.add(block);
  }
  return Uint8List.sublistView(out.takeBytes(), 0, length);
}
