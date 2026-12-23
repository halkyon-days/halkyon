import 'dart:developer';
import 'dart:typed_data';

import 'package:halkyone_app/src/password/data/account_crypto.dart';
import 'package:halkyone_app/src/password/data/proof_digests.dart';
import 'package:halkyone_app/src/password/model/password_failed.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:halkyone_base_client/srp.dart' as srp;
import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_keys/halkyone_keys.dart';
import 'package:sodium/sodium_sumo.dart';

// The steps of [AccountCrypto] on libsodium (halkyone_keys) and SRP's
// client half, each run apart from the UI by its caller (Halkyon's ADR
// 0046, D17): on an isolate of its own on a device
// (`SodiumAccountCrypto`), in a worker of its own in the browser
// (`WorkerAccountCrypto`, `web/crypto_worker.dart`). Argon2id takes about a
// second, and SRP's 3072-bit arithmetic a moment. libsodium's guarded keys
// can't cross isolates, so each step opens what it needs from bytes and
// wipes it before it ends; and what sodium hands out (salts, public keys,
// cipher texts, signatures) are views of memory its finalizers free once the
// isolate that made them ends, so everything returned is copied first
// ([_own]): a view crossing back read freed memory, and crashed the process
// (found 2026-10-20). Nothing here imports Flutter, which a worker lacks.

/// [AccountCrypto.newAccount]'s step, where the caller runs it: an isolate on
/// a device, a worker in the browser.
Future<NewAccountMaterial> newAccountStep(String password) =>
    _guarded(() async {
      final sodium = await SodiumSumoInit.init();
      final keys = AccountKeys.generate(sodium);
      try {
        return _material(
          sodium,
          password,
          keys,
          phrase: newRecoveryPhrase(sodium),
        );
      } finally {
        keys.dispose();
      }
    });

/// [AccountCrypto.keepingKeys]'s step, where the caller runs it: an isolate on
/// a device, a worker in the browser.
Future<NewAccountMaterial> keepingKeysStep(
  String password,
  UnlockedAccountKeys keys, {
  String? phrase,
}) => _guarded(() async {
  final sodium = await SodiumSumoInit.init();
  final opened = _keysOf(sodium, keys);
  try {
    return _material(
      sodium,
      password,
      opened,
      phrase: phrase ?? newRecoveryPhrase(sodium),
    );
  } finally {
    opened.dispose();
  }
});

/// [AccountCrypto.unlock]'s step, where the caller runs it: an isolate on
/// a device, a worker in the browser.
Future<PasswordUnlock> unlockStep(
  String password, {
  required Uint8List salt,
  required protocol.PasswordCosts costs,
}) => _guarded(() async {
  final sodium = await SodiumSumoInit.init();
  final kdf = _kdfOf(costs);
  final unlocked = derivePasswordKeys(
    sodium,
    password: password,
    salt: salt,
    kdf: kdf,
  );
  try {
    return PasswordUnlock(
      salt: salt,
      costs: costs,
      srpSecret: unlocked.srpSecret.extractBytes(),
      keyEncryptionKey: unlocked.keyEncryptionKey.extractBytes(),
    );
  } finally {
    unlocked.dispose();
  }
});

/// SRP's answer as [answerStep] makes it: A and M1 for the register, and
/// the M2 it expects back ([srpAnswerOf]).
typedef SrpStep = ({
  Uint8List clientValue,
  Uint8List clientProof,
  Uint8List serverProof,
});

/// [AccountCrypto.answer]'s step, where the caller runs it: an isolate on
/// a device, a worker in the browser; of what the password unlocked, SRP's
/// x alone crosses to it.
Future<SrpStep> answerStep(
  Uint8List srpSecret,
  protocol.PasswordChallenge challenge, {
  required String instanceUrl,
  srp.PasswordProofPurpose purpose = srp.PasswordProofPurpose.signIn,
  List<int> digest = const [],
}) async {
  final group = srp.SrpGroup.rfc5054Group3072;
  final client = srp.SrpClient(group);
  final step = client.respond(
    identity: srp.passwordIdentity(
      challenge.challenge.toBytes(),
      instanceUrl,
      purpose: purpose,
      digest: digest,
    ),
    salt: Uint8List.sublistView(challenge.salt),
    privateValue: _numberOf(srpSecret),
    serverValue: _numberOf(Uint8List.sublistView(challenge.serverValue)),
  );
  return switch (step) {
    final srp.SrpClientProof proof => (
      clientValue: _bytesOf(client.publicValue, group.length),
      clientProof: _own(proof.proof),
      serverProof: proof.expectedServerProof,
    ),
    // A B no honest register sends.
    srp.SrpClientRefused() => throw const PasswordFailed(
      PasswordProblem.instanceUnproven,
    ),
  };
}

