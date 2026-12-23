import 'package:halkyone_base_server/src/assistant/assistant_forwarding.dart';
import 'package:halkyone_base_server/src/assistant/assistant_grants.dart';
import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// The operator's assistants as a person uses them (Halkyon's ADR
/// 0021, points 6 to 9): those granted to them, their agreement, their
/// questions with the answers streamed (D35), and their own figures.
/// Refusals are `AssistantRefusedException`s.
class AssistantEndpoint extends Endpoint {
  @override
  Set<Scope> get requiredScopes => {identified};

  /// The assistants granted to the caller that are set, with what goes
  /// where and their effort, the caller's budget and what is used of it,
  /// and whether they may add their own keys; none on a member (D43).
  Future<AssistantsOffered> offered(Session session) =>
      assistantsOffered(session, _caller(session));

  /// The caller agrees to what goes where with [assistant], its provider as
  /// it is now (D40); refused without a grant of it
  /// (`AssistantRefusal.notGranted`).
  Future<void> agree(Session session, {required String assistant}) =>
      agreeToAssistant(session, _caller(session), assistant);

  /// Forwards [question] to its assistant and streams the answer: the text
  /// as the model writes it, then the whole turn with what was counted.
  /// Refused before anything goes without a grant, an agreement or room
  /// within the budget, for an effort not offered or a question that can't
  /// be sent, and with more than `maxQuestionsAtOnce` on their way; then for
  /// the provider's failure. Cancelled, the answer is still read to its end
  /// and counted.
  Stream<AssistantAnswer> ask(
    Session session, {
    required AssistantQuestion question,
  }) => askAssistant(session, _caller(session), question);

  /// The caller's own figures, month by month, the latest first.
  Future<List<AssistantMonthFigures>> figures(Session session) =>
      ownAssistantFigures(session, _caller(session));
}

UuidValue _caller(Session session) => session.authenticated!.authUserId;
