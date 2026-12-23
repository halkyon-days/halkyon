import 'package:clock/clock.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

// Resets that wait (ADR 0017, D3), and how long they stay (the full
// reading's M2 and the reading of its fixes' A2): a reset that took effect
// and was never carried out lapses a week later, as never asked, and every
// reset not carried out lapses 30 days after it was asked, whatever moved
// it, so an authenticator's reset asked and forgotten doesn't leave the
// account to the password alone for good, nor an account's reset to
// whoever holds the mailbox a year on, nor can anyone keep one alive. Asked
// again, it waits anew, with a new mail. A reset of the authenticators
// carried out never lapses: its row says the password alone signs in until
// an authenticator is confirmed, which removes it.
//
// Nor does a reset take effect before its owner had [resetDelay] outside
// hold-outs to call it off (the full reading's H1, as the reading of its
// fixes' A1 bounded it): whoever knows the password made the codes wait,
// or whoever knows the address filled its proofs' ceiling, and the owner's
// sign-in, which calls every reset off, was refused. Each such hold-out
// that begins before the reset takes effect moves it on by the time it
// holds the owner out and no hold-out counted before did
// ([pushOutResets]): a burst that holds the owner out for an hour buys an
// hour, never another 72, and refusals within an hour already counted buy
// nothing. A signed-in device shows the waiting resets (`SignInWays`),
// whose owner calls them off with their proof, which no wait holds back.
//
// Nor do hold-outs move a reset past [resetWaitsAtMost] after it was asked
// (the short reading's M3, decided by the developer on 21 Oct): whoever
// knows only the address can fill its ceiling every hour, and would
// otherwise keep any reset, the owner's own recovery too, from ever taking
// effect. Fourteen days bound what such a stranger delays; whoever means to
// take the account over with the password and the mailbox (or the phrase)
// has to hold its owner out for all of them, while every wait mails the
// owner. With the cap, a reset not carried out lapses a week after it took
// effect, within [resetLivesAtMost] (kept as the bound a reset never
// outlives).

const resetDelay = Duration(hours: 72);

/// How long a reset that took effect waits to be carried out before it
/// lapses.
const resetLapsesAfter = Duration(days: 7);

/// How long after it was asked a reset not carried out lapses, however far
/// hold-outs moved it.
const resetLivesAtMost = Duration(days: 30);

/// How long after it was asked a reset takes effect at the latest, however
/// long its owner is held out.
const resetWaitsAtMost = Duration(days: 14);

/// Whether [reset] lapsed at [now]: a week or more since it took effect.
/// For a reset of the authenticators only while it isn't carried out (the
/// account still has a confirmed authenticator): the caller knows which.
bool resetLapsed(AccountReset reset, DateTime now) =>
    !reset.takesEffectAt.add(resetLapsesAfter).isAfter(now) ||
    !reset.createdAt.add(resetLivesAtMost).isAfter(now);

/// Deletes the resets that lapsed at [now], and returns how many: an
/// account's, and an authenticators' reset not carried out (its account
/// still has a confirmed authenticator). Daily, with the pruning.
Future<int> forgetLapsedResets(
  Session session, {
  required DateTime now,
}) async {
  final tookEffectBy = now.toUtc().subtract(resetLapsesAfter);
  final askedBy = now.toUtc().subtract(resetLivesAtMost);
  // DELETE FROM "account_reset" WHERE "kind" = 'account'
  //   AND ("takesEffectAt" <= $1 OR "createdAt" <= $2) RETURNING *
  final accounts = await AccountReset.db.deleteWhere(
    session,
    where: (t) =>
        t.kind.equals(AccountResetKind.account) &
        ((t.takesEffectAt <= tookEffectBy) | (t.createdAt <= askedBy)),
  );
  // SELECT * FROM "account_reset" WHERE "kind" = 'authenticator'
  //   AND ("takesEffectAt" <= $1 OR "createdAt" <= $2)
  final candidates = await AccountReset.db.find(
    session,
    where: (t) =>
        t.kind.equals(AccountResetKind.authenticator) &
        ((t.takesEffectAt <= tookEffectBy) | (t.createdAt <= askedBy)),
  );
  if (candidates.isEmpty) {
    return accounts.length;
  }
  // SELECT * FROM "totp_authenticator"
  //   WHERE "authUserId" = ANY($1) AND "confirmedAt" IS NOT NULL
  final waiting = {
    for (final row in await TotpAuthenticator.db.find(
      session,
      where: (t) =>
          t.authUserId.inSet({
            for (final reset in candidates) reset.authUserId,
          }) &
          t.confirmedAt.notEquals(null),
    ))
      row.authUserId,
  };
  final lapsed = [
    for (final reset in candidates)
      if (waiting.contains(reset.authUserId)) reset,
  ];
  if (lapsed.isNotEmpty) {
    // DELETE FROM "account_reset" WHERE "id" = ANY($1)
    await AccountReset.db.delete(session, lapsed);
  }
  return accounts.length + lapsed.length;
}

