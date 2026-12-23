import 'dart:math';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/src/admission/admission.dart';
import 'package:halkyone_base_server/src/auth/account.dart';
import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/register/sessions_ended.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

// What an instance's operators do (Halkyon's ADR 0021, D21 and D22),
// on the register: approve or refuse the accounts that wait, suspend
// accounts, and name other operators. Refusals are
// `OperatorRefusedException`s; nothing changes then.

/// At most this many accounts found or listed at once
/// ([accountsStartingWith], [waitingAccounts]): a page of the operator's
/// screens (D62).
const maxAccountsFound = 50;

/// The key of the lock that changes of who operates take, so that two
/// operators taking each other's role back at once never leave none
/// (`pg_advisory_xact_lock`).
const _operatorsLock = 0x68616c6b0002;

Never _refused(OperatorRefusal reason) =>
    throw OperatorRefusedException(reason: reason);

/// The accounts that wait, new or suspended, the longest waiting first,
/// [maxAccountsFound] from [offset] on.
Future<List<AccountOverview>> waitingAccounts(
  Session session, {
  required int offset,
}) async {
  // SELECT … FROM "waiting_account" ORDER BY "since", "id"
  //   LIMIT 50 OFFSET $1
  final waiting = await WaitingAccount.db.find(
    session,
    orderByList: (t) => [t.since.asc(), t.id.asc()],
    limit: maxAccountsFound,
    offset: max(offset, 0),
  );
  return await _overviewsOf(session, [
    for (final row in waiting) row.authUserId,
  ]);
}

/// How many wait, operate and have an account: the rows of the operator's
/// screen (D62).
Future<OperatorCounts> operatorCounts(Session session) async => OperatorCounts(
  waiting: await waitingCount(session),
  operators: (await _operatorIds(session)).length,
  // SELECT count(*) FROM "serverpod_auth_core_user"
  accounts: await AuthUser.db.count(session),
);

/// How many accounts wait, new or suspended: the badge on an operator's
/// Settings (D34).
Future<int> waitingCount(Session session) =>
    // SELECT count(*) FROM "waiting_account"
    WaitingAccount.db.count(session);

/// Approves [account], new or suspended: it signs in once more, as its wait
/// screen then says. Refused ([OperatorRefusal.notFound]) for an account
/// that doesn't wait.
Future<void> approveAccount(Session session, UuidValue account) async {
  // DELETE FROM "waiting_account" WHERE "authUserId" = $1
  final approved = await WaitingAccount.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(account),
  );
  if (approved.isEmpty) {
    _refused(OperatorRefusal.notFound);
  }
}

/// Refuses [account], new and waiting: it is deleted with all it has, and
/// its person may sign up again (D26). Refused ([OperatorRefusal.notFound])
/// for any other account: deleting one stays its owner's act (D22).
Future<void> refuseAccount(Session session, UuidValue account) async {
  // SELECT … FROM "waiting_account" WHERE "authUserId" = $1
  final waiting = await WaitingAccount.db.findFirstRow(
    session,
    where: (t) => t.authUserId.equals(account),
  );
  if (waiting == null || waiting.suspendedAt != null) {
    _refused(OperatorRefusal.notFound);
  }
  await deletePerson(session, account);
}

/// The accounts whose handle starts with [start], whatever its case, by
/// handle, [maxAccountsFound] from [offset] on: accounts without a handle
/// aren't found.
Future<List<AccountOverview>> accountsStartingWith(
  Session session,
  String start, {
  required int offset,
}) async {
  final key = start.trim().toLowerCase();
  if (!RegExp(r'^[a-z0-9_]*$').hasMatch(key)) {
    return const [];
  }
  // SELECT "authUserId" FROM "public_profile" WHERE "handleKey" LIKE $1
  //   ORDER BY "handleKey" LIMIT 50 OFFSET $2 ($1 the start, `_` taken as
  //   itself)
  final profiles = await PublicProfile.db.find(
    session,
    where: (t) => t.handleKey.like('${key.replaceAll('_', r'\_')}%'),
    orderBy: (t) => t.handleKey,
    limit: maxAccountsFound,
    offset: max(offset, 0),
  );
  return await _overviewsOf(session, [
    for (final profile in profiles) profile.authUserId,
  ]);
}

