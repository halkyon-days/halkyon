import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_keys/src/account_keys.dart';
import 'package:halkyone_keys/src/data_keys.dart';
import 'package:halkyone_keys/src/key_refused.dart';
import 'package:sodium/sodium_sumo.dart';

/// Content sealed for the people who hold a store's data key (ADR 0017), in
/// ADR 0002's envelope: the key's ID, a random nonce, and the encrypted
/// payload (XChaCha20-Poly1305), with its author's Ed25519 signature beside.
///
/// The authenticated data and the signature both take a `context` the
/// caller names: what the content is (its table and row, say), so a server
/// can't move one row's sealed content into another's place unnoticed.

/// The version both the authenticated data and the signature start with.
final _contentLabel = utf8.encode('halkyon content v1');

/// What a store's content becomes: ADR 0002's `keyId`, `nonce` and
/// `payload`, and the author's [signature].
final class const SealedContent({
  /// The data key's ID.
  required final String keyId,

  /// XChaCha20-Poly1305's nonce, random for every sealing.
  required final Uint8List nonce,

  /// The encrypted content.
  required final Uint8List payload,

  /// The author's detached Ed25519 signature over all of it.
  required final Uint8List signature,
});

/// [plainText] sealed with [dataKey], signed by [author], for the
/// [context] it is stored in.
SealedContent sealContent(
  SodiumSumo sodium, {
  required Uint8List plainText,
  required DataKey dataKey,
  required AccountKeys author,
  required List<int> context,
}) {
  final aead = sodium.crypto.aeadXChaCha20Poly1305IETF;
  final nonce = sodium.randombytes.buf(aead.nonceBytes);
  final payload = aead.encrypt(
    message: plainText,
    nonce: nonce,
    key: dataKey.key,
    additionalData: contentAdditionalData(dataKey.keyId, context),
  );
  return SealedContent(
    keyId: dataKey.keyId,
    nonce: nonce,
    payload: payload,
    signature: sodium.crypto.sign.detached(
      message: signedContentMessage(dataKey.keyId, nonce, payload, context),
      secretKey: author.signing.secretKey,
    ),
  );
}

/// What [sealed] holds, its signature checked against the author's
/// [authorSigningPublicKey] first, then opened with [dataKey] for the
/// [context] it is stored in; refused ([KeyRefused]) for another data key,
/// a signature that doesn't check (changed, or someone else's), or content
/// that doesn't open.
Uint8List openContent(
  SodiumSumo sodium,
  SealedContent sealed, {
  required DataKey dataKey,
  required Uint8List authorSigningPublicKey,
  required List<int> context,
}) {
  if (sealed.keyId != dataKey.keyId) {
    throw const KeyRefused(KeyRefusal.wrongDataKey);
  }
  if (sealed.signature.length != sodium.crypto.sign.bytes ||
      authorSigningPublicKey.length != sodium.crypto.sign.publicKeyBytes ||
      !sodium.crypto.sign.verifyDetached(
        message: signedContentMessage(
          sealed.keyId,
          sealed.nonce,
          sealed.payload,
          context,
        ),
        signature: sealed.signature,
        publicKey: authorSigningPublicKey,
      )) {
    throw const KeyRefused(KeyRefusal.forgedSignature);
  }
  final aead = sodium.crypto.aeadXChaCha20Poly1305IETF;
  if (sealed.nonce.length != aead.nonceBytes ||
      sealed.payload.length < aead.aBytes) {
    throw const KeyRefused(KeyRefusal.wrongKeyOrTampered);
  }
  try {
    return aead.decrypt(
      cipherText: sealed.payload,
      nonce: sealed.nonce,
      key: dataKey.key,
      additionalData: contentAdditionalData(sealed.keyId, context),
    );
  } on SodiumException {
    throw const KeyRefused(KeyRefusal.wrongKeyOrTampered);
  }
}

/// The authenticated data of content sealed with the key [keyId] for the
/// [context] it is stored in: the label, the key's ID and the context, each
/// with its length.
Uint8List contentAdditionalData(String keyId, List<int> context) =>
    _framed([utf8.encode(keyId), context]);

/// What the author signs: the label, then the key's ID, the nonce, the
/// payload and the context, each with its length.
Uint8List signedContentMessage(
  String keyId,
  Uint8List nonce,
  Uint8List payload,
  List<int> context,
) => _framed([utf8.encode(keyId), nonce, payload, context]);

/// [parts] after the label, each led by its length in four bytes, so no two
/// sequences of parts frame alike.
Uint8List _framed(List<List<int>> parts) {
  final out = BytesBuilder(copy: false)..add(_contentLabel);
  for (final part in parts) {
    out
      ..add((ByteData(4)..setUint32(0, part.length)).buffer.asUint8List())
      ..add(part);
  }
  return out.toBytes();
}
