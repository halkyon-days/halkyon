import 'package:halkyone_app/src/agent/data/agent_gateway.dart';
import 'package:halkyone_app/src/agent/model/agent.dart';
import 'package:halkyone_app/src/handle/data/handle_refusals.dart';
import 'package:halkyone_app/src/handle/model/handle_problem.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:serverpod_client/serverpod_client.dart';

/// [AgentGateway] on the module's endpoints of an app's client ([_base],
/// `client.modules.base`), as the device's person.
class ServerpodAgentGateway(final protocol.Caller _base)
    implements AgentGateway {
  @override
  Future<bool> offered() =>
      _call(() async => (await _base.instance.basics()).agents);

  @override
  Future<List<Agent>> mine() =>
      _call(() async => [...(await _base.agents.mine()).map(_of)]);

  @override
  Future<MadeAgent> create({
    required String name,
    required String handle,
  }) => _call(
    () async => _made(await _base.agents.create(name: name, handle: handle)),
  );

  @override
  Future<MadeAgent> newToken(String agent) => _call(
    () async => _made(await _base.agents.newToken(agent: _idOf(agent))),
  );

  @override
  Future<void> revoke(String agent) =>
      _call(() => _base.agents.revoke(agent: _idOf(agent)));

  @override
  Future<void> delete(String agent) =>
      _call(() => _base.agents.delete(agent: _idOf(agent)));

  static MadeAgent _made(protocol.AgentMade made) =>
      MadeAgent(agent: _of(made.agent), token: made.token);

  static Agent _of(protocol.AgentInfo agent) => Agent(
    id: agent.id.uuid,
    name: agent.name,
    handle: agent.handle,
    createdAt: agent.createdAt,
    lastUsedAt: agent.lastUsedAt,
    hasToken: agent.hasToken,
    hasKeys: agent.hasKeys,
  );

  static UuidValue _idOf(String agent) {
    try {
      return UuidValue.withValidation(agent);
    } on FormatException {
      throw const AgentFailed(AgentProblem.notFound);
    }
  }
}

/// [call], its refusals as [AgentFailed]s.
Future<T> _call<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on protocol.AgentRefusedException catch (refusal) {
    throw AgentFailed(switch (refusal.reason) {
      protocol.AgentRefusal.agentsOff => AgentProblem.agentsOff,
      protocol.AgentRefusal.tooMany => AgentProblem.tooMany,
      protocol.AgentRefusal.noSuchAgent => AgentProblem.notFound,
      // None but an agent's or a lapsed token's own: not for the Profile.
      protocol.AgentRefusal.notForAgents ||
      protocol.AgentRefusal.notValid ||
      protocol.AgentRefusal.keysSet ||
      protocol.AgentRefusal.tooManyAttempts => AgentProblem.failed,
    });
  } on protocol.ProfileRefusedException catch (refusal) {
    throw AgentFailed(switch (handleProblemOf(refusal.reason)) {
      HandleProblem.invalid => AgentProblem.handleInvalid,
      HandleProblem.reserved => AgentProblem.handleReserved,
      HandleProblem.taken => AgentProblem.handleTaken,
      HandleProblem.tooManyChecks => AgentProblem.tooManyHandleChecks,
      // A name too long is the only other an agent's profile meets.
      null => AgentProblem.nameTooLong,
    });
  } on Exception {
    // No connection, the instance's own error, a timeout.
    throw const AgentFailed(AgentProblem.failed);
  }
}
