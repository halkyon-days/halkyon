import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/src/auth/email.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/passkey/passkeys.dart';
import 'package:halkyone_base_server/src/password/account_resets.dart';
import 'package:halkyone_base_server/src/password/key_proof.dart';
import 'package:halkyone_base_server/src/password/passwords.dart';
import 'package:halkyone_base_server/src/register/sessions_ended.dart';
import 'package:serverpod/serverpod.dart';

// Getting back into an account (ADR 0017), on the register:
//
// - A lost authenticator: the password and a code by mail (or the recovery
//   phrase) ask for its reset, which takes effect [resetDelay] later, with a
//   mail to the address at the start; signing in with a code from an
//   authenticator calls it off (D3).
// - A lost password, with the recovery phrase: the phrase's proof (the
//   account's own signature) and a code from an authenticator (or a
//   recovery code) set a new password; the keys stay.
// - A lost password without the phrase: a code by mail asks for the
//   account's reset, which takes effect [resetDelay] later, with a mail at
//   the start; signing in with the password calls it off. Carried out, the
//   account gets a new password and new keys (what was encrypted with the
//   old ones is lost) and must set up an authenticator again.

/// Asks for the reset of the authenticators of the account whose password
/// the device proved for [challenge] ([provePassword]; the sign-in's first
/// step), with a second proof: a [code] mailed to [address] for [request]
/// (`sendSignInCode`), or the recovery phrase's (a [signature] for
/// [keyChallenge], [beginKeyProof]). It takes effect [resetDelay] later
/// unless a sign-in with a code calls it off; a reset asked for before keeps
/// its time. A mail in [language] tells [address] at the start.
///
/// Refused ([PasswordRefusedException]): for a challenge expired as
/// signing in refuses it; for a wrong password, an address other than the
/// sign-in's, an address nobody has, or a second proof that isn't the
/// account's, all alike ([PasswordRefusal.wrongCredentials]); after the
/// proofs, for an account whose authenticator was never confirmed
/// ([PasswordRefusal.setupIncomplete]). A code's refusals as
/// `proveAddressCode`'s, and a mail that couldn't be sent as
/// [EmailSignInRefusal.mailFailed] ([EmailSignInRefusedException]); nothing
/// is kept then.
Future<ResetPending> resetAuthenticator(
  Session session, {
  required UuidValue challenge,
  required ByteData clientValue,
  required ByteData clientProof,
  required String address,
  required String language,
  UuidValue? request,
  String? code,
  UuidValue? keyChallenge,
  ByteData? signature,
  required String instanceUrl,
}) async {
  final pod = session.serverpod;
  final keys = requirePasswordKeys(pod);
  final proved = await provePassword(
    session,
    keys,
    challenge: challenge,
    clientValue: clientValue,
    clientProof: clientProof,
    instanceUrl: instanceUrl,
    proofPurpose: PasswordProofPurpose.authenticatorReset,
  );
  final to = normalizedAddress(address);
  if (to == null || addressHash(pod, to) != proved.addressHash) {
    throw refusedFor(PasswordRefusal.wrongCredentials);
  }
  final account = proved.password.authUserId;
  if (request != null && code != null) {
    final proven = await proveAddressCode(
      session,
      request: request,
      code: code,
      purpose: EmailCodePurpose.authenticatorReset,
    );
    if (proven != proved.addressHash) {
      throw refusedFor(PasswordRefusal.wrongCredentials);
    }
  } else if (keyChallenge != null && signature != null) {
    final owner = await proveRecoveryPhrase(
      session,
      keys,
      challenge: keyChallenge,
      signature: signature,
      instanceUrl: instanceUrl,
      purpose: KeyProofPurpose.authenticatorReset,
    );
    if (owner.authUserId != account) {
      throw refusedFor(PasswordRefusal.wrongCredentials);
    }
  } else {
    throw refusedFor(PasswordRefusal.wrongCredentials);
  }
  if (!await hasConfirmedAuthenticator(session, account)) {
    throw refusedFor(PasswordRefusal.setupIncomplete);
  }
  return await _askForReset(
    session,
    account,
    AccountResetKind.authenticator,
    to: to,
    language: language,
  );
}

