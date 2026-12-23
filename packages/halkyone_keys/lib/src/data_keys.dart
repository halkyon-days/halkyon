import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_keys/src/account_keys.dart';
import 'package:halkyone_keys/src/key_refused.dart';
import 'package:sodium/sodium_sumo.dart';

/// Data keys (ADR 0017): a random key per store (Todo's agenda, a private
/// studyset), which encrypts its content (`sealContent`) and is itself
/// sealed to the account's public key, so every device that opens the
/// account opens the store. Sharing a store later seals its key to the other
/// person's key too. A sealed box is anonymous, and the register knows every
/// account's public key, so a sealed key is also signed by whoever sealed it
/// (the second reading's M7): a key the register made and sealed itself
/// never opens, and no device encrypts with a key the register holds.

/// What a sealed key's signature binds itself to besides the box: a label
/// naming the format.
final _sealLabel = utf8.encode('halkyon data key v1');

/// A store's key, in libsodium's guarded memory until [dispose].
final class DataKey._(
  /// Its ID, which the content it seals names (ADR 0002's `keyId`).
  final String keyId,

  /// The key itself (XChaCha20-Poly1305's 256 bits).
  final SecureKey key,
) {
  /// A new key named [keyId].
  factory generate(SodiumSumo sodium, String keyId) => DataKey._(
    _checkedId(keyId),
    sodium.crypto.aeadXChaCha20Poly1305IETF.keygen(),
  );

  /// Wipes and frees the key, which may not be read afterwards.
  void dispose() => key.dispose();
}

/// [dataKey] sealed to the account whose encryption public key is [to]
/// (libsodium's sealed box: X25519 and XSalsa20-Poly1305), its ID sealed
/// with it, so it opens only as the key it was; and signed by [sealer]
/// (Ed25519, over a label, [to] and the box), so it opens only as sealed
/// by them: the signature's 64 bytes, then the box.
Uint8List sealDataKey(
  SodiumSumo sodium,
  DataKey dataKey, {
  required Uint8List to,
  required AccountKeys sealer,
}) {
  final id = utf8.encode(dataKey.keyId);
  // As account keys are wrapped, the key leaves guarded memory for this
  // moment only, straight into the message (no copy of it on the way).
  final message = Uint8List(1 + id.length + dataKey.key.length)
    ..[0] = id.length
    ..setAll(1, id);
  dataKey.key.runUnlockedSync(
    (bytes) => message.setAll(1 + id.length, bytes),
  );
  final Uint8List box;
  try {
    box = sodium.crypto.box.seal(message: message, publicKey: to);
  } finally {
    message.fillRange(0, message.length, 0);
  }
  final signature = sodium.crypto.sign.detached(
    message: _signed(to, box),
    secretKey: sealer.signing.secretKey,
  );
  return Uint8List.fromList([...signature, ...box]);
}

/// The data key named [keyId] that [sealed] holds, opened with the
/// account's [keys], sealed by the account whose signing public key is
/// [sealedBy] (the account itself, or whoever shared the store); refused
/// ([KeyRefused]) for a signature that isn't theirs over this box for this
/// account, or anything changed ([KeyRefusal.forgedSignature]), another
/// account's keys ([KeyRefusal.wrongKeyOrTampered]), or a key sealed under
/// another ID ([KeyRefusal.wrongDataKey]).
DataKey openDataKey(
  SodiumSumo sodium,
  Uint8List sealed, {
  required String keyId,
  required AccountKeys keys,
  required Uint8List sealedBy,
}) {
  final signatureBytes = sodium.crypto.sign.bytes;
  if (sealed.length <= signatureBytes ||
      sealedBy.length != sodium.crypto.sign.publicKeyBytes) {
    throw const KeyRefused(KeyRefusal.forgedSignature);
  }
  final box = Uint8List.sublistView(sealed, signatureBytes);
  // Of a box's least length or longer, as libsodium throws a RangeError for
  // shorter ones, which nothing above expects.
  if (box.length < sodium.crypto.box.sealBytes) {
    throw const KeyRefused(KeyRefusal.malformed);
  }
  if (!sodium.crypto.sign.verifyDetached(
    message: _signed(keys.encryptionPublicKey, box),
    signature: Uint8List.sublistView(sealed, 0, signatureBytes),
    publicKey: sealedBy,
  )) {
    throw const KeyRefused(KeyRefusal.forgedSignature);
  }
  final Uint8List message;
  try {
    message = sodium.crypto.box.sealOpen(
      cipherText: box,
      publicKey: keys.encryptionPublicKey,
      secretKey: keys.encryption.secretKey,
    );
  } on SodiumException {
    throw const KeyRefused(KeyRefusal.wrongKeyOrTampered);
  }
  try {
    final idLength = message.isEmpty ? -1 : message.first;
    final keyBytes = sodium.crypto.aeadXChaCha20Poly1305IETF.keyBytes;
    if (idLength < 0 || message.length != 1 + idLength + keyBytes) {
      throw const KeyRefused(KeyRefusal.wrongKeyOrTampered);
    }
    // The ID's bytes compared as sealed, not decoded: no two IDs match.
    final sealedId = Uint8List.sublistView(message, 1, 1 + idLength);
    final id = utf8.encode(keyId);
    if (sealedId.length != id.length) {
      throw const KeyRefused(KeyRefusal.wrongDataKey);
    }
    final idMatches = sodium.memcmp(sealedId, id);
    if (!idMatches) {
      throw const KeyRefused(KeyRefusal.wrongDataKey);
    }
    return DataKey._(
      keyId,
      sodium.secureCopy(Uint8List.sublistView(message, 1 + idLength)),
    );
  } finally {
    message.fillRange(0, message.length, 0);
  }
}

/// What a sealed key's signature covers: the label, the account it is
/// sealed to and the box, each after its length.
Uint8List _signed(Uint8List to, Uint8List box) {
  final bytes = BytesBuilder(copy: false);
  for (final part in [_sealLabel, to, box]) {
    bytes
      ..add([
        (part.length >> 24) & 0xff,
        (part.length >> 16) & 0xff,
        (part.length >> 8) & 0xff,
        part.length & 0xff,
      ])
      ..add(part);
  }
  return bytes.takeBytes();
}

/// [keyId] if it is one: 1 to 255 bytes of UTF-8, as a sealed key carries
/// its ID's length in one byte.
String _checkedId(String keyId) {
  final length = utf8.encode(keyId).length;
  if (length == 0 || length > 255) {
    throw ArgumentError.value(keyId, 'keyId', 'must be 1 to 255 bytes');
  }
  return keyId;
}