/// The [SrpAnswer] of [step], checking the register's M2 against the one
/// it expects in constant time, on whichever side of an isolate or a worker.
SrpAnswer srpAnswerOf(SrpStep step) => SrpAnswer(
  clientValue: ByteData.sublistView(step.clientValue),
  clientProof: ByteData.sublistView(step.clientProof),
  verifies: (serverProof) => srp.constantTimeEquals(
    Uint8List.sublistView(serverProof),
    step.serverProof,
  ),
);

/// [AccountCrypto.openKeys]'s step, where the caller runs it: an isolate on
/// a device, a worker in the browser; of what the password unlocked, the
/// key-encryption key alone crosses to it.
Future<UnlockedAccountKeys> openKeysStep(
  Uint8List keyEncryptionKey,
  protocol.WrappedKeys wrapped, {
  required Uint8List encryptionPublicKey,
  required Uint8List signingPublicKey,
}) => _guarded(() async {
  final sodium = await SodiumSumoInit.init();
  final key = sodium.secureCopy(keyEncryptionKey);
  try {
    return _open(
      sodium,
      wrapped,
      key,
      encryptionPublicKey: encryptionPublicKey,
      signingPublicKey: signingPublicKey,
      // The password proved right to the register, which then handed
      // keys that don't open with it: nothing it says is trusted.
      refusal: PasswordProblem.instanceUnproven,
    );
  } finally {
    key.dispose();
  }
});

/// [AccountCrypto.newPassword]'s step, where the caller runs it: an isolate on
/// a device, a worker in the browser.
Future<protocol.NewPassword> newPasswordStep(
  String password,
  UnlockedAccountKeys keys,
) => _guarded(() async {
  checkNewPassword(password);
  final sodium = await SodiumSumoInit.init();
  final opened = _keysOf(sodium, keys);
  final salt = _own(newPasswordSalt(sodium));
  final unlocked = derivePasswordKeys(
    sodium,
    password: password,
    salt: salt,
  );
  try {
    return protocol.NewPassword(
      salt: ByteData.sublistView(salt),
      costs: _costsOf(PasswordKdf.current),
      verifier: _verifierOf(unlocked),
      passwordKeys: _wrappedOf(
        wrapAccountKeys(sodium, opened, unlocked.keyEncryptionKey),
      ),
    );
  } finally {
    unlocked.dispose();
    opened.dispose();
  }
});

/// [AccountCrypto.openWithPhrase]'s step, where the caller runs it: an isolate on
/// a device, a worker in the browser.
Future<UnlockedAccountKeys> openWithPhraseStep(
  String phrase,
  protocol.WrappedKeys wrapped, {
  required Uint8List encryptionPublicKey,
  required Uint8List signingPublicKey,
}) => _guarded(() async {
  final sodium = await SodiumSumoInit.init();
  final SecureKey key;
  try {
    key = recoveryKeyOf(sodium, phrase);
  } on KeyRefused {
    throw const PasswordFailed(PasswordProblem.notAPhrase);
  }
  try {
    return _open(
      sodium,
      wrapped,
      key,
      encryptionPublicKey: encryptionPublicKey,
      signingPublicKey: signingPublicKey,
      refusal: PasswordProblem.phraseDoesNotFit,
    );
  } finally {
    key.dispose();
  }
});

/// [AccountCrypto.signKeyProof]'s step, where the caller runs it: an isolate on
/// a device, a worker in the browser.
Future<ByteData> signKeyProofStep(
  String phrase,
  protocol.KeyProofChallenge challenge, {
  required String instanceUrl,
  protocol.NewPassword? password,
}) => _guarded(() async {
  final sodium = await SodiumSumoInit.init();
  final KeyPair proof;
  try {
    proof = recoveryProofKeysOf(sodium, phrase);
  } on KeyRefused {
    throw const PasswordFailed(PasswordProblem.notAPhrase);
  }
  try {
    return ByteData.sublistView(
      _own(
        sodium.crypto.sign.detached(
          message: srp.keyProofMessage(
            challenge.challenge.toBytes(),
            Uint8List.sublistView(challenge.nonce),
            instanceUrl: instanceUrl,
            purpose: password == null
                ? srp.KeyProofPurpose.authenticatorReset
                : srp.KeyProofPurpose.passwordReset,
            digest: password == null ? const [] : newPasswordDigestOf(password),
          ),
          secretKey: proof.secretKey,
        ),
      ),
    );
  } finally {
    proof.secretKey.dispose();
  }
});

