import 'dart:typed_data';

import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:halkyone_base_server/src/common/network.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// A person's agents (Halkyon's ADR 0044, D6, D12, D45), made and taken
/// back from their Profile, and an agent's own keys. Everything goes
/// through the register, which keeps agents.
class AgentsEndpoint extends Endpoint {
  @override
  Set<Scope> get requiredScopes => {identified};

  /// Makes an agent called [name] with [handle], with you its owner; its
  /// token is in the answer alone (D45). Refused where the operator
  /// switched agents off (`AgentRefusal.agentsOff`), past 5 agents
  /// (`tooMany`), to an agent (`notForAgents`), and for a handle or name a
  /// profile couldn't have (`ProfileRefusedException`); counts as an
  /// answer about a handle.
  Future<AgentMade> create(
    Session session, {
    required String name,
    required String handle,
  }) => _register(session).createAgent(
    session,
    owner: _person(session),
    name: name,
    handle: handle.trim(),
    network: networkOf(session),
  );

  /// Your agents, the first made first.
  Future<List<AgentInfo>> mine(Session session) =>
      _register(session).agentsOf(session, _person(session));

  /// A new token for your agent [agent], in the answer alone: the one
  /// before ends, and the agent's sessions with it. Refused for an agent
  /// not yours (`noSuchAgent`).
  Future<AgentMade> newToken(Session session, {required UuidValue agent}) =>
      _register(
        session,
      ).newAgentToken(session, owner: _person(session), agent: agent);

  /// Takes your agent [agent]'s token back: it signs in no more, and its
  /// sessions end. Refused for an agent not yours (`noSuchAgent`).
  Future<void> revoke(Session session, {required UuidValue agent}) => _register(
    session,
  ).revokeAgentToken(session, owner: _person(session), agent: agent);

  /// Deletes your agent [agent], as an account is deleted. Refused for an
  /// agent not yours (`noSuchAgent`).
  Future<void> delete(Session session, {required UuidValue agent}) => _register(
    session,
  ).deleteAgent(session, owner: _person(session), agent: agent);

  /// Sets your public keys, as an agent, once (D6): what members seal
  /// shared keys to, pinning them on first sight. Refused for a person
  /// (`notForAgents`) and once set (`keysSet`).
  Future<void> setKeys(
    Session session, {
    required ByteData encryption,
    required ByteData signing,
  }) async {
    final caller = session.authenticated!;
    if (!caller.scopes.contains(agentScope)) {
      throw AgentRefusedException(reason: AgentRefusal.notForAgents);
    }
    await _register(session).setAgentKeys(
      session,
      agent: caller.authUserId,
      encryption: encryption,
      signing: signing,
    );
  }

  /// The person calling; refused for an agent, which makes no agents.
  UuidValue _person(Session session) {
    final caller = session.authenticated!;
    if (caller.scopes.contains(agentScope)) {
      throw AgentRefusedException(reason: AgentRefusal.notForAgents);
    }
    return caller.authUserId;
  }

  AccountRegister _register(Session session) =>
      AccountRegister.of(session.serverpod);
}
