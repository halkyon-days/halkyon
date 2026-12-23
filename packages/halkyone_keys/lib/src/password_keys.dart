import 'dart:typed_data';

import 'package:halkyone_keys/src/key_refused.dart';
import 'package:halkyone_keys/src/password_text.dart';
import 'package:sodium/sodium_sumo.dart';

/// The password's keys (ADR 0017): Argon2id over the password and the
/// account's salt makes one master key, which libsodium's KDF splits into
/// SRP's secret (from which x is made, the one value SRP takes in place of
/// the password), and the key-encryption key that wraps the account's
/// private keys. The password, the master key and both subkeys never leave
/// the device. Subkey 3 seeded the password's proof key of SimpleLogin's
/// accounts, which kept no SRP verifier (Halkyon's ADR 0020, D19); it went
/// with them (Halkyon's ADR 0055, D7), and its number is never taken again.

/// libsodium's KDF context for the password's subkeys (exactly 8 bytes).
const _passwordContext = 'hlkpass1';

/// The subkey that becomes SRP's x.
final _srpSubkey = BigInt.one;

/// The subkey that wraps the account's private keys.
final _keyEncryptionSubkey = BigInt.two;

/// How long each derived key is.
const _keyBytes = 32;

/// How costly Argon2id is for an account: kept with the account (beside its
/// salt), so the costs can be raised for new passwords without locking
/// anyone out.
final class const PasswordKdf({
  /// Argon2id's passes.
  required final int opsLimit,

  /// Argon2id's memory, in bytes.
  required final int memLimit,
}) {
  /// The costs [json] names; refused ([KeyRefused]) for another algorithm or
  /// costs below [minimum] ([KeyRefusal.weakPasswordKdf]), and for costs
  /// above [maximum] ([KeyRefusal.excessivePasswordKdf]).
  factory fromJson(Map<String, Object?> json) => switch (json) {
    {
      'algorithm': 'argon2id13',
      'opsLimit': final int opsLimit,
      'memLimit': final int memLimit,
    }
        when opsLimit < minimum.opsLimit || memLimit < minimum.memLimit =>
      throw const KeyRefused(KeyRefusal.weakPasswordKdf),
    {
      'algorithm': 'argon2id13',
      'opsLimit': final int opsLimit,
      'memLimit': final int memLimit,
    }
        when opsLimit > maximum.opsLimit || memLimit > maximum.memLimit =>
      throw const KeyRefused(KeyRefusal.excessivePasswordKdf),
    {
      'algorithm': 'argon2id13',
      'opsLimit': final int opsLimit,
      'memLimit': final int memLimit,
    } =>
      PasswordKdf(opsLimit: opsLimit, memLimit: memLimit),
    _ => throw const KeyRefused(KeyRefusal.weakPasswordKdf),
  };

  /// The floor no account's costs may go below: a register sending lower
  /// costs would make every guess cheaper. Raised only once no account is
  /// below it any more, or those accounts no longer open.
  static const minimum = PasswordKdf(opsLimit: 3, memLimit: 64 * 1024 * 1024);

  /// The ceiling no account's costs may go above, as the Serverpod register
  /// held it (gone with ADR 0080): a register asking for more would have the
  /// device run out of memory, or work for minutes, at every sign-in.
  static const maximum = PasswordKdf(
    opsLimit: 16,
    memLimit: 1024 * 1024 * 1024,
  );

  /// What new passwords take: 64 MiB and 3 passes, a second or so on a
  /// phone. Raising it leaves accounts made before at their own costs, at
  /// or above [minimum].
  static const current = minimum;

  /// The costs as kept with the account.
  Map<String, Object> toJson() => {
    'algorithm': 'argon2id13',
    'opsLimit': opsLimit,
    'memLimit': memLimit,
  };
}

/// A new salt for an account's password: libsodium's 16 random bytes.
Uint8List newPasswordSalt(SodiumSumo sodium) =>
    sodium.randombytes.buf(sodium.crypto.pwhash.saltBytes);

/// What the password unlocks, held in libsodium's guarded memory until
/// [dispose].
final class PasswordKeys._(
  /// The subkey SRP's x is made of ([srpPrivateValue]).
  final SecureKey srpSecret,

  /// The key that wraps the account's private keys.
  final SecureKey keyEncryptionKey,
) {
  /// The number x SRP takes in place of the password: the SRP subkey's 256
  /// bits, big-endian. It is the password's Argon2id in all but name, so a
  /// verifier made from it costs an Argon2id per guess.
  BigInt get srpPrivateValue => srpSecret.runUnlockedSync((bytes) {
    var value = BigInt.zero;
    for (final byte in bytes) {
      value = (value << 8) | BigInt.from(byte);
    }
    return value;
  });

  /// Wipes and frees both keys; neither may be read afterwards (libsodium
  /// has freed their memory).
  void dispose() {
    srpSecret.dispose();
    keyEncryptionKey.dispose();
  }
}

/// The keys [password] (normalised, [normalizePassword]) unlocks for the
/// account with [salt], at the costs
/// [kdf] names (the account's own; [PasswordKdf.current] for a new one).
PasswordKeys derivePasswordKeys(
  SodiumSumo sodium, {
  required String password,
  required Uint8List salt,
  PasswordKdf kdf = PasswordKdf.current,
}) {
  if (salt.length != sodium.crypto.pwhash.saltBytes) {
    throw const KeyRefused(KeyRefusal.malformed);
  }
  final masterKey = sodium.crypto.pwhash.callStr(
    outLen: _keyBytes,
    // As RFC 8265's OpaqueString takes it, so it unlocks alike everywhere.
    password: normalizePassword(password),
    salt: salt,
    opsLimit: kdf.opsLimit,
    memLimit: kdf.memLimit,
    alg: CryptoPwhashAlgorithm.argon2id13,
  );
  try {
    return PasswordKeys._(
      sodium.crypto.kdf.deriveFromKey(
        masterKey: masterKey,
        context: _passwordContext,
        subkeyId: _srpSubkey,
        subkeyLen: _keyBytes,
      ),
      sodium.crypto.kdf.deriveFromKey(
        masterKey: masterKey,
        context: _passwordContext,
        subkeyId: _keyEncryptionSubkey,
        subkeyLen: _keyBytes,
      ),
    );
  } finally {
    masterKey.dispose();
  }
}
