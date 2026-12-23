import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/src/auth/email.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/password/key_proof.dart';
import 'package:halkyone_base_server/src/password/password_config.dart';
import 'package:halkyone_base_server/src/password/passwords.dart';
import 'package:halkyone_base_server/src/password/second_factor_waits.dart';
import 'package:halkyone_base_server/src/register/sessions_ended.dart';
import 'package:serverpod/serverpod.dart';

// Changing what keeps an account while signed in (ADR 0017), on the
// register: the password, the recovery phrase's wrapping of the keys, the
// authenticators and recovery codes (`authenticators.dart`), and deleting
// the account. Each takes the owner's proof (`OwnerProof`, the third
// reading, as Proton has it): the password's SRP proof and a code from an
// authenticator (or a recovery code). A session alone changes none of them
// and never gets a code checked, nor does a session with the authenticator
// beside it (a phone signed in): a phrase of the holder's own would set a
// new password through `resetPasswordWithPhrase`. The session's wrong
// proofs count against it where it is (`asOwnerProofTry`), never toward the
// account's waits.

/// Changes [person]'s password to [password] (the same keys, wrapped under
/// the new password's key on the device), with the owner's [proof]
/// ([proveOwner]). Every other session of the account ends, in every
/// service of the instance; [keepSession], the one asking, stays. Codes
/// waiting after wrong ones (the account's waits) are forgotten: whoever
/// guessed knew a password that is no more.
///
/// Refused ([PasswordRefusedException]) for a new password out of range
/// ([PasswordRefusal.invalidSetup]), and as [proveOwner]. Nothing changes
/// then.
Future<void> changePassword(
  Session session, {
  required UuidValue person,
  required OwnerProof proof,
  required NewPassword password,
  UuidValue? keepSession,
}) async {
  final keys = requirePasswordKeys(session.serverpod);
  if (!isNewPassword(password)) {
    throw refusedFor(PasswordRefusal.invalidSetup);
  }
  final row = await proveOwner(
    session,
    keys,
    person: person,
    proof: proof,
    purpose: PasswordProofPurpose.newPassword,
    digest: newPasswordDigest(password),
  );
  await session.db.transaction((transaction) async {
    await writeNewPassword(session, row, password, transaction: transaction);
    await endSessionsEverywhere(
      session,
      person,
      keepSession: keepSession,
      transaction: transaction,
    );
  });
  await clearRefusedCodes(session, person);
  await announceSessionsEnded(session, person);
}

/// Calls off every reset of [person]'s account waiting, with the owner's
/// [proof] (the full reading's H1): a signed-in device shows the resets
/// (`SignInWays`), and its owner, held out of signing in by codes made to
/// wait, calls them off all the same, as no wait holds a signed-in owner's
/// proof back. Refusals as [proveOwner]'s.
Future<void> callOffResets(
  Session session, {
  required UuidValue person,
  required OwnerProof proof,
}) async {
  final keys = requirePasswordKeys(session.serverpod);
  // The owner's code, accepted, calls every reset off (`ownersCode`).
  await proveOwner(
    session,
    keys,
    person: person,
    proof: proof,
    purpose: PasswordProofPurpose.callOffResets,
  );
}