/// [AccountCrypto.newPhrase]'s step, where the caller runs it: an isolate on
/// a device, a worker in the browser.
Future<NewPhraseMaterial> newPhraseStep(UnlockedAccountKeys keys) =>
    _guarded(() async {
      final sodium = await SodiumSumoInit.init();
      final opened = _keysOf(sodium, keys);
      final phrase = newRecoveryPhrase(sodium);
      final key = recoveryKeyOf(sodium, phrase);
      try {
        return (
          phrase: phrase,
          recoveryKeys: _wrappedOf(wrapAccountKeys(sodium, opened, key)),
          recoveryProofKey: ByteData.sublistView(
            recoveryProofPublicKeyOf(sodium, phrase),
          ),
        );
      } finally {
        key.dispose();
        opened.dispose();
      }
    });

/// [AccountCrypto.wrapForPasskey]'s step, where the caller runs it: an
/// isolate on a device, a worker in the browser.
Future<protocol.WrappedKeys> wrapForPasskeyStep(
  Uint8List prf,
  Uint8List passkeyId,
  UnlockedAccountKeys keys,
) => _guarded(() async {
  final sodium = await SodiumSumoInit.init();
  final key = passkeyWrappingKey(sodium, prf, passkeyId);
  final opened = _keysOf(sodium, keys);
  try {
    return _wrappedOf(wrapAccountKeys(sodium, opened, key));
  } finally {
    key.dispose();
    opened.dispose();
  }
});

/// [AccountCrypto.openWithPasskey]'s step, where the caller runs it: an
/// isolate on a device, a worker in the browser.
Future<UnlockedAccountKeys> openWithPasskeyStep(
  Uint8List prf,
  Uint8List passkeyId,
  protocol.WrappedKeys wrapped, {
  required Uint8List encryptionPublicKey,
  required Uint8List signingPublicKey,
}) => _guarded(() async {
  final sodium = await SodiumSumoInit.init();
  final key = passkeyWrappingKey(sodium, prf, passkeyId);
  try {
    return _open(
      sodium,
      wrapped,
      key,
      encryptionPublicKey: encryptionPublicKey,
      signingPublicKey: signingPublicKey,
      refusal: PasswordProblem.instanceUnproven,
    );
  } finally {
    key.dispose();
  }
});

/// Argon2id's [costs] as an instance named them, refused
/// ([PasswordProblem.unsafeCosts]) outside the bounds every account is
/// within, before anything is derived: below them guessing the password
/// would be cheaper, above them the device would run out of memory.
PasswordKdf _kdfOf(protocol.PasswordCosts costs) {
  try {
    return PasswordKdf.fromJson(costs.toJson());
  } on KeyRefused {
    throw const PasswordFailed(PasswordProblem.unsafeCosts);
  }
}

/// What [step] gives, a password that can't be taken ([PasswordRefused])
/// refused as [PasswordProblem.passwordTooShort] or
/// [PasswordProblem.passwordUnusable] and keys that don't rebuild as
/// [PasswordProblem.keysMissing]: on the isolate, so the refusal that
/// crosses back is a `PasswordFailed`.
Future<T> _guarded<T>(Future<T> Function() step) async {
  try {
    return await step();
  } on PasswordRefused catch (refused) {
    throw PasswordFailed(switch (refused.reason) {
      PasswordRefusal.tooShort => PasswordProblem.passwordTooShort,
      PasswordRefusal.empty ||
      PasswordRefusal.controlCharacter => PasswordProblem.passwordUnusable,
    });
  } on KeyRefused catch (refused) {
    throw PasswordFailed(switch (refused.reason) {
      // What the instance sent isn't of the lengths it must have.
      KeyRefusal.malformed => PasswordProblem.failed,
      _ => PasswordProblem.keysMissing,
    });
  } on PasswordFailed {
    rethrow;
  } on Object catch (error) {
    // Anything else (libsodium's own errors, Argon2id without the memory
    // it asks for) fails the step rather than escaping it, which left the
    // sheet busy for good; logged by its type alone.
    log('The keys failed: ${error.runtimeType}', name: 'Keys');
    throw const PasswordFailed(PasswordProblem.failed);
  }
}

/// A whole setup for [password] around [keys], wrapped under the password
/// and under [phrase].
NewAccountMaterial _material(
  SodiumSumo sodium,
  String password,
  AccountKeys keys, {
  required String phrase,
}) => _wrapping(
  sodium,
  password,
  keys,
  phrase: phrase,
  (salt, unlocked, recoveryKey) => NewAccountMaterial(
    setup: protocol.PasswordSetup(
      salt: ByteData.sublistView(salt),
      costs: _costsOf(PasswordKdf.current),
      verifier: _verifierOf(unlocked),
      encryptionPublicKey: ByteData.sublistView(_own(keys.encryptionPublicKey)),
      signingPublicKey: ByteData.sublistView(_own(keys.signingPublicKey)),
      passwordKeys: _wrappedOf(
        wrapAccountKeys(sodium, keys, unlocked.keyEncryptionKey),
      ),
      recoveryKeys: _wrappedOf(wrapAccountKeys(sodium, keys, recoveryKey)),
      // Copied by recoveryProofPublicKeyOf already.
      recoveryProofKey: ByteData.sublistView(
        recoveryProofPublicKeyOf(sodium, phrase),
      ),
    ),
    phrase: phrase,
    keys: _unlockedOf(keys),
  ),
);

