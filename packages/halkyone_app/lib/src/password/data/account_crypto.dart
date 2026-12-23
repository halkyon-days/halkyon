import 'dart:typed_data';

import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:halkyone_base_client/srp.dart' as srp;
import 'package:halkyone_content/halkyone_content.dart';

/// What a password unlocks on the device (ADR 0017), for one account's salt
/// and costs: SRP's private value and the key that wraps the account's
/// private keys, kept only while a sign-in, reset or change needs them.
final class PasswordUnlock({
  /// The salt and costs they were derived with.
  required final Uint8List salt,
  required final protocol.PasswordCosts costs,

  /// SRP's x, 32 bytes, big-endian ([srpSecret]).
  required final Uint8List _srpSecret,

  /// The key-encryption key, 32 bytes ([keyEncryptionKey]).
  required final Uint8List _keyEncryptionKey,
}) {
  var _forgotten = false;

  /// SRP's x, 32 bytes, big-endian; a [StateError] once [forget] wiped it.
  Uint8List get srpSecret => _unlessForgotten(_srpSecret);

  /// The key-encryption key, 32 bytes; a [StateError] once [forget] wiped
  /// it.
  Uint8List get keyEncryptionKey => _unlessForgotten(_keyEncryptionKey);

  /// Whether [forget] wiped them.
  bool get isForgotten => _forgotten;

  /// Zeroes [srpSecret] and [keyEncryptionKey] once nothing needs them (the
  /// reading of the fixes): Dart's own bytes, which no collector wipes. The
  /// unlock is spent then (the short reading): read again, they fail
  /// rather than make a proof or a wrapping of zeros.
  void forget() {
    _srpSecret.fillRange(0, _srpSecret.length, 0);
    _keyEncryptionKey.fillRange(0, _keyEncryptionKey.length, 0);
    _forgotten = true;
  }

  Uint8List _unlessForgotten(Uint8List secret) => _forgotten
      ? throw StateError('What the password unlocked was forgotten')
      : secret;

  /// Whether these were derived for [salt] and [costs].
  bool fits(Uint8List salt, protocol.PasswordCosts costs) =>
      _same(this.salt, salt) &&
      this.costs.algorithm == costs.algorithm &&
      this.costs.opsLimit == costs.opsLimit &&
      this.costs.memLimit == costs.memLimit;

  static bool _same(Uint8List a, Uint8List b) {
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }
}

/// A new account's password as the device made it: the setup it sends, the
/// recovery phrase it shows once, the keys it keeps unlocked, and what the
/// password unlocks.
final class const NewAccountMaterial({
  required final protocol.PasswordSetup setup,
  required final String phrase,
  required final UnlockedAccountKeys keys,
}) {
  /// Never the phrase or the keys.
  @override
  String toString() => 'NewAccountMaterial(…)';
}

/// A new recovery phrase made on the device ([AccountCrypto.newPhrase]): the
/// phrase to show, the account's keys wrapped under it, and the public half
/// of its proof key, which the register keeps.
typedef NewPhraseMaterial = ({
  String phrase,
  protocol.WrappedKeys recoveryKeys,
  ByteData recoveryProofKey,
});

/// The device's answer to SRP's first step: A and M1 for the register, and
/// whether the register's M2 is the one that proves it holds the verifier.
final class const SrpAnswer({
  required final ByteData clientValue,
  required final ByteData clientProof,
  required final bool Function(ByteData serverProof) _verifies,
}) {
  /// Whether [serverProof] is the M2 this answer expects (in constant time).
  bool verifiesServer(ByteData serverProof) => _verifies(serverProof);
}

/// The account's cryptography on the device (ADR 0017), behind an
/// interface: libsodium (halkyone_keys) and SRP's client half
/// (halkyone_base_client) in the app, each heavy step off the UI's isolate;
/// a fake in tests. Every refusal is a `PasswordFailed`.
abstract interface class AccountCrypto() {
  /// A new account's password: new key pairs, a new recovery phrase, and
  /// the setup that wraps the keys under both.
  Future<NewAccountMaterial> newAccount(String password);

