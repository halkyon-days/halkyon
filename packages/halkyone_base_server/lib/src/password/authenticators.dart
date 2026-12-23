import 'package:clock/clock.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/password/key_proof.dart';
import 'package:halkyone_base_server/src/password/owner_proof_tries.dart';
import 'package:halkyone_base_server/src/password/password_change.dart';
import 'package:halkyone_base_server/src/password/password_config.dart';
import 'package:halkyone_base_server/src/password/passwords.dart';
import 'package:halkyone_base_server/src/password/totp_secrets.dart';
import 'package:halkyone_base_server/src/profile/profile_rules.dart';
import 'package:halkyone_base_server/src/push/pushes.dart';
import 'package:halkyone_base_server/src/totp/recovery_codes.dart';
import 'package:halkyone_base_server/src/totp/totp.dart';
import 'package:serverpod/serverpod.dart';

// An account's authenticators and recovery codes (ADR 0017), as their
// signed-in owner manages them on the register: a new authenticator's secret
// is made here and shown once (an `otpauth://` URI), counts once a code from
// it is accepted, and the first one confirmed brings ten recovery codes,
// shown once too. TOTP is mandatory: the last confirmed authenticator stays.
// Once one is confirmed, every change takes the owner's proof (`OwnerProof`:
// the password and a code, `proveOwner`, the third reading): a session alone
// never gets a code of the account's checked.

/// How many authenticators an account may have, confirmed or not.
const maxAuthenticators = 10;

/// How long an authenticator nobody confirmed is kept
/// ([forgetUnconfirmedAuthenticators]).
const unconfirmedAuthenticatorLifetime = Duration(days: 1);

/// The longest name of an authenticator.
const maxAuthenticatorNameLength = 40;

/// The longest account name an authenticator app shows.
const _maxLabelLength = 254;

/// A new authenticator of [person], called [name], for an app to read: its
/// secret, made here and kept sealed ([sealTotpSecret]), in an `otpauth://`
/// URI naming the instance's account domain and [label] (what the person
/// signs in with, as their device remembers it; the register keeps no
/// address). It counts once confirmed ([confirmAuthenticator]).
///
/// Refused ([PasswordRefusedException]) without a password
/// ([PasswordRefusal.noPassword]), for a name empty or longer than
/// [maxAuthenticatorNameLength] ([PasswordRefusal.invalidSetup]), and beyond
/// [maxAuthenticators] ([PasswordRefusal.tooManyAuthenticators]).
Future<AuthenticatorEnrolment> enrolAuthenticator(
  Session session, {
  required UuidValue person,
  required String name,
  required String label,
}) async {
  final pod = session.serverpod;
  final keys = requirePasswordKeys(pod);
  final trimmed = name.trim();
  if (trimmed.isEmpty || trimmed.length > maxAuthenticatorNameLength) {
    throw refusedFor(PasswordRefusal.invalidSetup);
  }
  // A password that signs in.
  // SELECT count(*) FROM "account_password" WHERE "authUserId" = $1
  if (await AccountPassword.db.count(
        session,
        where: (t) => t.authUserId.equals(person),
      ) ==
      0) {
    throw refusedFor(PasswordRefusal.noPassword);
  }
  // SELECT count(*) FROM "totp_authenticator" WHERE "authUserId" = $1
  if (await TotpAuthenticator.db.count(
        session,
        where: (t) => t.authUserId.equals(person),
      ) >=
      maxAuthenticators) {
    throw refusedFor(PasswordRefusal.tooManyAuthenticators);
  }
  // Made here rather than by the database: the sealing binds the secret to
  // the row's ID.
  final id = const Uuid().v7obj();
  final secret = newTotpSecret();
  // INSERT INTO "totp_authenticator" (…) VALUES (…)
  await TotpAuthenticator.db.insertRow(
    session,
    TotpAuthenticator(
      id: id,
      authUserId: person,
      name: trimmed,
      secret: await sealTotpSecret(
        secret,
        totpKey: keys.totpKey,
        account: person,
        authenticator: id,
      ),
      createdAt: clock.now().toUtc(),
    ),
  );
  final account = _labelOf(label);
  return AuthenticatorEnrolment(
    authenticator: id,
    uri: otpauthUri(
      issuer: accountDomain(pod),
      account: account.isEmpty ? trimmed : account,
      secret: secret,
    ).toString(),
  );
}

