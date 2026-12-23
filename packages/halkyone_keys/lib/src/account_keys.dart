import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_keys/src/key_refused.dart';
import 'package:sodium/sodium_sumo.dart';

/// An account's key pairs (ADR 0017): X25519 to encrypt to (data keys are
/// sealed to it), Ed25519 to sign with (what the account writes carries its
/// signature). Made on the device; their private halves leave it only
/// wrapped ([wrapAccountKeys]), under the password's key-encryption key and
/// again under the recovery key, so the register keeps them and can never
/// use them.

/// What the wrapping binds itself to besides the public keys: a version, so
/// a later format can't be mistaken for this one.
final _wrappingLabel = utf8.encode('halkyon account keys v1');

/// The account's two key pairs, their private halves in libsodium's guarded
/// memory until [dispose].
final class AccountKeys._(
  /// X25519, to encrypt to.
  final KeyPair encryption,

  /// Ed25519, to sign with.
  final KeyPair signing,
) {
  /// New key pairs, made at sign-up (or, for someone anonymous, when the
  /// device first needs them).
  factory generate(SodiumSumo sodium) =>
      AccountKeys._(sodium.crypto.box.keyPair(), sodium.crypto.sign.keyPair());

  /// The key pairs of the secret keys a device kept (the keyring, once
  /// unlocked): X25519's 32 bytes and Ed25519's 64 (seed and public key),
  /// their public halves worked out from them; copied into guarded memory.
  /// Refused ([KeyRefused], [KeyRefusal.notTheAccountsKeys]) for keys of
  /// other lengths, or an Ed25519 key whose public half isn't its seed's.
  factory fromSecretKeys(
    SodiumSumo sodium, {
    required Uint8List encryptionSecretKey,
    required Uint8List signingSecretKey,
  }) {
    if (encryptionSecretKey.length != sodium.crypto.box.secretKeyBytes ||
        signingSecretKey.length != sodium.crypto.sign.secretKeyBytes) {
      throw const KeyRefused(KeyRefusal.notTheAccountsKeys);
    }
    final encryptionSecret = sodium.secureCopy(encryptionSecretKey);
    final signingSecret = sodium.secureCopy(signingSecretKey);
    final signingPublic = Uint8List.fromList(
      signingSecretKey.sublist(
        signingSecretKey.length - sodium.crypto.sign.publicKeyBytes,
      ),
    );
    final seed = sodium.crypto.sign.skToSeed(signingSecret);
    final derived = sodium.crypto.sign.seedKeyPair(seed);
    seed.dispose();
    final matches = sodium.memcmp(derived.publicKey, signingPublic);
    derived.secretKey.dispose();
    if (!matches) {
      encryptionSecret.dispose();
      signingSecret.dispose();
      throw const KeyRefused(KeyRefusal.notTheAccountsKeys);
    }
    return AccountKeys._(
      KeyPair(
        publicKey: sodium.crypto.scalarmult.base(n: encryptionSecret),
        secretKey: encryptionSecret,
      ),
      KeyPair(publicKey: signingPublic, secretKey: signingSecret),
    );
  }

  /// The public key data keys are sealed to; the register keeps and hands it
  /// out.
  Uint8List get encryptionPublicKey => encryption.publicKey;

  /// The public key the account's signatures check against.
  Uint8List get signingPublicKey => signing.publicKey;

  /// Wipes and frees both private keys, which may not be read afterwards.
  void dispose() {
    encryption.dispose();
    signing.dispose();
  }
}

/// An account's private keys sealed under one key (the password's
/// key-encryption key, or the recovery key): what the register keeps.
final class const WrappedAccountKeys({
  /// XChaCha20-Poly1305's nonce, random.
  required final Uint8List nonce,

  /// Both private keys, encrypted and authenticated.
  required final Uint8List cipherText,
}) {
  /// As [toJson] wrote it; a [FormatException] otherwise.
  factory fromJson(Map<String, Object?> json) => switch (json) {
    {'nonce': final String nonce, 'cipherText': final String cipherText} =>
      WrappedAccountKeys(
        nonce: base64Decode(nonce),
        cipherText: base64Decode(cipherText),
      ),
    _ => throw const FormatException('Not wrapped account keys'),
  };

  /// As kept with the account.
  Map<String, String> toJson() => {
    'nonce': base64Encode(nonce),
    'cipherText': base64Encode(cipherText),
  };
}

