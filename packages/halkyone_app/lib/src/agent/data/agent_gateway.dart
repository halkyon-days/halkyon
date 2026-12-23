import 'package:halkyone_app/src/agent/model/agent.dart';

/// The boundary to the signed-in person's agents on the instance
/// (Halkyon's ADR 0044, D6, D12, D45): failures are [AgentFailed]s. Tests
/// replace it with a fake.
abstract interface class AgentGateway() {
  /// Whether people may make agents on the instance.
  Future<bool> offered();

  /// The person's agents, the first made first.
  Future<List<Agent>> mine();

  /// Makes an agent called [name] with [handle], and its token.
  Future<MadeAgent> create({required String name, required String handle});

  /// Gives the agent [agent] a new token, the one before ending.
  Future<MadeAgent> newToken(String agent);

  /// Takes the agent [agent]'s token back: it signs in no more.
  Future<void> revoke(String agent);

  /// Deletes the agent [agent].
  Future<void> delete(String agent);
}
