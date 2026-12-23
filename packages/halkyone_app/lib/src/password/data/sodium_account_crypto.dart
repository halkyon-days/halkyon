import 'dart:isolate';
import 'dart:typed_data';

import 'package:halkyone_app/src/password/data/account_crypto.dart';
import 'package:halkyone_app/src/password/data/account_steps.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:halkyone_base_client/srp.dart' as srp;
import 'package:halkyone_content/halkyone_content.dart';

/// [AccountCrypto] on a device: each step (`account_steps.dart`) on an
/// isolate of its own, which the UI's isolate never waits on.
class SodiumAccountCrypto() implements AccountCrypto {
  @override
  Future<NewAccountMaterial> newAccount(String password) =>
      Isolate.run(() => newAccountStep(password));

  @override
  Future<NewAccountMaterial> keepingKeys(
    String password,
    UnlockedAccountKeys keys, {
    String? phrase,
  }) => Isolate.run(() => keepingKeysStep(password, keys, phrase: phrase));

  @override
  Future<PasswordUnlock> unlock(
    String password, {
    required Uint8List salt,
    required protocol.PasswordCosts costs,
  }) => Isolate.run(() => unlockStep(password, salt: salt, costs: costs));

  @override
  Future<SrpAnswer> answer(
    PasswordUnlock unlock,
    protocol.PasswordChallenge challenge, {
    required String instanceUrl,
    srp.PasswordProofPurpose purpose = srp.PasswordProofPurpose.signIn,
    List<int> digest = const [],
  }) async {
    final srpSecret = unlock.srpSecret;
    return srpAnswerOf(
      await Isolate.run(
        () => answerStep(
          srpSecret,
          challenge,
          instanceUrl: instanceUrl,
          purpose: purpose,
          digest: digest,
        ),
      ),
    );
  }

  @override
  Future<UnlockedAccountKeys> openKeys(
    PasswordUnlock unlock,
    protocol.WrappedKeys wrapped, {
    required Uint8List encryptionPublicKey,
    required Uint8List signingPublicKey,
  }) async {
    final keyEncryptionKey = unlock.keyEncryptionKey;
    return await Isolate.run(
      () => openKeysStep(
        keyEncryptionKey,
        wrapped,
        encryptionPublicKey: encryptionPublicKey,
        signingPublicKey: signingPublicKey,
      ),
    );
  }

  @override
  Future<protocol.NewPassword> newPassword(
    String password,
    UnlockedAccountKeys keys,
  ) => Isolate.run(() => newPasswordStep(password, keys));

  @override
  Future<UnlockedAccountKeys> openWithPhrase(
    String phrase,
    protocol.WrappedKeys wrapped, {
    required Uint8List encryptionPublicKey,
    required Uint8List signingPublicKey,
  }) => Isolate.run(
    () => openWithPhraseStep(
      phrase,
      wrapped,
      encryptionPublicKey: encryptionPublicKey,
      signingPublicKey: signingPublicKey,
    ),
  );

  @override
  Future<ByteData> signKeyProof(
    String phrase,
    protocol.KeyProofChallenge challenge, {
    required String instanceUrl,
    protocol.NewPassword? password,
  }) => Isolate.run(
    () => signKeyProofStep(
      phrase,
      challenge,
      instanceUrl: instanceUrl,
      password: password,
    ),
  );

  @override
  Future<NewPhraseMaterial> newPhrase(UnlockedAccountKeys keys) =>
      Isolate.run(() => newPhraseStep(keys));

  @override
  Future<protocol.WrappedKeys> wrapForPasskey(
    Uint8List prf,
    Uint8List passkeyId,
    UnlockedAccountKeys keys,
  ) => Isolate.run(() => wrapForPasskeyStep(prf, passkeyId, keys));

  @override
  Future<UnlockedAccountKeys> openWithPasskey(
    Uint8List prf,
    Uint8List passkeyId,
    protocol.WrappedKeys wrapped, {
    required Uint8List encryptionPublicKey,
    required Uint8List signingPublicKey,
  }) => Isolate.run(
    () => openWithPasskeyStep(
      prf,
      passkeyId,
      wrapped,
      encryptionPublicKey: encryptionPublicKey,
      signingPublicKey: signingPublicKey,
    ),
  );
}
