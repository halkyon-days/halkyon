import 'dart:typed_data';

import 'package:halkyone_app/src/password/data/account_crypto.dart';
import 'package:halkyone_app/src/password/data/account_steps.dart';
import 'package:halkyone_app/src/password/data/account_tasks.dart';
import 'package:halkyone_app/src/password/model/password_failed.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:halkyone_base_client/srp.dart' as srp;
import 'package:halkyone_browser/worker_task.dart';
import 'package:halkyone_content/halkyone_content.dart';

/// [AccountCrypto] with each step run by a [TaskRunner] (Halkyon's ADR
/// 0046, D17): in a browser, a fresh crypto worker each
/// (`web/crypto_worker.dart` with sodium.js, `cryptoWorker` in
/// `browser.dart`), as an isolate runs it on a device; in tests, here
/// through the same codecs (`TasksHere` with `accountHandlers`). A worker
/// that fails otherwise than a step refuses fails the step as
/// [PasswordProblem.failed], so that every refusal stays a
/// `PasswordFailed`.
class TaskAccountCrypto(final TaskRunner _runner) implements AccountCrypto {
  Future<R> _run<A, R>(WorkerTask<A, R> task, A argument) async {
    try {
      return await _runner.run(task, argument);
    } on WorkerFailed {
      throw const PasswordFailed(PasswordProblem.failed);
    }
  }

  @override
  Future<NewAccountMaterial> newAccount(String password) =>
      _run(newAccountTask, password);

  @override
  Future<NewAccountMaterial> keepingKeys(
    String password,
    UnlockedAccountKeys keys, {
    String? phrase,
  }) => _run(keepingKeysTask, (
    password: password,
    keys: keys,
    phrase: phrase,
  ));

  @override
  Future<PasswordUnlock> unlock(
    String password, {
    required Uint8List salt,
    required protocol.PasswordCosts costs,
  }) => _run(unlockTask, (password: password, salt: salt, costs: costs));

  @override
  Future<SrpAnswer> answer(
    PasswordUnlock unlock,
    protocol.PasswordChallenge challenge, {
    required String instanceUrl,
    srp.PasswordProofPurpose purpose = srp.PasswordProofPurpose.signIn,
    List<int> digest = const [],
  }) async => srpAnswerOf(
    await _run(answerTask, (
      srpSecret: unlock.srpSecret,
      challenge: challenge,
      instanceUrl: instanceUrl,
      purpose: purpose,
      digest: digest,
    )),
  );

  @override
  Future<UnlockedAccountKeys> openKeys(
    PasswordUnlock unlock,
    protocol.WrappedKeys wrapped, {
    required Uint8List encryptionPublicKey,
    required Uint8List signingPublicKey,
  }) async => await _run(openKeysTask, (
    keyEncryptionKey: unlock.keyEncryptionKey,
    wrapped: wrapped,
    encryptionPublicKey: encryptionPublicKey,
    signingPublicKey: signingPublicKey,
  ));

  @override
  Future<protocol.NewPassword> newPassword(
    String password,
    UnlockedAccountKeys keys,
  ) => _run(newPasswordTask, (password: password, keys: keys));

  @override
  Future<UnlockedAccountKeys> openWithPhrase(
    String phrase,
    protocol.WrappedKeys wrapped, {
    required Uint8List encryptionPublicKey,
    required Uint8List signingPublicKey,
  }) => _run(openWithPhraseTask, (
    phrase: phrase,
    wrapped: wrapped,
    encryptionPublicKey: encryptionPublicKey,
    signingPublicKey: signingPublicKey,
  ));

  @override
  Future<ByteData> signKeyProof(
    String phrase,
    protocol.KeyProofChallenge challenge, {
    required String instanceUrl,
    protocol.NewPassword? password,
  }) => _run(signKeyProofTask, (
    phrase: phrase,
    challenge: challenge,
    instanceUrl: instanceUrl,
    password: password,
  ));

  @override
  Future<NewPhraseMaterial> newPhrase(UnlockedAccountKeys keys) =>
      _run(newPhraseTask, keys);

  @override
  Future<protocol.WrappedKeys> wrapForPasskey(
    Uint8List prf,
    Uint8List passkeyId,
    UnlockedAccountKeys keys,
  ) => _run(wrapForPasskeyTask, (prf: prf, passkeyId: passkeyId, keys: keys));

  @override
  Future<UnlockedAccountKeys> openWithPasskey(
    Uint8List prf,
    Uint8List passkeyId,
    protocol.WrappedKeys wrapped, {
    required Uint8List encryptionPublicKey,
    required Uint8List signingPublicKey,
  }) => _run(openWithPasskeyTask, (
    prf: prf,
    passkeyId: passkeyId,
    wrapped: wrapped,
    encryptionPublicKey: encryptionPublicKey,
    signingPublicKey: signingPublicKey,
  ));
}