/// [label] as an authenticator app shows it: trimmed, without control
/// characters, cut at [_maxLabelLength].
String _labelOf(String label) {
  final plain = label.replaceAll(RegExp(r'[\x00-\x1f\x7f]'), '').trim();
  return plain.length > _maxLabelLength
      ? plain.substring(0, _maxLabelLength)
      : plain;
}

/// Confirms [person]'s [authenticator], waiting to be confirmed, with a
/// [code] from it: it counts from now on, and a reset of the
/// authenticators, waiting or taken effect, is over (the person, signed in,
/// has one again). The account's first confirmed authenticator brings a new
/// set of recovery codes, returned to be shown once; otherwise none.
///
/// Every one counts only with the owner's [proof], so a session alone never
/// adds a second factor: while the account has a confirmed authenticator,
/// the password and a code from one of those ([proveOwner]; the third
/// reading), else whoever holds a session could add one of their own, sign
/// in with it and remove the owner's; the first (none confirmed, or after
/// a reset carried out) the password alone ([proveOwnersPassword]; the
/// fourth reading), else a stolen session of a setup never finished, or one
/// a reset left, would claim the account's second factor before its owner.
/// A proof given is always checked or refused, so no success ever passes
/// one unchecked (the session's count of wrong proofs clears only on an
/// accepted one, `asOwnerProofTry`).
///
/// Refused ([PasswordRefusedException]) for an authenticator not the
/// person's, or one confirmed already, whose code a session alone must never
/// get checked ([PasswordRefusal.unknownAuthenticator]); a wrong or used
/// code from the new one ([PasswordRefusal.wrongCode], before any proof is
/// checked, so it spends none); no proof ([PasswordRefusal.wrongCredentials]);
/// a code with the first's ([PasswordRefusal.invalidSetup]); and as
/// [proveOwner].
Future<List<String>> confirmAuthenticator(
  Session session, {
  required UuidValue person,
  required UuidValue authenticator,
  required String code,
  OwnerProof? proof,
}) async {
  final keys = requirePasswordKeys(session.serverpod);
  final row = await _authenticatorOf(session, person, authenticator);
  if (row.confirmedAt != null) {
    throw refusedFor(PasswordRefusal.unknownAuthenticator);
  }
  final secret = await openTotpSecret(
    row.secret,
    totpKey: keys.totpKey,
    account: person,
    authenticator: authenticator,
  );
  final step = switch (checkTotp(
    secret: secret,
    code: code,
    now: clock.now(),
    lastAcceptedStep: row.lastStep,
  )) {
    TotpAccepted(:final step) => step,
    TotpRefused() => throw refusedFor(PasswordRefusal.wrongCode),
  };
  if (proof == null) {
    throw refusedFor(PasswordRefusal.wrongCredentials);
  }
  if (await hasConfirmedAuthenticator(session, person)) {
    await proveOwner(
      session,
      keys,
      person: person,
      proof: proof,
      purpose: PasswordProofPurpose.addAuthenticator,
      digest: authenticatorDigest(authenticator),
    );
  } else {
    // The first: the password alone (the fourth reading), as no confirmed
    // authenticator gives a code yet.
    await proveOwnersPassword(
      session,
      keys,
      person: person,
      proof: proof,
      purpose: PasswordProofPurpose.firstAuthenticator,
      digest: authenticatorDigest(authenticator),
    );
  }
  return await session.db.transaction((transaction) async {
    // UPDATE "totp_authenticator" SET "lastStep" = $1, "confirmedAt" = $2
    //   WHERE "id" = $3 AND ("lastStep" IS NULL OR "lastStep" < $1)
    //   RETURNING *
    final confirmed = await TotpAuthenticator.db.updateWhere(
      session,
      columnValues: (t) => [
        t.lastStep(step),
        t.confirmedAt(clock.now().toUtc()),
      ],
      where: (t) =>
          t.id.equals(authenticator) &
          (t.lastStep.equals(null) | (t.lastStep < step)),
      transaction: transaction,
    );
    if (confirmed.isEmpty) {
      throw refusedFor(PasswordRefusal.wrongCode);
    }
    // DELETE FROM "account_reset" WHERE "authUserId" = $1 AND "kind" = $2
    await AccountReset.db.deleteWhere(
      session,
      where: (t) =>
          t.authUserId.equals(person) &
          t.kind.equals(AccountResetKind.authenticator),
      transaction: transaction,
    );
    // SELECT count(*) FROM "totp_authenticator" WHERE "authUserId" = $1
    //   AND "confirmedAt" IS NOT NULL AND "id" <> $2
    final others = await TotpAuthenticator.db.count(
      session,
      where: (t) =>
          t.authUserId.equals(person) &
          t.confirmedAt.notEquals(null) &
          t.id.notEquals(authenticator),
      transaction: transaction,
    );
    if (others > 0) {
      return const <String>[];
    }
    return await _replaceRecoveryCodes(
      session,
      keys,
      person,
      transaction: transaction,
    );
  });
}

