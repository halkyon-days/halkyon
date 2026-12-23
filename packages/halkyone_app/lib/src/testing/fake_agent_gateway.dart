import 'package:clock/clock.dart';
import 'package:halkyone_app/src/agent/data/agent_gateway.dart';
import 'package:halkyone_app/src/agent/model/agent.dart';

/// An [AgentGateway] without a server, as the instance keeps agents
/// (Halkyon's ADR 0044, D45): up to [maxAgents], each handle once (the
/// [taken] ones someone else's), tokens `TOKEN-n`.
class FakeAgentGateway() implements AgentGateway {
  /// Whether the operator offers agents.
  bool isOffered = true;

  /// The handles someone else has.
  final taken = <String>{};

  /// The agents, the first made first.
  final agents = <Agent>[];

  /// Thrown by every call while set: no connection.
  bool unreachable = false;

  var _tokens = 0;

  void _reach() {
    if (unreachable) {
      throw const AgentFailed(AgentProblem.failed);
    }
  }

  @override
  Future<bool> offered() async {
    _reach();
    return isOffered;
  }

  @override
  Future<List<Agent>> mine() async {
    _reach();
    return [...agents];
  }

  @override
  Future<MadeAgent> create({
    required String name,
    required String handle,
  }) async {
    _reach();
    if (!isOffered) {
      throw const AgentFailed(AgentProblem.agentsOff);
    }
    if (agents.length >= maxAgents) {
      throw const AgentFailed(AgentProblem.tooMany);
    }
    if (!RegExp(r'^[A-Za-z0-9_]{1,30}$').hasMatch(handle)) {
      throw const AgentFailed(AgentProblem.handleInvalid);
    }
    final key = handle.toLowerCase();
    if (taken.contains(key) ||
        agents.any((agent) => agent.handle.toLowerCase() == key)) {
      throw const AgentFailed(AgentProblem.handleTaken);
    }
    final agent = Agent(
      id: 'agent-${agents.length + 1}',
      name: name.isEmpty ? handle : name,
      handle: handle,
      createdAt: clock.now().toUtc(),
    );
    agents.add(agent);
    return MadeAgent(agent: agent, token: _newToken());
  }

  @override
  Future<MadeAgent> newToken(String agent) async {
    final found = _found(agent);
    final renewed = Agent(
      id: found.id,
      name: found.name,
      handle: found.handle,
      createdAt: found.createdAt,
      hasKeys: found.hasKeys,
    );
    agents[agents.indexOf(found)] = renewed;
    return MadeAgent(agent: renewed, token: _newToken());
  }

  @override
  Future<void> revoke(String agent) async {
    final found = _found(agent);
    agents[agents.indexOf(found)] = Agent(
      id: found.id,
      name: found.name,
      handle: found.handle,
      createdAt: found.createdAt,
      lastUsedAt: found.lastUsedAt,
      hasToken: false,
      hasKeys: found.hasKeys,
    );
  }

  @override
  Future<void> delete(String agent) async => agents.remove(_found(agent));

  Agent _found(String agent) {
    _reach();
    return agents.where((each) => each.id == agent).firstOrNull ??
        (throw const AgentFailed(AgentProblem.notFound));
  }

  String _newToken() => 'TOKEN-${++_tokens}';
}
