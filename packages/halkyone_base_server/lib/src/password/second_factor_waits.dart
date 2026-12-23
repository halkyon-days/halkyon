import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/password/account_resets.dart';
import 'package:serverpod/serverpod.dart';

// Codes guessed with the password known (ADR 0017; the second reading's M4):
// every code checked against an account's authenticators after a right
// password in a sign-in or a proof of the recovery phrase, and every
// recovery code there, counts as it is
// tried (before it is checked, so codes sent at once can't slip past), per
// account and way the code came (`SecondFactorPath`: after the password, or
// after the recovery phrase; the full reading's M3: whoever knows the
// password made codes wait, and the phrase's owner was held back from their
// reset too), from every network. After every [codeFailuresBeforeWait] tried
// in a row no code is taken for a while, an hour the first time and twice
// as long each time after, [longestCodeWait] at the most, and the owner is
// mailed as each wait begins: every call carrying such a code takes the
// account's address, refused before the code is checked when it isn't
// theirs (the re-review's fourth finding), so whoever guesses can't keep
// the mail away. A code accepted clears all of it. Only ever after a right
// password or phrase, so a wait tells nobody else anything. A signed-in
// owner's proofs (`OwnerProof`: a change, a new phrase, the authenticators,
// deletion) neither count here nor wait (the third reading's second
// finding: whoever knows the password held a signed-in owner out of
// changing it); they count for their session alone (`owner_proof_tries.dart`).
// A new password forgets the waits (`changePassword`).

/// How many codes are refused in a row before codes wait.
const codeFailuresBeforeWait = 10;

/// How long codes wait the first time.
const firstCodeWait = Duration(hours: 1);

/// The longest codes wait: a day. Longer would hold their owner out of
/// their own account for days on the say of whoever knows the password; at
/// a day, ten guesses a day still hit one authenticator's code with a
/// chance of about 1 % a year, which is why the owner is told by mail at
/// every wait, to change the password.
const longestCodeWait = Duration(days: 1);

/// Takes an attempt at a code for [account], counted before the code is
/// checked (the re-review's first finding): codes sent at once can't all be
/// checked before a wait begins. Refused ([PasswordRefusal.codesWait], with
/// when codes are taken again) while [account]'s codes wait. Every
/// [codeFailuresBeforeWait]th attempt in a row begins the next wait as it
/// is counted, and is checked still; it returns when that wait ends, null
/// for any other attempt. A code accepted clears it all ([clearRefusedCodes]),
/// that wait too.
///
/// One attempt at a time per account (a transaction holding an advisory
/// lock on the account's key), so of codes sent at once at most the ten
/// before a wait are checked.
///
/// While codes wait, the account's owner can't sign in to call a reset
/// off: a wait that begins, and an attempt a wait refuses, push the
/// account's resets out past it (`pushOutResets`, the full reading's H1).
Future<DateTime?> takeCodeAttempt(
  Session session,
  UuidValue account, {
  SecondFactorPath path = SecondFactorPath.password,
}) async {
  final taken = await _takeCodeAttempt(session, account, path);
  final heldOutUntil = taken.refusedUntil ?? taken.began;
  if (heldOutUntil != null) {
    await pushOutResets(session, account, heldOutUntil);
  }
  if (taken.refusedUntil case final waiting?) {
    throw PasswordRefusedException(
      reason: PasswordRefusal.codesWait,
      takesEffectAt: waiting,
    );
  }
  return taken.began;
}

/// [takeCodeAttempt]'s count: the wait that refused the attempt, or the
/// wait it began.
Future<({DateTime? refusedUntil, DateTime? began})> _takeCodeAttempt(
  Session session,
  UuidValue account,
  SecondFactorPath path,
) {
  final now = clock.now().toUtc();
  return session.db.transaction((transaction) async {
    // SELECT pg_advisory_xact_lock($1)
    await session.db.unsafeQuery(
      'SELECT pg_advisory_xact_lock(@key)',
      parameters: QueryParameters.named({
        'key': _lockKeyOf('second_factor:${account.uuid}:${path.name}'),
      }),
      transaction: transaction,
    );
    // SELECT * FROM "second_factor_failures"
    //   WHERE "authUserId" = $1 AND "path" = $2
    final row = await SecondFactorFailures.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(account) & t.path.equals(path),
      transaction: transaction,
    );
    final waiting = row?.waitUntil;
    if (waiting != null && waiting.isAfter(now)) {
      return (refusedUntil: waiting, began: null);
    }
    final failures = (row?.failures ?? 0) + 1;
    final waits = row?.waits ?? 0;
    final begins = failures % codeFailuresBeforeWait == 0;
    final until = begins ? now.add(codeWait(waits)) : null;
    final counted = SecondFactorFailures(
      id: row?.id,
      authUserId: account,
      path: path,
      failures: failures,
      waits: begins ? waits + 1 : waits,
      waitUntil: until ?? waiting,
      updatedAt: now,
    );
    if (row == null) {
      // INSERT INTO "second_factor_failures" (…) VALUES (…)
      await SecondFactorFailures.db.insertRow(
        session,
        counted,
        transaction: transaction,
      );
    } else {
      // UPDATE "second_factor_failures" SET … WHERE "id" = $1
      await SecondFactorFailures.db.updateRow(
        session,
        counted,
        transaction: transaction,
      );
    }
    return (refusedUntil: null, began: until);
  });
}

/// A key for Postgres' advisory locks from [text] (FNV-1a, 64 bits), as
/// Serverpod's rate limiter makes its own.
int _lockKeyOf(String text) {
  // A server's code, never compiled to JavaScript: 64-bit integers hold.
  // ignore: avoid_js_rounded_ints
  const offsetBasis = 0xcbf29ce484222325;
  const prime = 0x100000001b3;
  var hash = offsetBasis;
  for (final unit in utf8.encode(text)) {
    hash = (hash ^ unit) * prime;
  }
  return hash;
}

/// How long codes wait after [waits] waits before: an hour times two to
/// their number, [longestCodeWait] at the most.
Duration codeWait(int waits) {
  final hours = pow(2, min(waits, 16)).toInt();
  final wait = firstCodeWait * hours;
  return wait > longestCodeWait ? longestCodeWait : wait;
}

/// Clears [account]'s refused codes, both ways': one was accepted.
Future<void> clearRefusedCodes(Session session, UuidValue account) =>
    // DELETE FROM "second_factor_failures" WHERE "authUserId" = $1
    SecondFactorFailures.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(account),
    );