  /// A new password for [keys] (and the recovery phrase [phrase], which
  /// stays; a new one without), as a whole setup: an account reset that
  /// keeps the keys.
  Future<NewAccountMaterial> keepingKeys(
    String password,
    UnlockedAccountKeys keys, {
    String? phrase,
  });

  /// What [password] unlocks for an account with [salt] and [costs]:
  /// Argon2id, about a second on a phone.
  Future<PasswordUnlock> unlock(
    String password, {
    required Uint8List salt,
    required protocol.PasswordCosts costs,
  });

  /// The answer to [challenge] (SRP's B and the account's salt) with what
  /// [unlock] holds, its identity bound to [instanceUrl], the instance's
  /// base URL as the device addresses it, and to what it is made for
  /// ([purpose]) with the [digest] of what it sets
  /// (`proof_digests.dart`), so nobody between the device and the register
  /// can take it for another change.
  Future<SrpAnswer> answer(
    PasswordUnlock unlock,
    protocol.PasswordChallenge challenge, {
    required String instanceUrl,
    srp.PasswordProofPurpose purpose = srp.PasswordProofPurpose.signIn,
    List<int> digest = const [],
  });

  /// The account's keys [wrapped] under the password, opened with
  /// [unlock]'s key and checked against its public keys.
  Future<UnlockedAccountKeys> openKeys(
    PasswordUnlock unlock,
    protocol.WrappedKeys wrapped, {
    required Uint8List encryptionPublicKey,
    required Uint8List signingPublicKey,
  });

  /// A new password for [keys], which stay: the salt, costs, verifier and
  /// the keys wrapped under its key.
  Future<protocol.NewPassword> newPassword(
    String password,
    UnlockedAccountKeys keys,
  );

  /// The account's keys [wrapped] under the recovery phrase [phrase],
  /// opened and checked against its public keys.
  Future<UnlockedAccountKeys> openWithPhrase(
    String phrase,
    protocol.WrappedKeys wrapped, {
    required Uint8List encryptionPublicKey,
    required Uint8List signingPublicKey,
  });

  /// The signature proving the recovery [phrase] for [challenge] on
  /// [instanceUrl], for the new [password] it sets (or, without one, for an
  /// authenticator's reset): by the phrase's own proof key, derived from it
  /// alone while it is typed and kept nowhere, never the account's signing
  /// key, which every signed-in device keeps. Refused
  /// (`PasswordProblem.notAPhrase`) for what is no recovery phrase.
  Future<ByteData> signKeyProof(
    String phrase,
    protocol.KeyProofChallenge challenge, {
    required String instanceUrl,
    protocol.NewPassword? password,
  });

  /// A new recovery phrase for [keys]: the keys wrapped under it, and the
  /// public half of its proof key.
  Future<NewPhraseMaterial> newPhrase(UnlockedAccountKeys keys);

  /// [keys] wrapped for the passkey [passkeyId], under the key its PRF output
  /// [prf] gives (ADR 0084, D15).
  Future<protocol.WrappedKeys> wrapForPasskey(
    Uint8List prf,
    Uint8List passkeyId,
    UnlockedAccountKeys keys,
  );

  /// The account's keys [wrapped] for the passkey [passkeyId], opened with
  /// its PRF output [prf] and checked against its public keys. Refused
  /// (`PasswordProblem.instanceUnproven`) where they don't open: the passkey
  /// answered, so the instance handed others.
  Future<UnlockedAccountKeys> openWithPasskey(
    Uint8List prf,
    Uint8List passkeyId,
    protocol.WrappedKeys wrapped, {
    required Uint8List encryptionPublicKey,
    required Uint8List signingPublicKey,
  });
}
