import 'package:halkyone_base_server/src/agent/agents.dart';
import 'package:halkyone_base_server/src/common/network.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// An agent signing in with its token (Halkyon's ADR 0044, D43): the
/// register checks the token and stamps its use, and this server makes a
/// session lasting a day, as an agent.
class AgentSignInEndpoint extends Endpoint {
  /// A session for the agent [token] is of. Refused for a token that is
  /// none or lapsed (`AgentRefusal.notValid`), where the operator switched
  /// agents off (`agentsOff`), and past this network's sign-ins this hour
  /// (`tooManyAttempts`).
  Future<AuthSuccess> signIn(Session session, {required String token}) async {
    final agent = await AccountRegister.of(
      session.serverpod,
    ).agentWithToken(session, token: token.trim(), network: networkOf(session));
    return await issueAgentSession(session, agent);
  }
}