/// Suspends [account] (D22): every session of it ends on every service,
/// and it waits until an operator approves it anew, its data kept, with a
/// matching code of its own. Refused for an operator
/// ([OperatorRefusal.isOperator]), whose role is taken back first, and for
/// an account unknown or waiting already ([OperatorRefusal.notFound]).
Future<void> suspendAccount(Session session, UuidValue account) async {
  await session.db.transaction((transaction) async {
    // SELECT … FROM "serverpod_auth_core_user" WHERE "id" = $1
    final person = await AuthUser.db.findById(
      session,
      account,
      transaction: transaction,
    );
    if (person == null) {
      _refused(OperatorRefusal.notFound);
    }
    if (person.scopeNames.contains(instanceOperator.name)) {
      _refused(OperatorRefusal.isOperator);
    }
    // SELECT count(*) FROM "waiting_account" WHERE "authUserId" = $1
    if (await WaitingAccount.db.count(
          session,
          where: (t) => t.authUserId.equals(account),
          transaction: transaction,
        ) >
        0) {
      _refused(OperatorRefusal.notFound);
    }
    final now = clock.now().toUtc();
    // INSERT INTO "waiting_account" ("authUserId", "since", "words",
    //   "suspendedAt") VALUES ($1, $2, $3, $2)
    await WaitingAccount.db.insertRow(
      session,
      WaitingAccount(
        authUserId: account,
        since: now,
        words: newMatchingWords().join(' '),
        suspendedAt: now,
      ),
      transaction: transaction,
    );
    await endSessionsEverywhere(session, account, transaction: transaction);
  });
  await announceSessionsEnded(session, account);
}

/// The instance's operators, by handle.
Future<List<AccountOverview>> operatorAccounts(Session session) async {
  final operators = await _operatorIds(session);
  // A list of its own: none is a constant one, which can't be sorted.
  final overviews = [...await _overviewsOf(session, operators)];
  return overviews..sort(
    (a, b) => (a.handle?.toLowerCase() ?? '').compareTo(
      b.handle?.toLowerCase() ?? '',
    ),
  );
}

/// Names the account with [handle], whatever its case, an operator, on the
/// account and its sessions, approving it should it wait (an operator never
/// waits, D32). Refused ([OperatorRefusal.notFound]) for a handle nobody has.
Future<void> nameOperator(Session session, String handle) async {
  // SELECT "authUserId" FROM "public_profile" WHERE "handleKey" = $1
  final profile = await PublicProfile.db.findFirstRow(
    session,
    where: (t) => t.handleKey.equals(handle.trim().toLowerCase()),
  );
  if (profile == null) {
    _refused(OperatorRefusal.notFound);
  }
  await nameOperatorAccount(session, profile.authUserId);
}

/// Names [account] an operator, on the account and its sessions, approving
/// it should it wait (an operator never waits, D32); true where it waited.
/// Refused for an agent ([OperatorRefusal.isAgent]); the operator's handle
/// ([nameOperator]) and the host's `instance operator` (ADR 0057, D4) find
/// the account.
Future<bool> nameOperatorAccount(Session session, UuidValue account) async {
  // An agent operates nothing (Halkyon's ADR 0044, D45).
  // SELECT count(*) FROM "agent_account" WHERE "agentId" = $1
  if (await AgentAccount.db.count(
        session,
        where: (t) => t.agentId.equals(account),
      ) >
      0) {
    _refused(OperatorRefusal.isAgent);
  }
  return await session.db.transaction((transaction) async {
    await _lockOperators(session, transaction);
    await _setOperator(
      session,
      account,
      operates: true,
      transaction: transaction,
    );
    // DELETE FROM "waiting_account" WHERE "authUserId" = $1
    final approved = await WaitingAccount.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(account),
      transaction: transaction,
    );
    return approved.isNotEmpty;
  });
}

