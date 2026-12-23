import 'package:halkyone_app/src/agent/data/agent_gateway.dart';
import 'package:halkyone_app/src/agent/model/agent.dart';

/// The signed-in person's agents (Halkyon's ADR 0044, D6, D45), as the
/// Profile lists, makes and takes them back: what the instance answers, as
/// [AgentFailed]s where it refuses.
class AgentRepository(final AgentGateway _gateway) {
  /// Whether people may make agents on the instance.
  Future<bool> offered() => _gateway.offered();

  /// The person's agents, the first made first.
  Future<List<Agent>> mine() => _gateway.mine();

  /// Makes an agent called [name] with [handle] (without an `@` before it),
  /// and its token, shown once.
  Future<MadeAgent> create({required String name, required String handle}) {
    final bare = handle.trim();
    return _gateway.create(
      name: name.trim(),
      handle: bare.startsWith('@') ? bare.substring(1) : bare,
    );
  }

  /// Gives the agent [agent] a new token, the one before ending.
  Future<MadeAgent> newToken(String agent) => _gateway.newToken(agent);

  /// Takes the agent [agent]'s token back.
  Future<void> revoke(String agent) => _gateway.revoke(agent);

  /// Deletes the agent [agent].
  Future<void> delete(String agent) => _gateway.delete(agent);
}
