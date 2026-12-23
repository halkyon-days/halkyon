import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography/cryptography.dart';
import 'package:serverpod/serverpod.dart';

// The authenticators' TOTP secrets as the register keeps them (ADR 0017):
// sealed with XChaCha20-Poly1305 under a key derived from the instance's
// `totpKey`, which stays outside the database, and bound to the
// authenticator's row (its account and ID), so a secret copied into another
// row (someone's own authenticator into another's account) no longer opens.

/// The format's version, the sealed secret's first byte.
const _version = 1;

/// XChaCha20's nonce length.
const _nonceLength = 24;

/// Poly1305's tag length.
const _tagLength = 16;

final _aead = Xchacha20.poly1305Aead();

/// The 32-byte key the secrets are sealed with, from the instance's
/// [totpKey]: HMAC-SHA256 under it over a label, so the key the operator
/// typed is never used as it stands.
SecretKey _sealingKey(String totpKey) => SecretKey(
  crypto.Hmac(
    crypto.sha256,
    utf8.encode(totpKey),
  ).convert(utf8.encode('halkyon totp secrets v1')).bytes,
);

/// What the sealing binds the secret to: its row.
List<int> _boundTo(UuidValue account, UuidValue authenticator) =>
    utf8.encode('halkyon totp v1|${account.uuid}|${authenticator.uuid}');

/// [secret] sealed for the authenticator [authenticator] of [account] under
/// the instance's [totpKey]: the version, a random nonce, the cipher text and
/// its tag.
Future<ByteData> sealTotpSecret(
  List<int> secret, {
  required String totpKey,
  required UuidValue account,
  required UuidValue authenticator,
}) async {
  final box = await _aead.encrypt(
    secret,
    secretKey: _sealingKey(totpKey),
    nonce: _aead.newNonce(),
    aad: _boundTo(account, authenticator),
  );
  return ByteData.sublistView(
    Uint8List.fromList([
      _version,
      ...box.nonce,
      ...box.cipherText,
      ...box.mac.bytes,
    ]),
  );
}

/// The secret [sealed] holds for the authenticator [authenticator] of
/// [account]; throws a [StateError] when it doesn't open (another key,
/// another row's secret, or changed): the register's own fault, never the
/// person's.
Future<Uint8List> openTotpSecret(
  ByteData sealed, {
  required String totpKey,
  required UuidValue account,
  required UuidValue authenticator,
}) async {
  final bytes = Uint8List.sublistView(sealed);
  if (bytes.length < 1 + _nonceLength + _tagLength || bytes[0] != _version) {
    throw StateError('A TOTP secret in an unknown format.');
  }
  try {
    return Uint8List.fromList(
      await _aead.decrypt(
        SecretBox(
          bytes.sublist(1 + _nonceLength, bytes.length - _tagLength),
          nonce: bytes.sublist(1, 1 + _nonceLength),
          mac: Mac(bytes.sublist(bytes.length - _tagLength)),
        ),
        secretKey: _sealingKey(totpKey),
        aad: _boundTo(account, authenticator),
      ),
    );
  } on SecretBoxAuthenticationError {
    throw StateError("A TOTP secret doesn't open: another key, or changed.");
  }
}
