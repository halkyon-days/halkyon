import 'dart:async';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:halkyone_base_server/src/register/accounts_mode.dart';
import 'package:halkyone_base_server/src/register/deletion_notices.dart';
import 'package:meta/meta.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

// Ending an account's sessions in every service of the instance (ADR 0017:
// its password changed, or was reset). The register ends its own at once and
// keeps a notice for each member, told at once and hourly until it confirms,
// as deletions are told (ADR 0016). A notice names a moment: the sessions
// created before it end, so a sign-in after the change stays, whenever the
// notice arrives.

/// The account a reset was for, and the moment its sessions created before
/// ended everywhere: a session for the reset is made after it
/// (`issueSessionAfter` in `people.dart`).
typedef AccountSessionsEnded = ({UuidValue account, DateTime endedBefore});

/// Ends [account]'s sessions on this server (the register) but
/// [keepSession], and keeps a notice for every member of the instance, in
/// [transaction]; the moment the sessions created before ended, which the
/// members are told and a session issued for the change is made after
/// (`issueSessionAfter`). Call [announceSessionsEnded] once the
/// transaction holds.
Future<DateTime> endSessionsEverywhere(
  Session session,
  UuidValue account, {
  UuidValue? keepSession,
  required Transaction transaction,
}) async {
  final endedBefore = clock.now().toUtc();
  // DELETE FROM "serverpod_auth_core_session"
  //   WHERE "authUserId" = $1 AND "id" <> $2 (every one without $2)
  await ServerSideSession.db.deleteWhere(
    session,
    where: (t) => keepSession == null
        ? t.authUserId.equals(account)
        : t.authUserId.equals(account) & t.id.notEquals(keepSession),
    transaction: transaction,
  );
  final members = switch (HalkyonBase.maybeOf(session.serverpod)?.accounts) {
    HoldsRegister(:final members) => members,
    _ => const <Uri>[],
  };
  for (final member in members) {
    // SELECT * FROM "sessions_ended_notice"
    //   WHERE "account" = $1 AND "member" = $2
    final kept = await SessionsEndedNotice.db.findFirstRow(
      session,
      where: (t) => t.account.equals(account) & t.member.equals('$member'),
      transaction: transaction,
    );
    final notice = SessionsEndedNotice(
      id: kept?.id,
      account: account,
      member: '$member',
      endedBefore: endedBefore,
      keepSession: keepSession,
      attempts: 0,
    );
    // UPDATE "sessions_ended_notice" SET … WHERE "id" = $1 (the later
    // moment replaces an earlier one), or
    // INSERT INTO "sessions_ended_notice" (…) VALUES (…)
    await (kept == null
        ? SessionsEndedNotice.db.insertRow(
            session,
            notice,
            transaction: transaction,
          )
        : SessionsEndedNotice.db.updateRow(
            session,
            notice,
            transaction: transaction,
          ));
  }
  return endedBefore;
}

/// What follows [endSessionsEverywhere] once its transaction holds: the
/// account's devices here learn that their sessions ended, and the members
/// are told, in the background (the full reading's L5: told inside the
/// request, a member out of reach held a change of password up for its
/// timeout, and the other notices waiting for minutes), this account's
/// notices first; those not confirmed are told again hourly
/// ([deliverSessionNotices], with the pruning).
Future<void> announceSessionsEnded(Session session, UuidValue account) async {
  await session.messages.authenticationRevoked(
    account.uuid,
    RevokedAuthenticationUser(),
  );
  final delivery = _deliverInBackground(session.serverpod, account);
  _deliveries.add(delivery);
  unawaited(delivery.whenComplete(() => _deliveries.remove(delivery)));
}

/// The deliveries [announceSessionsEnded] began, until they end.
final _deliveries = <Future<void>>{};

/// Tells the members of [account]'s ended sessions, on a session of its
/// own: the request's may close first. It logs, so a failure is written
/// (persisting session logs stays off everywhere, `config/`).
Future<void> _deliverInBackground(Serverpod pod, UuidValue account) async {
  final session = await pod.createSession();
  try {
    await deliverSessionNotices(session, account: account);
  } on Object catch (error) {
    // Its type only: what a member answered tells nobody here more.
    session.log(
      'Telling members of ended sessions failed: ${error.runtimeType}',
      level: LogLevel.warning,
    );
  } finally {
    await session.close();
  }
}

/// Waits for the deliveries [announceSessionsEnded] began: tests do.
@visibleForTesting
Future<void> sessionNoticesDelivered() => Future.wait([..._deliveries]);