/// Replaces the wrapping of [person]'s keys under their recovery phrase
/// with [recoveryKeys] (a new phrase, made on the device, which holds the
/// keys) and the phrase's proof key with [recoveryProofKey] (its public
/// half), with the owner's [proof] ([proveOwner]), as changing the password
/// takes. The old phrase opens and proves nothing any more.
///
/// Refused ([PasswordRefusedException]) for wrapped keys or a proof key out
/// of range ([PasswordRefusal.invalidSetup]), and as [proveOwner]. Nothing
/// changes then.
Future<void> setRecoveryKeys(
  Session session, {
  required UuidValue person,
  required OwnerProof proof,
  required WrappedKeys recoveryKeys,
  required ByteData recoveryProofKey,
}) async {
  final keys = requirePasswordKeys(session.serverpod);
  if (!isWrappedKeys(recoveryKeys) || !isPublicKey(recoveryProofKey)) {
    throw refusedFor(PasswordRefusal.invalidSetup);
  }
  final row = await proveOwner(
    session,
    keys,
    person: person,
    proof: proof,
    purpose: PasswordProofPurpose.newPhrase,
    digest: newPhraseDigest(recoveryKeys, recoveryProofKey),
  );
  // UPDATE "account_password" SET "recoveryKeysNonce" = $1,
  //   "recoveryKeysCipherText" = $2, "recoveryProofKey" = $3,
  //   "updatedAt" = $4 WHERE "id" = $5
  // (Those columns alone: a change of password meanwhile stays.)
  await AccountPassword.db.updateRow(
    session,
    row.copyWith(
      recoveryKeysNonce: recoveryKeys.nonce,
      recoveryKeysCipherText: recoveryKeys.cipherText,
      recoveryProofKey: recoveryProofKey,
      updatedAt: clock.now().toUtc(),
    ),
    columns: (t) => [
      t.recoveryKeysNonce,
      t.recoveryKeysCipherText,
      t.recoveryProofKey,
      t.updatedAt,
    ],
  );
}

/// Proves [person] may delete their account: one with a password only
/// with [proof] (the password's proof bound to the base URL the device
/// addressed and a code, as a change of password takes: a session alone,
/// or a phone with its authenticator, would otherwise delete the account and
/// everything encrypted under its keys); one without, by its session alone,
/// as before.
///
/// The code is a TOTP or recovery code wherever the account has a confirmed
/// authenticator and [proof] carries one (the third reading's fourth
/// finding: an authenticators' reset taken effect but not carried out still
/// has its authenticators); a code by mail to the account's address asked
/// for deleting ([EmailCodePurpose.deletion]) where no second factor works
/// ([secondFactorWorks]: a setup never finished, or the authenticators'
/// reset taken effect; the re-review's eighth finding: such accounts
/// couldn't delete themselves at all), which `SignInWays` tells the app.
///
/// Refused as [proveOwner] refuses, without [proof] where one is needed,
/// and without the code its account takes
/// ([PasswordRefusal.wrongCredentials]); a code by mail's own refusals as
/// `proveAddressCode`'s.
Future<void> requireOwnerToDelete(
  Session session,
  UuidValue person,
  DeletionProof? proof,
) async {
  // SELECT * FROM "account_password" WHERE "authUserId" = $1 LIMIT 1
  final password = await AccountPassword.db.findFirstRow(
    session,
    where: (t) => t.authUserId.equals(person),
  );
  if (password == null) {
    return;
  }
  final keys = requirePasswordKeys(session.serverpod);
  if (proof == null) {
    throw refusedFor(PasswordRefusal.wrongCredentials);
  }
  final proved = await _provePassword(
    session,
    keys,
    person: person,
    challenge: proof.challenge,
    clientValue: proof.clientValue,
    clientProof: proof.clientProof,
    instanceUrl: proof.instanceUrl,
    purpose: PasswordProofPurpose.deleteAccount,
  );
  final totp = proof.totpCode?.trim() ?? '';
  final recovery = proof.recoveryCode?.trim() ?? '';
  if (totp.isNotEmpty || recovery.isNotEmpty) {
    await ownersCode(
      session,
      keys,
      person,
      totpCode: totp,
      recoveryCode: recovery,
    );
    return;
  }
  final request = proof.request;
  final code = proof.code?.trim() ?? '';
  if (request == null ||
      code.isEmpty ||
      await secondFactorWorks(session, person)) {
    throw refusedFor(PasswordRefusal.wrongCredentials);
  }
  final proven = await proveAddressCode(
    session,
    request: request,
    code: code,
    purpose: EmailCodePurpose.deletion,
  );
  if (proven != proved.addressHash) {
    throw refusedFor(PasswordRefusal.wrongCredentials);
  }
}