/// Sets a new [password] for the account whose recovery phrase the device
/// proved ([signature] for [challenge], [beginKeyProof]), with a [totpCode]
/// from one of its authenticators or a [recoveryCode] (as signing in takes
/// them, [secondFactor], which calls off every reset waiting): the account's
/// keys stay, wrapped under the new password's key by the device. Every
/// session of the account here ends. Returns the account, for the caller's
/// session. [address] and [language]: the account's address, as the device
/// typed it, checked before the code (the owner is mailed should codes come
/// to wait).
///
/// Refused ([PasswordRefusedException]) for a new password out of range
/// ([PasswordRefusal.invalidSetup]), for [address] not the account's
/// ([PasswordRefusal.wrongCredentials]), and as [proveRecoveryPhrase] and
/// [secondFactor] refuse.
Future<AccountSessionsEnded> resetPasswordWithPhrase(
  Session session, {
  required UuidValue challenge,
  required ByteData signature,
  required NewPassword password,
  String? totpCode,
  String? recoveryCode,
  required String instanceUrl,
  required String address,
  required String language,
}) async {
  final keys = requirePasswordKeys(session.serverpod);
  if (!isNewPassword(password)) {
    throw refusedFor(PasswordRefusal.invalidSetup);
  }
  final row = await proveRecoveryPhrase(
    session,
    keys,
    challenge: challenge,
    signature: signature,
    instanceUrl: instanceUrl,
    purpose: KeyProofPurpose.passwordReset,
    digest: newPasswordDigest(password),
  );
  final account = row.authUserId;
  // Before any code is checked.
  final notice = await _requireNoticeOf(session, account, address, language);
  // A reset of the authenticators it carries out ends the sessions too;
  // those made since go with the new password below.
  await secondFactor(
    session,
    keys,
    account,
    totpCode: totpCode,
    recoveryCode: recoveryCode,
    notice: notice,
    // Its own count (the full reading's M3): whoever knows the password
    // and makes its codes wait never holds the phrase's owner back.
    path: SecondFactorPath.phrase,
  );
  final endedBefore = await session.db.transaction((transaction) async {
    await writeNewPassword(session, row, password, transaction: transaction);
    return await endSessionsEverywhere(
      session,
      account,
      transaction: transaction,
    );
  });
  // Their devices learn at once that their sessions ended, everywhere.
  await announceSessionsEnded(session, account);
  return (account: account, endedBefore: endedBefore);
}

/// Asks for the reset of the whole account whose address is [address], as
/// a [code] mailed to it for [request] proves: a new password and new keys,
/// [resetDelay] later unless a sign-in with the password calls it off; a
/// reset asked for before keeps its time. A mail in [language] tells the
/// address at the start.
///
/// Refused ([PasswordRefusedException]) for an address the code didn't
/// prove ([PasswordRefusal.noReset]), and for an address without a
/// password, which signs in with a code anyway ([PasswordRefusal.noPassword];
/// the code proved the person owns it, so saying so tells nobody else
/// anything). A code's and a mail's refusals as [resetAuthenticator]'s.
Future<ResetPending> startAccountReset(
  Session session, {
  required String address,
  required String language,
  required UuidValue request,
  required String code,
}) async {
  final pod = session.serverpod;
  requirePasswordKeys(pod);
  final proven = await proveAddressCode(
    session,
    request: request,
    code: code,
    purpose: EmailCodePurpose.accountReset,
  );
  final to = normalizedAddress(address);
  if (to == null || addressHash(pod, to) != proven) {
    throw refusedFor(PasswordRefusal.noReset);
  }
  final account = await _accountWithPassword(session, proven);
  return await _askForReset(
    session,
    account,
    AccountResetKind.account,
    to: to,
    language: language,
  );
}

