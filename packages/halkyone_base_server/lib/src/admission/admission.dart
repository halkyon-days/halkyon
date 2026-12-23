import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:halkyone_base_server/src/admission/sign_up_config.dart';
import 'package:halkyone_base_server/src/auth/account.dart';
import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/password/passwords.dart'
    show hasConfirmedAuthenticator, refusedFor;
import 'package:halkyone_core/halkyone_core.dart' show bip39English;
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

// Who signs up, and the accounts that wait for an operator (Halkyon's
// ADR 0021, D19 to D26 and D31), kept by the register alone. A waiting
// account gets no session in any service: every session is made by
// `issueSession` (`people.dart`), which asks the register first ([waitOf])
// and hands the device a pass in its place.

/// At most this many new accounts wait at once (D25), so strangers can't
/// flood the operator's list; suspended ones aren't counted.
const maxWaitingSignUps = 10;

/// How long a new account waits unapproved before it is deleted (D25).
const unapprovedSignUpLifetime = Duration(days: 14);

/// How long a waiting pass holds, approved or not: a device that hasn't
/// looked since signs in anew.
const waitingPassLifetime = Duration(days: 30);

/// At most this many passes per account: each sign-in while it waits makes
/// one, the oldest going first.
const maxWaitingPasses = 5;

final _random = Random.secure();

/// The key of the lock that sign-ups waiting take while they count and add
/// themselves, so that two at once never make 11 (`pg_advisory_xact_lock`).
const _signUpsLock = 0x68616c6b0001;

/// Refused ([SignUpRefusal.closed]) where [pod]'s operator takes no new
/// accounts: called where nothing tells whether an account exists, before
/// anything is counted or used.
void refuseClosedSignUps(Serverpod pod) {
  if (signUpModeOf(pod) == SignUpMode.closed) {
    throw SignUpRefusedException(reason: SignUpRefusal.closed);
  }
}

/// What [account], new, gets as it is made in [transaction] (D19): nothing
/// more where sign-ups are open; a wait for approval, with its matching
/// code, where they need it, refused ([SignUpRefusal.tooManyWaiting]) while
/// [maxWaitingSignUps] wait; refused ([SignUpRefusal.closed]) where they are
/// closed. A refusal rolls the account back with the transaction.
Future<void> admitNewAccount(
  Session session,
  UuidValue account, {
  required Transaction transaction,
}) async {
  switch (signUpModeOf(session.serverpod)) {
    case SignUpMode.open:
      return;
    case SignUpMode.closed:
      throw SignUpRefusedException(reason: SignUpRefusal.closed);
    case SignUpMode.approval:
      await session.db.unsafeExecute(
        'SELECT pg_advisory_xact_lock($_signUpsLock)',
        transaction: transaction,
      );
      // SELECT count(*) FROM "waiting_account" WHERE "suspendedAt" IS NULL
      if (await WaitingAccount.db.count(
            session,
            where: (t) => t.suspendedAt.equals(null),
            transaction: transaction,
          ) >=
          maxWaitingSignUps) {
        throw SignUpRefusedException(reason: SignUpRefusal.tooManyWaiting);
      }
      // INSERT INTO "waiting_account" ("authUserId", "since", "words")
      //   VALUES ($1, $2, $3)
      await WaitingAccount.db.insertRow(
        session,
        WaitingAccount(
          authUserId: account,
          since: clock.now().toUtc(),
          words: newMatchingWords().join(' '),
        ),
        transaction: transaction,
      );
  }
}

/// A new matching code (D33): four words of BIP-39's English list, each
/// chosen at random (44 bits).
List<String> newMatchingWords() => [
  for (var i = 0; i < 4; i++)
    bip39English[_random.nextInt(bip39English.length)],
];