/// Takes the operator's role back from [account], on the account and its
/// sessions (D21). Refused for an account that isn't an operator
/// ([OperatorRefusal.notFound]) and for the last one
/// ([OperatorRefusal.lastOperator]).
Future<void> takeBackOperator(Session session, UuidValue account) =>
    session.db.transaction((transaction) async {
      await _lockOperators(session, transaction);
      final operators = await _operatorIds(session, transaction: transaction);
      if (!operators.contains(account)) {
        _refused(OperatorRefusal.notFound);
      }
      if (operators.length == 1) {
        _refused(OperatorRefusal.lastOperator);
      }
      await _setOperator(
        session,
        account,
        operates: false,
        transaction: transaction,
      );
    });

Future<void> _lockOperators(Session session, Transaction transaction) =>
    session.db.unsafeExecute(
      'SELECT pg_advisory_xact_lock($_operatorsLock)',
      transaction: transaction,
    );

/// The accounts with the operator's scope.
Future<List<UuidValue>> _operatorIds(
  Session session, {
  Transaction? transaction,
}) async {
  // "scopeNames" holds the account's scopes as a JSON array of names.
  final rows = await session.db.unsafeQuery(
    'SELECT u."id" FROM "serverpod_auth_core_user" u '
    'WHERE EXISTS (SELECT 1 FROM json_array_elements_text(u."scopeNames") '
    'AS scope WHERE scope = @operator)',
    parameters: QueryParameters.named({'operator': instanceOperator.name}),
    transaction: transaction,
  );
  return [
    for (final row in rows) UuidValue.withValidation(row.first.toString()),
  ];
}

/// Gives [account] the operator's scope, or with [operates] false takes it
/// back, on the account and on every session of it, as scopes are copied
/// onto sessions.
Future<void> _setOperator(
  Session session,
  UuidValue account, {
  required bool operates,
  required Transaction transaction,
}) async {
  final authUsers = AuthServices.instance.authUsers;
  final person = await authUsers.get(
    session,
    authUserId: account,
    transaction: transaction,
  );
  Set<String> changed(Set<String> scopes) => {
    for (final scope in scopes)
      if (scope != instanceOperator.name) scope,
    if (operates) instanceOperator.name!,
  };
  await authUsers.update(
    session,
    authUserId: account,
    scopes: changed(person.scopeNames).map(Scope.new).toSet(),
    transaction: transaction,
  );
  // UPDATE "serverpod_auth_core_session" SET "scopeNames" = …
  //   WHERE "id" = $1   (one row per session of the account)
  final sessions = await ServerSideSession.db.find(
    session,
    where: (t) => t.authUserId.equals(account),
    transaction: transaction,
  );
  await ServerSideSession.db.update(
    session,
    [
      for (final serverSideSession in sessions)
        serverSideSession.copyWith(
          scopeNames: changed(serverSideSession.scopeNames),
        ),
    ],
    columns: (t) => [t.scopeNames],
    transaction: transaction,
  );
}

/// [accounts] as an operator sees them, in their order; those gone left
/// out.
Future<List<AccountOverview>> _overviewsOf(
  Session session,
  List<UuidValue> accounts,
) async {
  if (accounts.isEmpty) {
    return const [];
  }
  final ids = accounts.toSet();
  // SELECT … FROM "serverpod_auth_core_user" WHERE "id" = ANY($1)
  final people = {
    for (final person in await AuthUser.db.find(
      session,
      where: (t) => t.id.inSet(ids),
    ))
      person.id!: person,
  };
  // SELECT … FROM "public_profile" WHERE "authUserId" = ANY($1)
  final handles = {
    for (final profile in await PublicProfile.db.find(
      session,
      where: (t) => t.authUserId.inSet(ids),
    ))
      profile.authUserId: profile.handle,
  };
  // SELECT … FROM "waiting_account" WHERE "authUserId" = ANY($1)
  final waiting = {
    for (final row in await WaitingAccount.db.find(
      session,
      where: (t) => t.authUserId.inSet(ids),
    ))
      row.authUserId: row,
  };
  return [
    for (final account in accounts)
      if (people[account] case final person?)
        AccountOverview(
          account: account,
          handle: handles[account],
          since: person.createdAt,
          isOperator: person.scopeNames.contains(instanceOperator.name),
          waitingSince: waiting[account]?.since,
          words: waiting[account]?.words.split(' '),
          suspended: waiting[account]?.suspendedAt != null,
        ),
  ];
}
