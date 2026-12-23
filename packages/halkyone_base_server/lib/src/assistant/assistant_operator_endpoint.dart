import 'package:halkyone_base_server/src/assistant/assistant_grants.dart';
import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

/// The operator's assistants as the operator grants them (Halkyon's
/// ADR 0021, points 6 and 8, D58): the assistants set, who has which with
/// their budget, and everyone's figures, never what was asked. The
/// operator's scope only the register's sessions carry. Refusals are
/// `OperatorRefusedException`s; nothing changes then.
class AssistantOperatorEndpoint extends Endpoint {
  @override
  Set<Scope> get requiredScopes => {identified, instanceOperator};

  /// The assistants set in `deploy/assistants.env`, without their keys, and
  /// how many people have any.
  Future<AssistantsSetUp> setUp(Session session) => assistantsSetUp(session);

  /// The people with an assistant granted whose handle starts with
  /// [startingWith], whatever its case, by handle, 50 from [offset] on,
  /// each with their assistants, budget and what they used.
  Future<List<AssistantGrantee>> grantees(
    Session session, {
    required String startingWith,
    required int offset,
  }) => assistantGrantees(session, start: startingWith, offset: offset);

  /// Those of [accounts] with an assistant or a budget, as [grantees] has
  /// them.
  Future<List<AssistantGrantee>> granteesOf(
    Session session, {
    required List<UuidValue> accounts,
  }) => assistantGranteesOf(session, accounts);

  /// Grants each of [accounts] each of [assistants] they don't have yet,
  /// keeping the agreements of those they have, and sets each one's budget
  /// to [budget]. Refused for an assistant not set
  /// (`OperatorRefusal.assistantNotSet`), a limit below 0
  /// (`OperatorRefusal.invalidLimit`) and an account unknown
  /// (`OperatorRefusal.notFound`).
  Future<void> grant(
    Session session, {
    required List<UuidValue> accounts,
    required List<String> assistants,
    required AssistantLimits budget,
  }) => grantAssistants(
    session,
    accounts: accounts,
    assistants: assistants,
    budget: budget,
  );

  /// Gives [account] exactly [assistants] and [budget], taking back the
  /// assistants left out; with none, the budget goes too. Refused as
  /// [grant] is.
  Future<void> change(
    Session session, {
    required UuidValue account,
    required List<String> assistants,
    required AssistantLimits budget,
  }) => changeAssistants(
    session,
    account: account,
    assistants: assistants,
    budget: budget,
  );

  /// Takes every assistant and the budget back from [account]; refused for
  /// one with neither (`OperatorRefusal.notFound`).
  Future<void> revoke(Session session, {required UuidValue account}) =>
      revokeAssistants(session, account);

  /// Everyone's figures of the UTC month [month] is in, per person and
  /// assistant.
  Future<List<AssistantMonthFigures>> figures(
    Session session, {
    required DateTime month,
  }) => everyonesAssistantFigures(session, month);
}