/// [person]'s authenticators, the oldest first; never their secrets.
Future<List<Authenticator>> authenticatorsOf(
  Session session,
  UuidValue person,
) async => [
  // SELECT * FROM "totp_authenticator" WHERE "authUserId" = $1
  //   ORDER BY "createdAt"
  for (final row in await TotpAuthenticator.db.find(
    session,
    where: (t) => t.authUserId.equals(person),
    orderBy: (t) => t.createdAt,
  ))
    Authenticator(
      id: row.id!,
      name: row.name,
      confirmed: row.confirmedAt != null,
      createdAt: row.createdAt,
    ),
];

/// Removes [person]'s [authenticator]. One never confirmed goes as it is,
/// with no [proof] (one given is refused, so it is never passed unchecked);
/// a confirmed one only with the owner's [proof] (the password and a code,
/// [proveOwner]; the third reading), and only while another confirmed one
/// stays.
///
/// Refused ([PasswordRefusedException]) for an authenticator not the
/// person's ([PasswordRefusal.unknownAuthenticator]), the last confirmed one
/// ([PasswordRefusal.lastAuthenticator], before any proof is checked), a
/// proof missing ([PasswordRefusal.wrongCredentials]) or given where none is
/// taken ([PasswordRefusal.invalidSetup]), and as [proveOwner].
Future<void> removeAuthenticator(
  Session session, {
  required UuidValue person,
  required UuidValue authenticator,
  OwnerProof? proof,
}) async {
  final keys = requirePasswordKeys(session.serverpod);
  final row = await _authenticatorOf(session, person, authenticator);
  if (row.confirmedAt == null) {
    if (proof != null) {
      throw refusedFor(PasswordRefusal.invalidSetup);
    }
    // DELETE FROM "totp_authenticator" WHERE "id" = $1 AND "authUserId" = $2
    await TotpAuthenticator.db.deleteWhere(
      session,
      where: (t) => t.id.equals(authenticator) & t.authUserId.equals(person),
    );
    return;
  }
  final confirmed = await confirmedAuthenticatorsOf(session, person);
  if (confirmed.length < 2) {
    throw refusedFor(PasswordRefusal.lastAuthenticator);
  }
  if (proof == null) {
    throw refusedFor(PasswordRefusal.wrongCredentials);
  }
  await proveOwner(
    session,
    keys,
    person: person,
    proof: proof,
    purpose: PasswordProofPurpose.removeAuthenticator,
    digest: authenticatorDigest(authenticator),
  );
  // Serializable: two removals at once must not take both of the last two.
  await session.db.transaction(
    (transaction) async {
      // SELECT count(*) FROM "totp_authenticator" WHERE "authUserId" = $1
      //   AND "confirmedAt" IS NOT NULL AND "id" <> $2
      final others = await TotpAuthenticator.db.count(
        session,
        where: (t) =>
            t.authUserId.equals(person) &
            t.confirmedAt.notEquals(null) &
            t.id.notEquals(authenticator),
        transaction: transaction,
      );
      if (others == 0) {
        throw refusedFor(PasswordRefusal.lastAuthenticator);
      }
      // DELETE FROM "totp_authenticator"
      //   WHERE "id" = $1 AND "authUserId" = $2
      await TotpAuthenticator.db.deleteWhere(
        session,
        where: (t) => t.id.equals(authenticator) & t.authUserId.equals(person),
        transaction: transaction,
      );
    },
    settings: const TransactionSettings(
      isolationLevel: IsolationLevel.serializable,
    ),
  );
}

