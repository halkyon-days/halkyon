import 'package:halkyone_app/src/password/data/account_steps.dart';
import 'package:halkyone_app/src/password/data/account_tasks.dart';
import 'package:halkyone_browser/worker_task.dart';

/// What the crypto worker does (Halkyon's ADR 0046, D17): each task of
/// `account_tasks.dart` with its step of `account_steps.dart`.
/// `web/crypto_worker.dart` serves them in a browser; `TasksHere` runs them
/// on the VM for tests.
final accountHandlers = <WorkerHandler>[
  handle(newAccountTask, newAccountStep),
  handle(
    keepingKeysTask,
    (a) => keepingKeysStep(a.password, a.keys, phrase: a.phrase),
  ),
  handle(
    unlockTask,
    (a) => unlockStep(a.password, salt: a.salt, costs: a.costs),
  ),
  handle(
    answerTask,
    (a) => answerStep(
      a.srpSecret,
      a.challenge,
      instanceUrl: a.instanceUrl,
      purpose: a.purpose,
      digest: a.digest,
    ),
  ),
  handle(
    openKeysTask,
    (a) => openKeysStep(
      a.keyEncryptionKey,
      a.wrapped,
      encryptionPublicKey: a.encryptionPublicKey,
      signingPublicKey: a.signingPublicKey,
    ),
  ),
  handle(newPasswordTask, (a) => newPasswordStep(a.password, a.keys)),
  handle(
    openWithPhraseTask,
    (a) => openWithPhraseStep(
      a.phrase,
      a.wrapped,
      encryptionPublicKey: a.encryptionPublicKey,
      signingPublicKey: a.signingPublicKey,
    ),
  ),
  handle(
    signKeyProofTask,
    (a) => signKeyProofStep(
      a.phrase,
      a.challenge,
      instanceUrl: a.instanceUrl,
      password: a.password,
    ),
  ),
  handle(newPhraseTask, newPhraseStep),
  handle(
    wrapForPasskeyTask,
    (a) => wrapForPasskeyStep(a.prf, a.passkeyId, a.keys),
  ),
  handle(
    openWithPasskeyTask,
    (a) => openWithPasskeyStep(
      a.prf,
      a.passkeyId,
      a.wrapped,
      encryptionPublicKey: a.encryptionPublicKey,
      signingPublicKey: a.signingPublicKey,
    ),
  ),
];