/// The wait [account] is in, with a new pass for the device signing in:
/// null where it may have a session, as it doesn't wait, or it is an
/// operator, who never waits (D32) and whose wait goes now.
Future<AccountWaitingException?> waitOf(
  Session session,
  UuidValue account,
) => session.db.transaction((transaction) async {
  // SELECT … FROM "waiting_account" WHERE "authUserId" = $1
  final waiting = await WaitingAccount.db.findFirstRow(
    session,
    where: (t) => t.authUserId.equals(account),
    transaction: transaction,
  );
  if (waiting == null) {
    return null;
  }
  if (await _isOperator(session, account, transaction: transaction)) {
    // DELETE FROM "waiting_account" WHERE "id" = $1
    await WaitingAccount.db.deleteRow(
      session,
      waiting,
      transaction: transaction,
    );
    return null;
  }
  final pass = base64Url
      .encode([
        for (var i = 0; i < 32; i++) _random.nextInt(256),
      ])
      .replaceAll('=', '');
  // INSERT INTO "waiting_pass" ("authUserId", "passHash", "madeAt")
  //   VALUES ($1, $2, $3)
  await WaitingPass.db.insertRow(
    session,
    WaitingPass(
      authUserId: account,
      passHash: _hashOf(pass),
      madeAt: clock.now().toUtc(),
    ),
    transaction: transaction,
  );
  // DELETE FROM "waiting_pass" WHERE "id" IN (SELECT "id" FROM
  //   "waiting_pass" WHERE "authUserId" = $1
  //   ORDER BY "madeAt" DESC, "id" DESC OFFSET 5)
  final beyond = await WaitingPass.db.find(
    session,
    where: (t) => t.authUserId.equals(account),
    orderByList: (t) => [t.madeAt.desc(), t.id.desc()],
    offset: maxWaitingPasses,
    transaction: transaction,
  );
  if (beyond.isNotEmpty) {
    await WaitingPass.db.delete(session, beyond, transaction: transaction);
  }
  // SELECT "handle" FROM "public_profile" WHERE "authUserId" = $1
  final profile = await PublicProfile.db.findFirstRow(
    session,
    where: (t) => t.authUserId.equals(account),
    transaction: transaction,
  );
  return AccountWaitingException(
    pass: pass,
    words: waiting.words.split(' '),
    handle: profile?.handle,
    suspended: waiting.suspendedAt != null,
  );
});

/// Where the account [pass] was handed out for stands (D31): approved, the
/// pass going with this answer, as an operator's account is (D32); unknown
/// for a pass nobody has (forgotten, past its time, or gone with its
/// account).
Future<WaitingState> lookWhileWaiting(Session session, String pass) =>
    session.db.transaction((transaction) async {
      final held = await _passOf(session, pass, transaction: transaction);
      if (held == null) {
        return WaitingState.unknown;
      }
      final waiting = await _waitingOf(
        session,
        held.authUserId,
        transaction: transaction,
      );
      if (waiting != null &&
          !await _isOperator(
            session,
            held.authUserId,
            transaction: transaction,
          )) {
        return waiting.suspendedAt == null
            ? WaitingState.waiting
            : WaitingState.suspended;
      }
      if (waiting != null) {
        // DELETE FROM "waiting_account" WHERE "id" = $1
        await WaitingAccount.db.deleteRow(
          session,
          waiting,
          transaction: transaction,
        );
      }
      // DELETE FROM "waiting_pass" WHERE "id" = $1
      await WaitingPass.db.deleteRow(session, held, transaction: transaction);
      return WaitingState.approved;
    });

/// Deletes the account [pass] was handed out for, new and waiting, with all
/// it has (D23: a refusal would lose nothing either); whether it did. Not a
/// suspended one (D22), whose deletion takes its owner's password and a
/// code, as every account's does (ADR 0017), nor for a pass nobody has.
Future<bool> deleteWaitingAccount(Session session, String pass) async {
  final held = await _passOf(session, pass);
  if (held == null) {
    return false;
  }
  final waiting = await _waitingOf(session, held.authUserId);
  if (waiting == null || waiting.suspendedAt != null) {
    return false;
  }
  await deletePerson(session, held.authUserId);
  return true;
}

/// Forgets [pass], as its device no longer waits with it.
Future<void> forgetWaitingPass(Session session, String pass) async {
  // DELETE FROM "waiting_pass" WHERE "passHash" = $1
  await WaitingPass.db.deleteWhere(
    session,
    where: (t) => t.passHash.equals(_hashOf(pass)),
  );
}