/// [person]'s password row, once [proof] (`OwnerProof`) proved their
/// password alone, for a change's challenge of theirs, made for [purpose]
/// with the [digest] of what it sets, without a code: what
/// confirming an account's first authenticator takes (the fourth reading:
/// a session alone claims none; there is no confirmed authenticator yet to
/// take a code from). Refused ([PasswordRefusedException]) for a proof
/// carrying a code ([PasswordRefusal.invalidSetup]: none is checked here),
/// and as [proveOwner] for the password.
Future<AccountPassword> proveOwnersPassword(
  Session session,
  PasswordKeys keys, {
  required UuidValue person,
  required OwnerProof proof,
  required PasswordProofPurpose purpose,
  List<int> digest = const [],
}) async {
  if ((proof.totpCode?.trim() ?? '').isNotEmpty ||
      (proof.recoveryCode?.trim() ?? '').isNotEmpty) {
    throw refusedFor(PasswordRefusal.invalidSetup);
  }
  final proved = await _provePassword(
    session,
    keys,
    person: person,
    challenge: proof.challenge,
    clientValue: proof.clientValue,
    clientProof: proof.clientProof,
    instanceUrl: proof.instanceUrl,
    purpose: purpose,
    digest: digest,
  );
  return proved.password;
}

/// [person]'s password row, once they proved owning the account with
/// [proof] (`OwnerProof`): the password's proof for a change's challenge,
/// [person]'s own, made for [purpose] with the [digest] of what it sets
/// (the full reading's device medium 1: whoever stands between the device
/// and the register can neither swap in a password, a phrase or an
/// authenticator of their own, nor take a proof made for one change to
/// make another), then a code ([ownersCode], which also calls off a reset
/// waiting). Never counted toward the account's waits, nor refused while
/// they run: the signed-in session's wrong proofs count against it where
/// it is (`asOwnerProofTry`).
///
/// Refused ([PasswordRefusedException]) for a wrong password, a challenge
/// that isn't [person]'s, or a wrong, used or missing code, alike
/// ([PasswordRefusal.wrongCredentials]); a challenge unknown, used or too
/// old ([PasswordRefusal.challengeExpired]); and, once the password proved
/// right, for an account without a confirmed authenticator
/// ([PasswordRefusal.setupIncomplete]).
Future<AccountPassword> proveOwner(
  Session session,
  PasswordKeys keys, {
  required UuidValue person,
  required OwnerProof proof,
  required PasswordProofPurpose purpose,
  List<int> digest = const [],
}) async {
  final proved = await _provePassword(
    session,
    keys,
    person: person,
    challenge: proof.challenge,
    clientValue: proof.clientValue,
    clientProof: proof.clientProof,
    instanceUrl: proof.instanceUrl,
    purpose: purpose,
    digest: digest,
  );
  await ownersCode(
    session,
    keys,
    person,
    totpCode: proof.totpCode,
    recoveryCode: proof.recoveryCode,
  );
  return proved.password;
}

/// The password's proof for [challenge], [person]'s own and a change's,
/// made for [purpose] with the [digest] of what it sets; refused ([PasswordRefusal.wrongCredentials]) for a wrong password or a
/// challenge that isn't [person]'s.
Future<PasswordProved> _provePassword(
  Session session,
  PasswordKeys keys, {
  required UuidValue person,
  required UuidValue challenge,
  required ByteData clientValue,
  required ByteData clientProof,
  required String instanceUrl,
  required PasswordProofPurpose purpose,
  List<int> digest = const [],
}) async {
  final proved = await provePassword(
    session,
    keys,
    challenge: challenge,
    clientValue: clientValue,
    clientProof: clientProof,
    instanceUrl: instanceUrl,
    purpose: SignInChallengePurpose.change,
    proofPurpose: purpose,
    digest: digest,
  );
  if (proved.password.authUserId != person) {
    throw refusedFor(PasswordRefusal.wrongCredentials);
  }
  return proved;
}