/// Tells the members the sessions ended that they haven't confirmed yet, and
/// returns how many confirmed; the others stay, counted, for the next time
/// (the register's hourly pruning, and after each change [account]'s alone,
/// in the background), those tried least first, 500 at a time. Notices to a
/// member the operator no longer names are dropped.
Future<int> deliverSessionNotices(
  Session session, {
  DateTime? now,
  UuidValue? account,
}) async {
  final members = switch (HalkyonBase.maybeOf(session.serverpod)?.accounts) {
    HoldsRegister(:final members) => {for (final member in members) '$member'},
    _ => const <String>{},
  };
  // DELETE FROM "sessions_ended_notice" WHERE "member" <> ALL($1)
  await SessionsEndedNotice.db.deleteWhere(
    session,
    where: (t) => t.member.notInSet(members),
  );
  final notifier = MemberNotifier.of(session.serverpod);
  // SELECT … FROM "sessions_ended_notice" [WHERE "account" = $1]
  //   ORDER BY "attempts", "id" LIMIT 500
  final notices = await SessionsEndedNotice.db.find(
    session,
    where: account == null ? null : (t) => t.account.equals(account),
    orderByList: (t) => [t.attempts.asc(), t.id.asc()],
    limit: 500,
  );
  var confirmed = 0;
  for (final notice in notices) {
    if (await notifier.sessionsEnded(
      Uri.parse(notice.member),
      notice.account,
      endedBefore: notice.endedBefore,
      keepSession: notice.keepSession,
    )) {
      // DELETE FROM "sessions_ended_notice" WHERE "id" = $1 AND
      //   "endedBefore" = $2 (a later notice kept meanwhile stays)
      await SessionsEndedNotice.db.deleteWhere(
        session,
        where: (t) =>
            t.id.equals(notice.id) & t.endedBefore.equals(notice.endedBefore),
      );
      confirmed++;
    } else {
      // UPDATE "sessions_ended_notice" SET "attempts" = $1,
      //   "lastAttemptAt" = $2 WHERE "id" = $3
      await SessionsEndedNotice.db.updateWhere(
        session,
        columnValues: (t) => [
          t.attempts(notice.attempts + 1),
          t.lastAttemptAt((now ?? clock.now()).toUtc()),
        ],
        where: (t) => t.id.equals(notice.id),
      );
    }
  }
  return confirmed;
}

/// Ends here [account]'s sessions created before [endedBefore] but those of
/// [keepSessions], as the register told this member, and tells their
/// devices; how many ended.
Future<int> endSessionsHere(
  Session session,
  UuidValue account, {
  required DateTime endedBefore,
  Set<UuidValue> keepSessions = const {},
}) async {
  // DELETE FROM "serverpod_auth_core_session" WHERE "authUserId" = $1
  //   AND "createdAt" < $2 AND "id" <> ALL($3) (without $3 where none is
  //   kept)
  final ended = await ServerSideSession.db.deleteWhere(
    session,
    where: (t) {
      final before =
          t.authUserId.equals(account) & (t.createdAt < endedBefore.toUtc());
      return keepSessions.isEmpty
          ? before
          : before & t.id.notInSet(keepSessions);
    },
  );
  if (ended.isNotEmpty) {
    await session.messages.authenticationRevoked(
      account.uuid,
      RevokedAuthenticationUser(),
    );
  }
  return ended.length;
}

/// The sessions made here after the register ended an account's sessions
/// (`issueSessionAfter`), by the account and the register's moment, so the
/// register's notice of that moment keeps them (the short reading's M2):
/// taken by this server's clock, the notice's moment is later by its way
/// here, which may take longer than the reset's answer took to come back
/// and the session to be made, and would end the very session the reset
/// signed in. Kept in memory for [_madeAfterKeptFor], at most
/// [_madeAfterKeptAtMost] (the oldest go first): notices go out at once and
/// hourly until confirmed, and a member restarted meanwhile ends that
/// session as before, its device signing in again.
final _madeAfter = <String, ({UuidValue session, DateTime madeAt})>{};

/// How long [_madeAfter] keeps a session.
const _madeAfterKeptFor = Duration(days: 1);

/// How many sessions [_madeAfter] keeps at most.
const _madeAfterKeptAtMost = 10000;

String _madeAfterKey(UuidValue account, DateTime endedBefore) =>
    '${account.uuid}|${endedBefore.toUtc().microsecondsSinceEpoch}';

/// Remembers that [sessionId] was made here for [account] after the
/// register ended its sessions at [endedBefore] (by the register's clock).
void rememberSessionMadeAfter(
  UuidValue account,
  DateTime endedBefore,
  UuidValue sessionId,
) {
  final now = clock.now().toUtc();
  _madeAfter.removeWhere(
    (_, made) => !made.madeAt.add(_madeAfterKeptFor).isAfter(now),
  );
  while (_madeAfter.length >= _madeAfterKeptAtMost) {
    _madeAfter.remove(_madeAfter.keys.first);
  }
  _madeAfter[_madeAfterKey(account, endedBefore)] = (
    session: sessionId,
    madeAt: now,
  );
}

/// The session made here for [account] after the register ended its
/// sessions at [endedBefore] ([rememberSessionMadeAfter]), if remembered.
UuidValue? sessionMadeAfter(UuidValue account, DateTime endedBefore) =>
    _madeAfter[_madeAfterKey(account, endedBefore)]?.session;