/// [keys]' private halves sealed under [wrappingKey] (XChaCha20-Poly1305,
/// a random nonce), bound to their public keys, so they open only as these
/// keys of this account.
WrappedAccountKeys wrapAccountKeys(
  SodiumSumo sodium,
  AccountKeys keys,
  SecureKey wrappingKey,
) {
  final aead = sodium.crypto.aeadXChaCha20Poly1305IETF;
  final nonce = sodium.randombytes.buf(aead.nonceBytes);
  // libsodium encrypts a plain buffer: the private keys are copied out of
  // guarded memory straight into it for this moment (no copy of each on
  // the way), and it is wiped right after.
  final encryptionBytes = sodium.crypto.box.secretKeyBytes;
  final plainText = Uint8List(
    encryptionBytes + sodium.crypto.sign.secretKeyBytes,
  );
  keys.encryption.secretKey.runUnlockedSync(
    (bytes) => plainText.setAll(0, bytes),
  );
  keys.signing.secretKey.runUnlockedSync(
    (bytes) => plainText.setAll(encryptionBytes, bytes),
  );
  try {
    return WrappedAccountKeys(
      nonce: nonce,
      cipherText: aead.encrypt(
        message: plainText,
        nonce: nonce,
        key: wrappingKey,
        additionalData: _boundTo(
          keys.encryptionPublicKey,
          keys.signingPublicKey,
        ),
      ),
    );
  } finally {
    plainText.fillRange(0, plainText.length, 0);
  }
}

/// The account's keys [wrapped] holds, opened with [wrappingKey]; refused
/// ([KeyRefused]) for the wrong key, anything changed, or keys that aren't
/// those of the public keys given (the register's record of the account).
AccountKeys unwrapAccountKeys(
  SodiumSumo sodium,
  WrappedAccountKeys wrapped,
  SecureKey wrappingKey, {
  required Uint8List encryptionPublicKey,
  required Uint8List signingPublicKey,
}) {
  if (encryptionPublicKey.length != sodium.crypto.box.publicKeyBytes ||
      signingPublicKey.length != sodium.crypto.sign.publicKeyBytes) {
    throw const KeyRefused(KeyRefusal.notTheAccountsKeys);
  }
  // Checked before libsodium sees them: of another length it throws a
  // RangeError, which nothing above expects.
  final aead = sodium.crypto.aeadXChaCha20Poly1305IETF;
  if (wrapped.nonce.length != aead.nonceBytes ||
      wrapped.cipherText.length !=
          sodium.crypto.box.secretKeyBytes +
              sodium.crypto.sign.secretKeyBytes +
              aead.aBytes) {
    throw const KeyRefused(KeyRefusal.malformed);
  }
  final Uint8List plainText;
  try {
    plainText = sodium.crypto.aeadXChaCha20Poly1305IETF.decrypt(
      cipherText: wrapped.cipherText,
      nonce: wrapped.nonce,
      key: wrappingKey,
      additionalData: _boundTo(encryptionPublicKey, signingPublicKey),
    );
  } on SodiumException {
    throw const KeyRefused(KeyRefusal.wrongKeyOrTampered);
  }
  final boxSecretBytes = sodium.crypto.box.secretKeyBytes;
  final signSecretBytes = sodium.crypto.sign.secretKeyBytes;
  try {
    if (plainText.length != boxSecretBytes + signSecretBytes) {
      throw const KeyRefused(KeyRefusal.notTheAccountsKeys);
    }
    final encryptionSecret = sodium.secureCopy(
      Uint8List.sublistView(plainText, 0, boxSecretBytes),
    );
    final signingSecret = sodium.secureCopy(
      Uint8List.sublistView(plainText, boxSecretBytes),
    );
    final keys = AccountKeys._(
      KeyPair(publicKey: encryptionPublicKey, secretKey: encryptionSecret),
      KeyPair(publicKey: signingPublicKey, secretKey: signingSecret),
    );
    // The authenticated data binds the public keys already; checking them
    // against the private halves as well costs nothing and catches a
    // wrapping made from mismatched keys.
    final derivedEncryption = sodium.crypto.scalarmult.base(
      n: encryptionSecret,
    );
    final derivedSigning = Uint8List.sublistView(
      plainText,
      plainText.length - sodium.crypto.sign.publicKeyBytes,
    );
    final encryptionMatches = sodium.memcmp(
      derivedEncryption,
      encryptionPublicKey,
    );
    final signingMatches = sodium.memcmp(derivedSigning, signingPublicKey);
    if (!encryptionMatches || !signingMatches) {
      keys.dispose();
      throw const KeyRefused(KeyRefusal.notTheAccountsKeys);
    }
    return keys;
  } finally {
    plainText.fillRange(0, plainText.length, 0);
  }
}

Uint8List _boundTo(Uint8List encryptionPublicKey, Uint8List signingPublicKey) =>
    Uint8List.fromList([
      ..._wrappingLabel,
      ...encryptionPublicKey,
      ...signingPublicKey,
    ]);
