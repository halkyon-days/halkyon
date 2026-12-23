import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:halkyone_base_server/src/agent/agents_config.dart';
import 'package:halkyone_base_server/src/auth/account.dart';
import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/profile/first_handle.dart';
import 'package:halkyone_base_server/src/profile/profile_rules.dart';
import 'package:halkyone_base_server/src/register/people.dart';
import 'package:halkyone_base_server/src/register/sessions_ended.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

// Agents as the register keeps them (Halkyon's ADR 0044, D6, D12, D43,
// D45): what `LocalRegister` answers, and a member asks it for.

/// How many agents one person may have.
const maxAgentsPerPerson = 5;

/// How long a token stays valid after it was last used (D12), or made.
const agentTokenLapsesAfter = Duration(days: 90);

/// How long a session an agent signed in for lasts: it signs in at each
/// start, so a stolen session is good for a day at most.
const agentSessionLifetime = Duration(days: 1);

/// What a token begins with, so that it is recognised as one, by people and
/// by secret scanners alike.
const agentTokenPrefix = 'hkagent_';

/// The method an agent's sessions are made by, as Serverpod names it.
const agentSignInMethod = 'agent';

/// How many times one network (IP address) signs an agent in within an
/// hour. A token has 256 random bits, so nobody guesses one: this only
/// keeps a flood of sign-ins off the database.
final _signInsPerNetwork = DatabaseRateLimiter(
  RateLimiterConfig(
    domain: 'agent_sign_in',
    source: 'per_network',
    maxAttempts: 60,
    timeframe: const Duration(hours: 1),
  ),
);

Never _refused(AgentRefusal reason) =>
    throw AgentRefusedException(reason: reason);

/// A new token: [agentTokenPrefix] and 32 random bytes, base64url.
String _newToken() {
  final random = Random.secure();
  return agentTokenPrefix +
      base64Url
          .encode([for (var i = 0; i < 32; i++) random.nextInt(256)])
          .replaceAll('=', '');
}

/// What the register keeps of [token]: SHA-256, in hex. The token is random
/// enough that no pepper is needed.
String _hashOf(String token) => sha256.convert(utf8.encode(token)).toString();

/// Whether [token], last used or made as it says, has lapsed at [now].
bool _lapsed(AgentToken token, DateTime now) =>
    !(token.lastUsedAt ?? token.createdAt)
        .add(agentTokenLapsesAfter)
        .isAfter(now);