/// What [make] builds of a new [password] for [keys] (checked, with a new
/// salt) and of [phrase]: the salt, the password's keys and the phrase's,
/// both wiped once it returns.
T _wrapping<T>(
  SodiumSumo sodium,
  String password,
  AccountKeys keys,
  T Function(Uint8List salt, PasswordKeys unlocked, SecureKey recoveryKey)
  make, {
  required String phrase,
}) {
  checkNewPassword(password);
  final salt = _own(newPasswordSalt(sodium));
  final unlocked = derivePasswordKeys(sodium, password: password, salt: salt);
  final SecureKey recoveryKey;
  try {
    recoveryKey = recoveryKeyOf(sodium, phrase);
  } on KeyRefused {
    unlocked.dispose();
    throw const PasswordFailed(PasswordProblem.notAPhrase);
  }
  try {
    return make(salt, unlocked, recoveryKey);
  } finally {
    unlocked.dispose();
    recoveryKey.dispose();
  }
}

/// [wrapped] opened with [key]; refused as [refusal] where it doesn't open
/// or isn't the account's.
UnlockedAccountKeys _open(
  SodiumSumo sodium,
  protocol.WrappedKeys wrapped,
  SecureKey key, {
  required Uint8List encryptionPublicKey,
  required Uint8List signingPublicKey,
  required PasswordProblem refusal,
}) {
  final AccountKeys keys;
  try {
    keys = unwrapAccountKeys(
      sodium,
      WrappedAccountKeys(
        nonce: Uint8List.sublistView(wrapped.nonce),
        cipherText: Uint8List.sublistView(wrapped.cipherText),
      ),
      key,
      encryptionPublicKey: encryptionPublicKey,
      signingPublicKey: signingPublicKey,
    );
  } on KeyRefused {
    throw PasswordFailed(refusal);
  }
  try {
    return _unlockedOf(keys);
  } finally {
    keys.dispose();
  }
}

AccountKeys _keysOf(SodiumSumo sodium, UnlockedAccountKeys keys) =>
    AccountKeys.fromSecretKeys(
      sodium,
      encryptionSecretKey: keys.encryptionSecretKey,
      signingSecretKey: keys.signingSecretKey,
    );

UnlockedAccountKeys _unlockedOf(AccountKeys keys) => UnlockedAccountKeys(
  encryptionPublicKey: _own(keys.encryptionPublicKey),
  // extractBytes copies already.
  encryptionSecretKey: keys.encryption.secretKey.extractBytes(),
  signingPublicKey: _own(keys.signingPublicKey),
  signingSecretKey: keys.signing.secretKey.extractBytes(),
);

protocol.WrappedKeys _wrappedOf(WrappedAccountKeys wrapped) =>
    protocol.WrappedKeys(
      nonce: ByteData.sublistView(_own(wrapped.nonce)),
      cipherText: ByteData.sublistView(_own(wrapped.cipherText)),
    );

/// [bytes] copied into memory of Dart's own, which may cross isolates.
Uint8List _own(List<int> bytes) => Uint8List.fromList(bytes);

protocol.PasswordCosts _costsOf(PasswordKdf kdf) => protocol.PasswordCosts(
  algorithm: 'argon2id13',
  opsLimit: kdf.opsLimit,
  memLimit: kdf.memLimit,
);

/// SRP's v = g^x for what [unlocked] holds, as long as N.
ByteData _verifierOf(PasswordKeys unlocked) {
  final group = srp.SrpGroup.rfc5054Group3072;
  return ByteData.sublistView(
    _bytesOf(srp.srpVerifier(group, unlocked.srpPrivateValue), group.length),
  );
}

BigInt _numberOf(List<int> bytes) {
  var value = BigInt.zero;
  for (final byte in bytes) {
    value = (value << 8) | BigInt.from(byte);
  }
  return value;
}

/// [value] big-endian in [length] bytes, as SRP pads its numbers.
Uint8List _bytesOf(BigInt value, int length) {
  final bytes = Uint8List(length);
  var rest = value;
  for (var i = length - 1; i >= 0 && rest > BigInt.zero; i--) {
    bytes[i] = (rest & BigInt.from(0xff)).toInt();
    rest = rest >> 8;
  }
  return bytes;
}