/// A new set of recovery codes for [person], replacing the old, with the
/// owner's [proof] (the password and a code, [proveOwner]; the third
/// reading): returned to be shown once. Refused as [proveOwner].
Future<List<String>> newRecoveryCodes(
  Session session, {
  required UuidValue person,
  required OwnerProof proof,
}) async {
  final keys = requirePasswordKeys(session.serverpod);
  await proveOwner(
    session,
    keys,
    person: person,
    proof: proof,
    purpose: PasswordProofPurpose.newRecoveryCodes,
  );
  return await session.db.transaction(
    (transaction) =>
        _replaceRecoveryCodes(session, keys, person, transaction: transaction),
  );
}

/// Deletes the authenticators nobody confirmed within
/// [unconfirmedAuthenticatorLifetime] at [now], the sign-in challenges past
/// their time and the counts of wrong proofs of sessions that ended
/// (`forgetEndedSessionsCodeTries`) and their push addresses
/// (`forgetEndedSessionsPushAddresses`), and returns how many rows went: hourly,
/// with the pruning (`PruningFutureCall`).
Future<int> forgetUnconfirmedAuthenticators(
  Session session, {
  required DateTime now,
}) async {
  // DELETE FROM "totp_authenticator"
  //   WHERE "confirmedAt" IS NULL AND "createdAt" < $1
  final authenticators = await TotpAuthenticator.db.deleteWhere(
    session,
    where: (t) =>
        t.confirmedAt.equals(null) &
        (t.createdAt < now.toUtc().subtract(unconfirmedAuthenticatorLifetime)),
  );
  // DELETE FROM "sign_in_challenge" WHERE "createdAt" < $1
  final challenges = await SignInChallenge.db.deleteWhere(
    session,
    where: (t) => t.createdAt < now.toUtc().subtract(signInChallengeLifetime),
  );
  final tries = await forgetEndedSessionsCodeTries(session);
  final pushes = await forgetEndedSessionsPushAddresses(session);
  return authenticators.length + challenges.length + tries + pushes;
}

/// [person]'s authenticator [id]; refused
/// ([PasswordRefusal.unknownAuthenticator]) for anyone else's, or none.
Future<TotpAuthenticator> _authenticatorOf(
  Session session,
  UuidValue person,
  UuidValue id,
) async =>
    // SELECT * FROM "totp_authenticator" WHERE "id" = $1 AND "authUserId" = $2
    await TotpAuthenticator.db.findFirstRow(
      session,
      where: (t) => t.id.equals(id) & t.authUserId.equals(person),
    ) ??
    (throw refusedFor(PasswordRefusal.unknownAuthenticator));

/// Replaces [person]'s recovery codes with a new set, whose codes it
/// returns.
Future<List<String>> _replaceRecoveryCodes(
  Session session,
  PasswordKeys keys,
  UuidValue person, {
  required Transaction transaction,
}) async {
  final codes = RecoveryCodes.generate(keys.recoveryCodeKey);
  // DELETE FROM "recovery_code" WHERE "authUserId" = $1
  await RecoveryCode.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(person),
    transaction: transaction,
  );
  // INSERT INTO "recovery_code" ("authUserId", "hash") VALUES …
  await RecoveryCode.db.insert(session, [
    for (final hash in codes.hashes)
      RecoveryCode(authUserId: person, hash: hash),
  ], transaction: transaction);
  return codes.codes;
}