/// Makes an agent of [owner] called [name] with [handle] (D45), and its
/// token, which the answer alone holds. Refused where the operator
/// switched agents off, for an agent, past [maxAgentsPerPerson], and for a
/// handle or name a profile couldn't have (`ProfileRefusedException`); an
/// answer about a handle counts as one (`countHandleCheck`, from
/// [network]).
Future<AgentMade> createAgent(
  Session session, {
  required UuidValue owner,
  required String name,
  required String handle,
  required String network,
}) async {
  if (!agentsOfferedOn(session.serverpod)) {
    _refused(AgentRefusal.agentsOff);
  }
  final displayName = name.trim().isEmpty ? handle : name.trim();
  if (profileRefusal(
        handle: handle,
        displayName: displayName,
        bio: '',
        links: const [],
      )
      case final reason?) {
    throw ProfileRefusedException(reason: reason);
  }
  await _refuseAgentOwner(session, owner);
  await _refuseTooMany(session, owner);
  if (await refusalOfNewHandle(
        session,
        handle,
        asker: owner.uuid,
        network: network,
      )
      case final reason?) {
    throw ProfileRefusedException(reason: reason);
  }
  final token = _newToken();
  final agent = const Uuid().v7obj();
  final now = clock.now().toUtc();
  await session.db.transaction((transaction) async {
    // The owner's row, locked, so that two agents made at once count each
    // other.
    // SELECT … FROM "serverpod_auth_core_user" WHERE "id" = $1 FOR UPDATE
    await AuthUser.db.findById(
      session,
      owner,
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    await _refuseTooMany(session, owner, transaction: transaction);
    await ensurePerson(
      session,
      agent,
      scopes: {identified, agentScope},
      transaction: transaction,
    );
    // Its profile is public from the start, under the name its owner gave
    // it: members see whom they invite.
    // INSERT INTO "public_profile" (…) VALUES (…)
    await PublicProfile.db.insertRow(
      session,
      PublicProfile(
        authUserId: agent,
        handle: handle,
        handleKey: handle.toLowerCase(),
        displayName: displayName,
        bio: '',
        links: const [],
        verifiedLinks: const [],
        updatedAt: now,
      ),
      transaction: transaction,
    );
    // INSERT INTO "agent_account" (…) VALUES (…)
    await AgentAccount.db.insertRow(
      session,
      AgentAccount(
        agentId: agent,
        ownerId: owner,
        name: displayName,
        createdAt: now,
      ),
      transaction: transaction,
    );
    // INSERT INTO "agent_token" (…) VALUES (…)
    await AgentToken.db.insertRow(
      session,
      AgentToken(agentId: agent, tokenHash: _hashOf(token), createdAt: now),
      transaction: transaction,
    );
  });
  return AgentMade(agent: await _infoOf(session, owner, agent), token: token);
}

/// Refuses [person] where they are an agent: agents make none.
Future<void> _refuseAgentOwner(Session session, UuidValue person) async {
  // SELECT count(*) FROM "agent_account" WHERE "agentId" = $1
  if (await AgentAccount.db.count(
        session,
        where: (t) => t.agentId.equals(person),
      ) >
      0) {
    _refused(AgentRefusal.notForAgents);
  }
}

/// Refuses [owner] where they have [maxAgentsPerPerson] agents.
Future<void> _refuseTooMany(
  Session session,
  UuidValue owner, {
  Transaction? transaction,
}) async {
  // SELECT count(*) FROM "agent_account" WHERE "ownerId" = $1
  if (await AgentAccount.db.count(
        session,
        where: (t) => t.ownerId.equals(owner),
        transaction: transaction,
      ) >=
      maxAgentsPerPerson) {
    _refused(AgentRefusal.tooMany);
  }
}

/// [owner]'s agents, the first made first.
Future<List<AgentInfo>> agentsOf(Session session, UuidValue owner) async {
  // SELECT … FROM "agent_account" WHERE "ownerId" = $1
  //   ORDER BY "createdAt", "agentId"
  final rows = await AgentAccount.db.find(
    session,
    where: (t) => t.ownerId.equals(owner),
    orderBy: (t) => t.createdAt,
  );
  return await _infos(session, rows);
}

Future<List<AgentInfo>> _infos(
  Session session,
  List<AgentAccount> rows,
) async {
  if (rows.isEmpty) {
    return const [];
  }
  final ids = <UuidValue>{for (final row in rows) row.agentId};
  // SELECT … FROM "agent_token" WHERE "agentId" = ANY($1)
  final tokens = {
    for (final token in await AgentToken.db.find(
      session,
      where: (t) => t.agentId.inSet(ids),
    ))
      token.agentId: token,
  };
  // SELECT … FROM "public_profile" WHERE "authUserId" = ANY($1)
  final handles = {
    for (final profile in await PublicProfile.db.find(
      session,
      where: (t) => t.authUserId.inSet(ids),
    ))
      profile.authUserId: profile.handle,
  };
  return [
    for (final row in rows)
      AgentInfo(
        id: row.agentId,
        name: row.name,
        handle: handles[row.agentId] ?? '',
        createdAt: row.createdAt,
        lastUsedAt: tokens[row.agentId]?.lastUsedAt,
        hasToken: tokens.containsKey(row.agentId),
        hasKeys: row.encryptionPublicKey != null,
      ),
  ];
}

/// [owner]'s agent [agent]; refused as none where it is no agent of theirs.
Future<AgentAccount> _ownedAgent(
  Session session,
  UuidValue owner,
  UuidValue agent, {
  Transaction? transaction,
}) async =>
    // SELECT … FROM "agent_account" WHERE "agentId" = $1 AND "ownerId" = $2
    await AgentAccount.db.findFirstRow(
      session,
      where: (t) => t.agentId.equals(agent) & t.ownerId.equals(owner),
      transaction: transaction,
    ) ??
    _refused(AgentRefusal.noSuchAgent);

Future<AgentInfo> _infoOf(
  Session session,
  UuidValue owner,
  UuidValue agent,
) async =>
    (await _infos(session, [await _ownedAgent(session, owner, agent)])).single;

/// Gives [owner]'s agent [agent] a new token, which the answer alone holds:
/// the one before ends, with every session of the agent's, here and on the
/// members.
Future<AgentMade> newAgentToken(
  Session session, {
  required UuidValue owner,
  required UuidValue agent,
}) async {
  await _ownedAgent(session, owner, agent);
  final token = _newToken();
  await _endTokenAndSessions(
    session,
    agent,
    then: (transaction) async {
      // INSERT INTO "agent_token" (…) VALUES (…)
      await AgentToken.db.insertRow(
        session,
        AgentToken(
          agentId: agent,
          tokenHash: _hashOf(token),
          createdAt: clock.now().toUtc(),
        ),
        transaction: transaction,
      );
    },
  );
  return AgentMade(agent: await _infoOf(session, owner, agent), token: token);
}

/// Takes [owner]'s agent [agent]'s token back: it signs in no more until
/// it gets a new one, and its sessions end, here and on the members.
Future<void> revokeAgentToken(
  Session session, {
  required UuidValue owner,
  required UuidValue agent,
}) async {
  await _ownedAgent(session, owner, agent);
  await _endTokenAndSessions(session, agent);
}

Future<void> _endTokenAndSessions(
  Session session,
  UuidValue agent, {
  Future<void> Function(Transaction transaction)? then,
}) async {
  await session.db.transaction((transaction) async {
    // DELETE FROM "agent_token" WHERE "agentId" = $1
    await AgentToken.db.deleteWhere(
      session,
      where: (t) => t.agentId.equals(agent),
      transaction: transaction,
    );
    await endSessionsEverywhere(session, agent, transaction: transaction);
    await then?.call(transaction);
  });
  await announceSessionsEnded(session, agent);
}

/// Deletes [owner]'s agent [agent], as an account is deleted.
Future<void> deleteAgent(
  Session session, {
  required UuidValue owner,
  required UuidValue agent,
}) async {
  await _ownedAgent(session, owner, agent);
  await deletePerson(session, agent);
}

/// Deletes [owner]'s agents, as accounts are deleted: before the owner.
Future<void> deleteAgentsOf(Session session, UuidValue owner) async {
  // SELECT … FROM "agent_account" WHERE "ownerId" = $1
  for (final row in await AgentAccount.db.find(
    session,
    where: (t) => t.ownerId.equals(owner),
  )) {
    await deletePerson(session, row.agentId);
  }
}

/// Forgets what the register keeps of [agent] as an agent, as its account
/// goes, in [transaction].
Future<void> forgetAgent(
  Session session,
  UuidValue agent, {
  required Transaction transaction,
}) async {
  // DELETE FROM "agent_token" WHERE "agentId" = $1
  await AgentToken.db.deleteWhere(
    session,
    where: (t) => t.agentId.equals(agent),
    transaction: transaction,
  );
  // DELETE FROM "agent_account" WHERE "agentId" = $1
  await AgentAccount.db.deleteWhere(
    session,
    where: (t) => t.agentId.equals(agent),
    transaction: transaction,
  );
}

/// The agent [token] signs in, its last use stamped now; refused for a
/// token that is none or lapsed, where the operator switched agents off,
/// and past [network]'s sign-ins this hour.
Future<UuidValue> agentWithToken(
  Session session, {
  required String token,
  required String network,
}) async {
  if (!agentsOfferedOn(session.serverpod)) {
    _refused(AgentRefusal.agentsOff);
  }
  if (!await _signInsPerNetwork.tryRecordAttempt(session, key: network)) {
    _refused(AgentRefusal.tooManyAttempts);
  }
  if (!token.startsWith(agentTokenPrefix)) {
    _refused(AgentRefusal.notValid);
  }
  final now = clock.now().toUtc();
  return await session.db.transaction((transaction) async {
    // SELECT … FROM "agent_token" WHERE "tokenHash" = $1 FOR UPDATE
    final row = await AgentToken.db.findFirstRow(
      session,
      where: (t) => t.tokenHash.equals(_hashOf(token)),
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    if (row == null || _lapsed(row, now)) {
      _refused(AgentRefusal.notValid);
    }
    // UPDATE "agent_token" SET "lastUsedAt" = $1 WHERE "id" = $2
    await AgentToken.db.updateRow(
      session,
      row.copyWith(lastUsedAt: now),
      columns: (t) => [t.lastUsedAt],
      transaction: transaction,
    );
    return row.agentId;
  });
}

/// Sets [agent]'s public keys (D6), once; refused for a person, and for an
/// agent whose keys are set. Throws an [ArgumentError] for a key that isn't
/// 32 bytes.
Future<void> setAgentKeys(
  Session session, {
  required UuidValue agent,
  required ByteData encryption,
  required ByteData signing,
}) async {
  if (encryption.lengthInBytes != 32 || signing.lengthInBytes != 32) {
    throw ArgumentError("An agent's public keys are 32 bytes each.");
  }
  await session.db.transaction((transaction) async {
    // SELECT … FROM "agent_account" WHERE "agentId" = $1 FOR UPDATE
    final row =
        await AgentAccount.db.findFirstRow(
          session,
          where: (t) => t.agentId.equals(agent),
          transaction: transaction,
          lockMode: LockMode.forUpdate,
        ) ??
        _refused(AgentRefusal.notForAgents);
    if (row.encryptionPublicKey != null) {
      _refused(AgentRefusal.keysSet);
    }
    // UPDATE "agent_account" SET "encryptionPublicKey" = $1,
    //   "signingPublicKey" = $2 WHERE "id" = $3
    await AgentAccount.db.updateRow(
      session,
      row.copyWith(encryptionPublicKey: encryption, signingPublicKey: signing),
      columns: (t) => [t.encryptionPublicKey, t.signingPublicKey],
      transaction: transaction,
    );
  });
}

/// The public keys of those of [people] that are agents with keys set.
Future<Map<UuidValue, AccountPublicKeys>> agentPublicKeysOf(
  Session session,
  Set<UuidValue> people,
) async {
  if (people.isEmpty) {
    return const {};
  }
  // SELECT … FROM "agent_account" WHERE "agentId" = ANY($1)
  return {
    for (final row in await AgentAccount.db.find(
      session,
      where: (t) => t.agentId.inSet(people),
    ))
      if ((row.encryptionPublicKey, row.signingPublicKey) case (
        final encryption?,
        final signing?,
      ))
        row.agentId: AccountPublicKeys(
          encryption: encryption,
          signing: signing,
        ),
  };
}

/// Those of [people] that are agents, each with its owner.
Future<Map<UuidValue, UuidValue>> agentOwnersOf(
  Session session,
  Set<UuidValue> people,
) async {
  if (people.isEmpty) {
    return const {};
  }
  // SELECT … FROM "agent_account" WHERE "agentId" = ANY($1)
  return {
    for (final row in await AgentAccount.db.find(
      session,
      where: (t) => t.agentId.inSet(people),
    ))
      row.agentId: row.ownerId,
  };
}

/// Forgets the tokens unused for [agentTokenLapsesAfter]; how many. The
/// hourly pruning runs it; their agents stay, for a new token.
Future<int> forgetLapsedAgentTokens(Session session) async {
  final cutoff = clock.now().toUtc().subtract(agentTokenLapsesAfter);
  // DELETE FROM "agent_token" WHERE "lastUsedAt" <= $1
  //   OR ("lastUsedAt" IS NULL AND "createdAt" <= $1)
  final gone = await AgentToken.db.deleteWhere(
    session,
    where: (t) =>
        (t.lastUsedAt <= cutoff) |
        (t.lastUsedAt.equals(null) & (t.createdAt <= cutoff)),
  );
  return gone.length;
}

/// A session for the agent [agent] here (D43), made a person here first
/// where it isn't one, with its scopes, lasting [agentSessionLifetime].
Future<AuthSuccess> issueAgentSession(
  Session session,
  UuidValue agent,
) async {
  final scopes = {identified, agentScope};
  await ensurePerson(session, agent, scopes: scopes);
  final managers = AuthServices.instance.tokenManager;
  final sessions = switch (managers) {
    MultiTokenManager(
      primaryTokenManager: final ServerSideSessionsTokenManager primary,
    ) =>
      primary.serverSideSessions,
    _ => throw StateError('Agents sign in to server-side sessions alone.'),
  };
  return await sessions.createSession(
    session,
    authUserId: agent,
    method: agentSignInMethod,
    scopes: scopes,
    expiresAt: clock.now().toUtc().add(agentSessionLifetime),
  );
}
