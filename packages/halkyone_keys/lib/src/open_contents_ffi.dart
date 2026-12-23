import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:halkyone_keys/src/open_contents_types.dart';
import 'package:halkyone_keys/src/sealed_content.dart';
import 'package:sodium/sodium.ffi.dart' show LibSodiumFFI;
import 'package:sodium/sodium_sumo.dart';

const _sodium = LibSodiumFFI();

/// [items] opened, each as `openContent` opens it, in order: its plain text,
/// or null where it doesn't open. [dataKeys] are the keys' bytes by their
/// ID, wiped here once taken into guarded memory; [signers] the signing
/// public keys trusted for each key, any of whose signature makes content
/// genuine. libsodium called directly, each item's bytes in ordinary memory:
/// on the VM. [sodium] is libsodium initialised on this isolate.
List<Uint8List?> openContents(
  SodiumSumo sodium,
  List<ContentToOpen> items, {
  required Map<String, Uint8List> dataKeys,
  required Map<String, List<Uint8List>> signers,
}) {
  final keyBytes = _sodium.crypto_aead_xchacha20poly1305_ietf_keybytes();
  final keys = <String, Pointer<UnsignedChar>>{};
  try {
    for (final MapEntry(key: id, value: bytes) in dataKeys.entries) {
      if (bytes.length == keyBytes) {
        final key = _sodium.sodium_malloc(keyBytes).cast<UnsignedChar>();
        if (key == nullptr) {
          throw StateError('libsodium refused guarded memory');
        }
        key.cast<Uint8>().asTypedList(keyBytes).setAll(0, bytes);
        _sodium.sodium_mprotect_readonly(key.cast());
        keys[id] = key;
      }
      bytes.fillRange(0, bytes.length, 0);
    }
    return [
      for (final (:sealed, :context) in items)
        using((arena) => _open(arena, sealed, context, keys, signers)),
    ];
  } finally {
    for (final key in keys.values) {
      _sodium.sodium_free(key.cast());
    }
  }
}

Uint8List? _open(
  Arena arena,
  SealedContent sealed,
  List<int> context,
  Map<String, Pointer<UnsignedChar>> keys,
  Map<String, List<Uint8List>> signers,
) {
  final key = keys[sealed.keyId];
  final trusted = signers[sealed.keyId];
  final aBytes = _sodium.crypto_aead_xchacha20poly1305_ietf_abytes();
  if (key == null ||
      trusted == null ||
      sealed.signature.length != _sodium.crypto_sign_bytes() ||
      sealed.nonce.length !=
          _sodium.crypto_aead_xchacha20poly1305_ietf_npubbytes() ||
      sealed.payload.length < aBytes) {
    return null;
  }
  final message = signedContentMessage(
    sealed.keyId,
    sealed.nonce,
    sealed.payload,
    context,
  );
  final messagePointer = _copy(arena, message);
  final signature = _copy(arena, sealed.signature);
  final publicKeyBytes = _sodium.crypto_sign_publickeybytes();
  final genuine = trusted.any(
    (signer) =>
        signer.length == publicKeyBytes &&
        _sodium.crypto_sign_verify_detached(
              signature,
              messagePointer,
              message.length,
              _copy(arena, signer),
            ) ==
            0,
  );
  if (!genuine) {
    return null;
  }
  final additional = contentAdditionalData(sealed.keyId, context);
  final plainLength = sealed.payload.length - aBytes;
  final plain = arena<UnsignedChar>(plainLength == 0 ? 1 : plainLength);
  final written = arena<UnsignedLongLong>();
  if (_sodium.crypto_aead_xchacha20poly1305_ietf_decrypt(
        plain,
        written,
        nullptr,
        _copy(arena, sealed.payload),
        sealed.payload.length,
        _copy(arena, additional),
        additional.length,
        _copy(arena, sealed.nonce),
        key,
      ) !=
      0) {
    return null;
  }
  final opened = Uint8List.fromList(
    plain.cast<Uint8>().asTypedList(written.value),
  );
  // The plain text leaves no copy behind in freed memory.
  _sodium.sodium_memzero(plain.cast(), plainLength);
  return opened;
}

/// Whether each of [signatures] is [publicKey]'s over its message, in
/// order.
List<bool> verifySignatures(
  SodiumSumo sodium,
  List<SignatureToCheck> signatures, {
  required Uint8List publicKey,
}) {
  final signatureBytes = _sodium.crypto_sign_bytes();
  if (publicKey.length != _sodium.crypto_sign_publickeybytes()) {
    return [for (final _ in signatures) false];
  }
  return using((arena) {
    final key = _copy(arena, publicKey);
    return [
      for (final (:message, :signature) in signatures)
        signature.length == signatureBytes &&
            using(
              (each) =>
                  _sodium.crypto_sign_verify_detached(
                    _copy(each, signature),
                    _copy(each, message),
                    message.length,
                    key,
                  ) ==
                  0,
            ),
    ];
  });
}

/// [bytes] in memory [arena] frees; at least one byte, so an empty one
/// has an address too.
Pointer<UnsignedChar> _copy(Arena arena, List<int> bytes) {
  final pointer = arena<UnsignedChar>(bytes.isEmpty ? 1 : bytes.length);
  pointer.cast<Uint8>().asTypedList(bytes.length).setAll(0, bytes);
  return pointer;
}