/// The account [pass] was handed out for, while that pass may set up its
/// first authenticator (22 Nov 2026): a sign-up that met the wait goes on
/// to its authenticator and recovery codes before the wait screen, so that
/// the account, once approved, signs in as any other. Only a new account's
/// (not a suspended one, approved before, whose way in is its owner's to
/// mend signed in) and only while none of its authenticators is confirmed:
/// the pass never changes a second factor there is. Refused
/// ([PasswordRefusal.sessionEnded], one answer for all: the device signs in
/// again) otherwise, and for a pass nobody holds.
Future<UuidValue> accountWaitingFirstAuthenticator(
  Session session,
  String pass,
) async {
  final held = await _passOf(session, pass);
  if (held == null) {
    throw refusedFor(PasswordRefusal.sessionEnded);
  }
  final account = held.authUserId;
  // SELECT … FROM "waiting_account" WHERE "authUserId" = $1
  final waiting = await WaitingAccount.db.findFirstRow(
    session,
    where: (t) => t.authUserId.equals(account),
  );
  if (waiting?.suspendedAt != null ||
      await hasConfirmedAuthenticator(session, account)) {
    throw refusedFor(PasswordRefusal.sessionEnded);
  }
  return account;
}

/// Deletes the new accounts unapproved for [unapprovedSignUpLifetime] at
/// [now] (D25), at most [limit], each with all it has ([deletePerson]), and
/// forgets the passes past [waitingPassLifetime]; how many accounts went.
/// Suspended accounts stay, with their data, until an operator approves
/// them. Daily, with the pruning.
Future<int> forgetUnapprovedSignUps(
  Session session, {
  required DateTime now,
  int limit = 500,
}) async {
  // SELECT … FROM "waiting_account"
  //   WHERE "suspendedAt" IS NULL AND "since" < $1 ORDER BY "since" LIMIT $2
  final unapproved = await WaitingAccount.db.find(
    session,
    where: (t) =>
        t.suspendedAt.equals(null) &
        (t.since < now.toUtc().subtract(unapprovedSignUpLifetime)),
    orderBy: (t) => t.since,
    limit: limit,
  );
  for (final waiting in unapproved) {
    await deletePerson(session, waiting.authUserId);
  }
  // DELETE FROM "waiting_pass" WHERE "madeAt" < $1
  await WaitingPass.db.deleteWhere(
    session,
    where: (t) => t.madeAt < now.toUtc().subtract(waitingPassLifetime),
  );
  return unapproved.length;
}

/// [account]'s wait; null where it doesn't wait.
Future<WaitingAccount?> _waitingOf(
  Session session,
  UuidValue account, {
  Transaction? transaction,
}) =>
    // SELECT … FROM "waiting_account" WHERE "authUserId" = $1
    WaitingAccount.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(account),
      transaction: transaction,
    );

/// The pass held as [pass], while it holds; null for none.
Future<WaitingPass?> _passOf(
  Session session,
  String pass, {
  Transaction? transaction,
}) =>
    // SELECT … FROM "waiting_pass" WHERE "passHash" = $1 AND "madeAt" >= $2
    WaitingPass.db.findFirstRow(
      session,
      where: (t) =>
          t.passHash.equals(_hashOf(pass)) &
          (t.madeAt >= clock.now().toUtc().subtract(waitingPassLifetime)),
      transaction: transaction,
    );

/// Whether [account] is an operator.
Future<bool> _isOperator(
  Session session,
  UuidValue account, {
  required Transaction transaction,
}) async =>
    // SELECT … FROM "serverpod_auth_core_user" WHERE "id" = $1
    (await AuthUser.db.findById(
      session,
      account,
      transaction: transaction,
    ))?.scopeNames.contains(instanceOperator.name) ??
    false;

/// What the instance keeps of [pass]: its SHA-256, in hex. The pass is 256
/// random bits, so nothing slower is needed.
String _hashOf(String pass) => sha256.convert(utf8.encode(pass)).toString();