/// Moves [account]'s resets not carried out, nor lapsed, on by the time its
/// owner is held out from now until [heldOutUntil] and no hold-out counted
/// before covered, where that hold-out begins before the reset takes
/// effect, never past [resetWaitsAtMost] after it was asked (see above).
/// Each reset's row keeps until when hold-outs were counted, under a row
/// lock, so refusals at once count once.
Future<void> pushOutResets(
  Session session,
  UuidValue account,
  DateTime heldOutUntil,
) async {
  final now = clock.now().toUtc();
  final until = heldOutUntil.toUtc();
  if (!until.isAfter(now)) {
    return;
  }
  await session.db.transaction((transaction) async {
    // SELECT * FROM "account_reset" WHERE "authUserId" = $1 FOR UPDATE
    final rows = await AccountReset.db.find(
      session,
      where: (t) => t.authUserId.equals(account),
      lockMode: LockMode.forUpdate,
      transaction: transaction,
    );
    if (rows.isEmpty) {
      return;
    }
    // SELECT count(*) FROM "totp_authenticator"
    //   WHERE "authUserId" = $1 AND "confirmedAt" IS NOT NULL
    final notCarriedOut =
        await TotpAuthenticator.db.count(
          session,
          where: (t) =>
              t.authUserId.equals(account) & t.confirmedAt.notEquals(null),
          transaction: transaction,
        ) >
        0;
    for (final reset in rows) {
      if (resetLapsed(reset, now) ||
          (reset.kind == AccountResetKind.authenticator && !notCarriedOut)) {
        continue;
      }
      final counted = reset.heldOutUntil;
      final from = counted != null && counted.isAfter(now) ? counted : now;
      final latest = reset.createdAt.add(resetWaitsAtMost);
      if (!until.isAfter(from) ||
          !reset.takesEffectAt.isAfter(from) ||
          !reset.takesEffectAt.isBefore(latest)) {
        continue;
      }
      final pushed = reset.takesEffectAt.add(until.difference(from));
      // UPDATE "account_reset" SET "takesEffectAt" = $1, "heldOutUntil" = $2
      //   WHERE "id" = $3
      await AccountReset.db.updateRow(
        session,
        reset.copyWith(
          takesEffectAt: pushed.isAfter(latest) ? latest : pushed,
          heldOutUntil: until,
        ),
        columns: (t) => [t.takesEffectAt, t.heldOutUntil],
        transaction: transaction,
      );
    }
  });
}

/// When [account]'s resets waiting (or due, not carried out and not lapsed)
/// take effect, each kind's; null for none.
Future<({DateTime? authenticator, DateTime? account})> waitingResets(
  Session session,
  UuidValue account,
) async {
  final now = clock.now().toUtc();
  // SELECT * FROM "account_reset" WHERE "authUserId" = $1
  final rows = await AccountReset.db.find(
    session,
    where: (t) => t.authUserId.equals(account),
  );
  DateTime? whenOf(AccountResetKind kind) => rows
      .where((reset) => reset.kind == kind && !resetLapsed(reset, now))
      .firstOrNull
      ?.takesEffectAt;
  final authenticatorAt = whenOf(AccountResetKind.authenticator);
  return (
    authenticator:
        authenticatorAt != null &&
            // SELECT count(*) FROM "totp_authenticator"
            //   WHERE "authUserId" = $1 AND "confirmedAt" IS NOT NULL
            await TotpAuthenticator.db.count(
                  session,
                  where: (t) =>
                      t.authUserId.equals(account) &
                      t.confirmedAt.notEquals(null),
                ) >
                0
        ? authenticatorAt
        : null,
    account: whenOf(AccountResetKind.account),
  );
}
