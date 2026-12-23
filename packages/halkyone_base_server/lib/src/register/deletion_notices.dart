import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:halkyone_base_server/src/register/accounts_mode.dart';
import 'package:http/http.dart' as http;
import 'package:serverpod/serverpod.dart';

/// The path on a member's web server where the register says an account is
/// gone (ADR 0016).
const accountGonePath = '/halkyon-base/member/account-gone';

/// The path on a member's web server where the register says an account's
/// sessions ended (ADR 0017: its password changed, or was reset).
const sessionsEndedPath = '/halkyon-base/member/sessions-ended';

/// Tells the members of an instance that an account is gone, so each deletes
/// that person's data too, or that its sessions ended, so each ends them
/// there too. Tests put their own ([use]).
abstract interface class MemberNotifier {
  /// How [pod] tells its members: over HTTP with the instance's shared
  /// secret.
  static MemberNotifier of(Serverpod pod) =>
      _ofPod[pod] ?? HttpMemberNotifier(secret: instanceSecretOf(pod));

  /// Puts [notifier] in place of the one [pod] uses, or with null the one
  /// over HTTP back: tests do.
  static void use(Serverpod pod, MemberNotifier? notifier) =>
      _ofPod[pod] = notifier;

  static final _ofPod = Expando<MemberNotifier>('Member notifier');

  /// Tells [member] (its web server) that [account] is gone; whether it
  /// confirmed having deleted that person's data.
  Future<bool> accountGone(Uri member, UuidValue account);

  /// Tells [member] that [account]'s sessions created before [endedBefore]
  /// ended, but [keepSession]; whether it confirmed having ended them. Sent
  /// with this server's clock (`sentAt`), so the member takes the moment by
  /// its own (the reading of the fixes' C1).
  Future<bool> sessionsEnded(
    Uri member,
    UuidValue account, {
    required DateTime endedBefore,
    UuidValue? keepSession,
  });
}

/// [MemberNotifier] over HTTP: a POST to the member's [accountGonePath] with
/// the account, the instance's [secret] as the bearer token; none without a
/// secret.
final class HttpMemberNotifier implements MemberNotifier {
  HttpMemberNotifier({required this.secret, this.client});

  /// The instance's shared secret; null: nobody is told.
  final String? secret;

  /// What the requests go through; a new one each time without.
  final http.Client? client;

  @override
  Future<bool> accountGone(Uri member, UuidValue account) =>
      _tell(member, accountGonePath, {'account': account.uuid});

  @override
  Future<bool> sessionsEnded(
    Uri member,
    UuidValue account, {
    required DateTime endedBefore,
    UuidValue? keepSession,
  }) => _tell(member, sessionsEndedPath, {
    'account': account.uuid,
    'endedBefore': endedBefore.toUtc().toIso8601String(),
    'sentAt': clock.now().toUtc().toIso8601String(),
    'keepSession': keepSession?.uuid,
  });

  /// POSTs [body] to [member]'s [path]; whether it answered 200.
  Future<bool> _tell(
    Uri member,
    String path,
    Map<String, Object?> body,
  ) async {
    final secret = this.secret;
    if (secret == null) {
      return false;
    }
    final client = this.client ?? http.Client();
    try {
      final response = await client
          .post(
            member.resolve(path),
            headers: {
              'authorization': 'Bearer $secret',
              'content-type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 10));
      return response.statusCode == 200;
    } on Object {
      return false;
    } finally {
      if (this.client == null) {
        client.close();
      }
    }
  }
}

/// Keeps a notice for each of [members] that [account] is gone, in
/// [transaction] (the deletion's): told at once once it holds, and again
/// hourly until each member confirmed ([deliverDeletionNotices]).
Future<void> keepDeletionNotices(
  Session session,
  UuidValue account,
  List<Uri> members, {
  required Transaction transaction,
}) async {
  final now = clock.now().toUtc();
  for (final member in members) {
    // INSERT INTO "account_deletion_notice" ("account", "member",
    //   "createdAt", "attempts") VALUES ($1, $2, $3, 0)
    //   (a notice already kept for the pair stays as it is)
    final kept = await AccountDeletionNotice.db.findFirstRow(
      session,
      where: (t) => t.account.equals(account) & t.member.equals('$member'),
      transaction: transaction,
    );
    if (kept == null) {
      await AccountDeletionNotice.db.insertRow(
        session,
        AccountDeletionNotice(
          account: account,
          member: '$member',
          createdAt: now,
          attempts: 0,
        ),
        transaction: transaction,
      );
    }
  }
}

/// Tells the members the accounts gone that they haven't confirmed yet, and
/// returns how many confirmed: the notices of those that did go, the others
/// stay, counted, for the next time (the register's hourly pruning, and at
/// once after each deletion), those tried least first, 500 at a time.
/// Notices to a member the operator no longer names (`INSTANCE_MEMBERS`) are
/// dropped: its own pruning finds whom the register no longer knows
/// (`forgetPeopleTheRegisterForgot`).
Future<int> deliverDeletionNotices(Session session, {DateTime? now}) async {
  final members = switch (HalkyonBase.maybeOf(session.serverpod)?.accounts) {
    HoldsRegister(:final members) => {for (final member in members) '$member'},
    _ => const <String>{},
  };
  // DELETE FROM "account_deletion_notice" WHERE "member" <> ALL($1)
  await AccountDeletionNotice.db.deleteWhere(
    session,
    where: (t) => t.member.notInSet(members),
  );
  final notifier = MemberNotifier.of(session.serverpod);
  // SELECT … FROM "account_deletion_notice"
  //   ORDER BY "attempts", "id" LIMIT 500
  final notices = await AccountDeletionNotice.db.find(
    session,
    orderByList: (t) => [t.attempts.asc(), t.id.asc()],
    limit: 500,
  );
  var confirmed = 0;
  for (final notice in notices) {
    final member = Uri.parse(notice.member);
    if (await notifier.accountGone(member, notice.account)) {
      // DELETE FROM "account_deletion_notice" WHERE "id" = $1
      await AccountDeletionNotice.db.deleteRow(session, notice);
      confirmed++;
    } else {
      // UPDATE "account_deletion_notice" SET "attempts" = $1,
      //   "lastAttemptAt" = $2 WHERE "id" = $3
      await AccountDeletionNotice.db.updateRow(
        session,
        notice.copyWith(
          attempts: notice.attempts + 1,
          lastAttemptAt: (now ?? clock.now()).toUtc(),
        ),
      );
    }
  }
  return confirmed;
}
