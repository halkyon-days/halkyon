import 'dart:typed_data';

import 'package:halkyone_keys/src/open_contents_types.dart';
import 'package:halkyone_keys/src/sealed_content.dart';
import 'package:sodium/sodium_sumo.dart';

/// [items] opened, each as `openContent` opens it, in order: its plain text,
/// or null where it doesn't open. [dataKeys] are the keys' bytes by their
/// ID, wiped here once taken; [signers] the signing public keys trusted for
/// each key, any of whose signature makes content genuine. Through
/// libsodium's API, item by item: in a browser.
List<Uint8List?> openContents(
  SodiumSumo sodium,
  List<ContentToOpen> items, {
  required Map<String, Uint8List> dataKeys,
  required Map<String, List<Uint8List>> signers,
}) {
  final aead = sodium.crypto.aeadXChaCha20Poly1305IETF;
  final keys = <String, SecureKey>{
    for (final MapEntry(key: id, value: bytes) in dataKeys.entries)
      if (bytes.length == aead.keyBytes) id: SecureKey.fromList(sodium, bytes),
  };
  for (final bytes in dataKeys.values) {
    bytes.fillRange(0, bytes.length, 0);
  }
  try {
    return [
      for (final (:sealed, :context) in items)
        _open(sodium, sealed, context, keys, signers),
    ];
  } finally {
    for (final key in keys.values) {
      key.dispose();
    }
  }
}

Uint8List? _open(
  SodiumSumo sodium,
  SealedContent sealed,
  List<int> context,
  Map<String, SecureKey> keys,
  Map<String, List<Uint8List>> signers,
) {
  final key = keys[sealed.keyId];
  final trusted = signers[sealed.keyId];
  final aead = sodium.crypto.aeadXChaCha20Poly1305IETF;
  final sign = sodium.crypto.sign;
  if (key == null ||
      trusted == null ||
      sealed.signature.length != sign.bytes ||
      sealed.nonce.length != aead.nonceBytes ||
      sealed.payload.length < aead.aBytes) {
    return null;
  }
  final message = signedContentMessage(
    sealed.keyId,
    sealed.nonce,
    sealed.payload,
    context,
  );
  if (!trusted.any(
    (signer) =>
        signer.length == sign.publicKeyBytes &&
        sign.verifyDetached(
          message: message,
          signature: sealed.signature,
          publicKey: signer,
        ),
  )) {
    return null;
  }
  try {
    return aead.decrypt(
      cipherText: sealed.payload,
      nonce: sealed.nonce,
      key: key,
      additionalData: contentAdditionalData(sealed.keyId, context),
    );
  } on SodiumException {
    return null;
  }
}

/// Whether each of [signatures] is [publicKey]'s over its message, in
/// order.
List<bool> verifySignatures(
  SodiumSumo sodium,
  List<SignatureToCheck> signatures, {
  required Uint8List publicKey,
}) {
  final sign = sodium.crypto.sign;
  return [
    for (final (:message, :signature) in signatures)
      signature.length == sign.bytes &&
          publicKey.length == sign.publicKeyBytes &&
          sign.verifyDetached(
            message: Uint8List.fromList(message),
            signature: Uint8List.fromList(signature),
            publicKey: publicKey,
          ),
  ];
}