/// Carries out the reset of the whole account whose address is [address],
/// asked for with [startAccountReset] and due now, as a new [code] mailed to
/// it for [request] proves: [setup] (a new password, new keys and a new
/// recovery phrase's wrapping, all made on the device) replaces the old;
/// its authenticators, recovery codes and resets go, and every session of
/// the account here ends. Until an authenticator is confirmed, the password
/// alone signs in. Returns the account, for the caller's session.
///
/// Refused ([PasswordRefusedException]) for a setup out of range
/// ([PasswordRefusal.invalidSetup]), as [startAccountReset] refuses, without
/// such a reset ([PasswordRefusal.noReset]) and before its time
/// ([PasswordRefusal.notDue]).
Future<AccountSessionsEnded> completeAccountReset(
  Session session, {
  required String address,
  required UuidValue request,
  required String code,
  required PasswordSetup setup,
}) async {
  final pod = session.serverpod;
  requirePasswordKeys(pod);
  if (!isPasswordSetup(setup)) {
    throw refusedFor(PasswordRefusal.invalidSetup);
  }
  final proven = await proveAddressCode(
    session,
    request: request,
    code: code,
    purpose: EmailCodePurpose.accountReset,
  );
  final to = normalizedAddress(address);
  if (to == null || addressHash(pod, to) != proven) {
    throw refusedFor(PasswordRefusal.noReset);
  }
  final account = await _accountWithPassword(session, proven);
  final now = clock.now().toUtc();
  final endedBefore = await session.db.transaction((transaction) async {
    // DELETE FROM "account_reset" WHERE "authUserId" = $1 AND "kind" = $2
    //   RETURNING *
    final reset = (await AccountReset.db.deleteWhere(
      session,
      where: (t) =>
          t.authUserId.equals(account) &
          t.kind.equals(AccountResetKind.account),
      transaction: transaction,
    )).firstOrNull;
    // A week after it took effect, it lapsed (the full reading's M2): as
    // never asked, its row left to the pruning.
    if (reset == null || resetLapsed(reset, now)) {
      throw refusedFor(PasswordRefusal.noReset);
    }
    if (reset.takesEffectAt.isAfter(now)) {
      throw PasswordRefusedException(
        reason: PasswordRefusal.notDue,
        takesEffectAt: reset.takesEffectAt,
      );
    }
    // SELECT * FROM "account_password" WHERE "authUserId" = $1
    final row = await AccountPassword.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(account),
      transaction: transaction,
    );
    // UPDATE "account_password" SET … WHERE "id" = $1 (the account's row)
    await AccountPassword.db.updateRow(
      session,
      passwordRowOf(account, setup, now: now, row: row),
      transaction: transaction,
    );
    // DELETE FROM "totp_authenticator" WHERE "authUserId" = $1
    await TotpAuthenticator.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(account),
      transaction: transaction,
    );
    // DELETE FROM "recovery_code" WHERE "authUserId" = $1
    await RecoveryCode.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(account),
      transaction: transaction,
    );
    // The codes refused before go with the authenticators they were tried
    // against (the re-review's sixth finding).
    // DELETE FROM "second_factor_failures" WHERE "authUserId" = $1
    await SecondFactorFailures.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(account),
      transaction: transaction,
    );
    // The passkeys too: what they seal are the keys the account had.
    await forgetPasskeysOf(session, account, transaction: transaction);
    // DELETE FROM "account_reset" WHERE "authUserId" = $1
    await AccountReset.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(account),
      transaction: transaction,
    );
    // The authenticators' reset, taken effect: the password alone signs in
    // until one is confirmed (`secondFactor`).
    // INSERT INTO "account_reset" ("authUserId", "kind", "takesEffectAt",
    //   "createdAt") VALUES ($1, 'authenticator', $2, $2)
    await AccountReset.db.insertRow(
      session,
      AccountReset(
        authUserId: account,
        kind: AccountResetKind.authenticator,
        takesEffectAt: now,
        createdAt: now,
      ),
      transaction: transaction,
    );
    return await endSessionsEverywhere(
      session,
      account,
      transaction: transaction,
    );
  });
  // Their devices learn at once that their sessions ended, everywhere.
  await announceSessionsEnded(session, account);
  return (account: account, endedBefore: endedBefore);
}

/// The account whose address's hash is [hash], with a password; refused
/// ([PasswordRefusal.noPassword]) for none.
Future<UuidValue> _accountWithPassword(Session session, String hash) async {
  // SELECT * FROM "email_identity" WHERE "addressHash" = $1
  final identity = await EmailIdentity.db.findFirstRow(
    session,
    where: (t) => t.addressHash.equals(hash),
  );
  // SELECT count(*) FROM "account_password" WHERE "authUserId" = $1
  if (identity == null ||
      await AccountPassword.db.count(
            session,
            where: (t) => t.authUserId.equals(identity.authUserId),
          ) ==
          0) {
    throw refusedFor(PasswordRefusal.noPassword);
  }
  return identity.authUserId;
}

/// Asks for [account]'s reset of [kind], [resetDelay] from now, unless one
/// is asked for already, whose time stays; tells [to] by mail in
/// [language], in the same transaction, so a reset nobody was told of never
/// starts.
Future<ResetPending> _askForReset(
  Session session,
  UuidValue account,
  AccountResetKind kind, {
  required String to,
  required String language,
}) async {
  final mailer = EmailCodes.of(session.serverpod).mailer;
  if (mailer == null) {
    throw refusedFor(PasswordRefusal.unavailable);
  }
  final now = clock.now().toUtc();
  return await session.db.transaction((transaction) async {
    // SELECT * FROM "account_reset" WHERE "authUserId" = $1 AND "kind" = $2
    final waiting = await AccountReset.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(account) & t.kind.equals(kind),
      transaction: transaction,
    );
    if (waiting != null) {
      // Asked again once it lapsed (the full reading's M2): it waits anew,
      // with a new mail. (An authenticators' reset is asked only while one
      // is confirmed, so never once carried out.)
      if (!resetLapsed(waiting, now)) {
        return ResetPending(takesEffectAt: waiting.takesEffectAt);
      }
      // DELETE FROM "account_reset" WHERE "id" = $1
      await AccountReset.db.deleteRow(
        session,
        waiting,
        transaction: transaction,
      );
    }
    // INSERT INTO "account_reset" ("authUserId", "kind", "takesEffectAt",
    //   "createdAt") VALUES ($1, $2, $3, $4)
    final reset = await AccountReset.db.insertRow(
      session,
      AccountReset(
        authUserId: account,
        kind: kind,
        takesEffectAt: now.add(resetDelay),
        createdAt: now,
      ),
      transaction: transaction,
    );
    try {
      await mailer.sendResetNotice(
        session,
        to: to,
        kind: kind,
        takesEffectAt: reset.takesEffectAt,
        language: language == 'de' ? 'de' : 'en',
      );
    } on Exception catch (error) {
      // Its type only: what the mail service answered may name the address.
      session.log(
        'Mailing a reset notice failed: ${error.runtimeType}',
        level: LogLevel.warning,
      );
      throw EmailSignInRefusedException(
        reason: EmailSignInRefusal.mailFailed,
      );
    }
    return ResetPending(takesEffectAt: reset.takesEffectAt);
  });
}

/// The notice of codes waiting for [account], to [typed] if it is the
/// account's address; refused ([PasswordRefusal.wrongCredentials])
/// otherwise, before any code is checked, as [requireNoticeTo].
Future<CodesWaitNotice> _requireNoticeOf(
  Session session,
  UuidValue account,
  String typed,
  String language,
) async {
  final to = normalizedAddress(typed);
  // SELECT * FROM "email_identity"
  //   WHERE "addressHash" = $1 AND "authUserId" = $2
  final identity = to == null
      ? null
      : await EmailIdentity.db.findFirstRow(
          session,
          where: (t) =>
              t.addressHash.equals(addressHash(session.serverpod, to)) &
              t.authUserId.equals(account),
        );
  if (to == null || identity == null) {
    throw refusedFor(PasswordRefusal.wrongCredentials);
  }
  return (to: to, language: language);
}
