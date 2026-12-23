import 'package:halkyone_app/src/assistant/data/assistant_gateway.dart';
import 'package:halkyone_app/src/assistant/data/assistant_messages.dart';
import 'package:halkyone_app/src/assistant/model/assistant_grant.dart';
import 'package:halkyone_app/src/assistant/model/assistant_offer.dart';
import 'package:halkyone_app/src/operator/data/serverpod_instance_operator_gateway.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:halkyone_llm/halkyone_llm.dart';
import 'package:serverpod_client/serverpod_client.dart';

/// [AssistantGateway] on the module's `assistant` endpoint of an app's
/// client ([_base], `client.modules.base`), as the device's person.
class ServerpodAssistantGateway(final protocol.Caller _base)
    implements AssistantGateway {
  @override
  Future<AssistantsOffer> offered() => _failing(() async {
    final offered = await _base.assistant.offered();
    return AssistantsOffer(
      assistants: [
        for (final offer in offered.assistants)
          OfferedAssistant(
            id: offer.id,
            name: offer.name,
            protocol: offer.protocol,
            host: offer.host,
            model: offer.model,
            images: offer.images,
            agreedAt: offer.agreedAt,
            effort: effortOf(offer.effort),
            efforts: [
              for (final effort in offer.efforts) ?effortOf(effort),
            ],
            strength: offer.strength,
          ),
      ],
      ownKeys: offered.ownKeys,
      currency: offered.currency,
      budget: budgetOf(offered.budget),
      usedToday: budgetUseOf(offered.usedToday),
      usedThisMonth: budgetUseOf(offered.usedThisMonth),
    );
  });

  @override
  Future<void> agree(String assistant) =>
      _failing(() => _base.assistant.agree(assistant: assistant));

  @override
  Stream<LlmEvent> ask(String assistant, LlmRequest request) => eventsOf(
    _base.assistant.ask(question: questionOf(assistant, request)),
  );

  @override
  Future<List<AssistantUse>> figures() => _failing(
    () async => [...(await _base.assistant.figures()).map(useOf)],
  );
}

/// [AssistantOperatorGateway] on the module's `assistantOperator` endpoint
/// of an app's client ([_base]), as the operator; refusals as
/// `OperatorFailed`, as the operator's other calls.
class ServerpodAssistantOperatorGateway(final protocol.Caller _base)
    implements AssistantOperatorGateway {
  @override
  Future<AssistantsSetUp> setUp() => operatorCall(() async {
    final setUp = await _base.assistantOperator.setUp();
    return AssistantsSetUp(
      assistants: [
        for (final info in setUp.assistants)
          SetUpAssistant(
            id: info.id,
            name: info.name,
            protocol: info.protocol,
            host: info.host,
            model: info.model,
            images: info.images,
            priceInput: info.priceInput,
            priceOutput: info.priceOutput,
            effort: effortOf(info.effort),
            maxEffort: effortOf(info.maxEffort),
          ),
      ],
      currency: setUp.currency,
      ownKeys: setUp.ownKeys,
      people: setUp.people,
    );
  });

  @override
  Future<List<AssistantGrantee>> grantees({
    required String startingWith,
    required int offset,
  }) => operatorCall(
    () async => [
      ...(await _base.assistantOperator.grantees(
        startingWith: startingWith,
        offset: offset,
      )).map(_granteeOf),
    ],
  );

  @override
  Future<List<AssistantGrantee>> granteesOf(List<String> accounts) =>
      operatorCall(
        () async => [
          ...(await _base.assistantOperator.granteesOf(
            accounts: [for (final account in accounts) _idOf(account)],
          )).map(_granteeOf),
        ],
      );

  @override
  Future<void> grant({
    required List<String> accounts,
    required List<String> assistants,
    required AssistantBudget budget,
  }) => operatorCall(
    () => _base.assistantOperator.grant(
      accounts: [for (final account in accounts) _idOf(account)],
      assistants: assistants,
      budget: _limitsOf(budget),
    ),
  );

  @override
  Future<void> change({
    required String account,
    required List<String> assistants,
    required AssistantBudget budget,
  }) => operatorCall(
    () => _base.assistantOperator.change(
      account: _idOf(account),
      assistants: assistants,
      budget: _limitsOf(budget),
    ),
  );

  @override
  Future<void> revoke(String account) => operatorCall(
    () => _base.assistantOperator.revoke(account: _idOf(account)),
  );

  @override
  Future<List<AssistantUse>> figures(DateTime month) => operatorCall(
    () async => [
      ...(await _base.assistantOperator.figures(month: month.toUtc())).map(
        useOf,
      ),
    ],
  );

  static UuidValue _idOf(String account) => UuidValue.withValidation(account);

  static protocol.AssistantLimits _limitsOf(AssistantBudget budget) =>
      protocol.AssistantLimits(
        dailyCostMicros: budget.dailyCostMicros,
        monthlyCostMicros: budget.monthlyCostMicros,
        dailyTokens: budget.dailyTokens,
        monthlyTokens: budget.monthlyTokens,
      );

  static AssistantGrantee _granteeOf(protocol.AssistantGrantee grantee) =>
      AssistantGrantee(
        account: grantee.account.uuid,
        handle: grantee.handle,
        grants: [
          for (final grant in grantee.assistants)
            AssistantGrant(
              assistant: grant.assistant,
              assistantSet: grant.assistantSet,
              grantedAt: grant.grantedAt,
              agreedAt: grant.agreedAt,
            ),
        ],
        budget: budgetOf(grantee.budget),
        usedToday: budgetUseOf(grantee.usedToday),
        usedThisMonth: budgetUseOf(grantee.usedThisMonth),
      );
}

/// [effort] in halkyone_llm's terms; null for none, or one this app doesn't
/// know.
LlmEffort? effortOf(protocol.AssistantEffort? effort) =>
    effort == null ? null : LlmEffort.named(effort.name);

/// [limits] in the app's terms.
AssistantBudget budgetOf(protocol.AssistantLimits limits) => AssistantBudget(
  dailyCostMicros: limits.dailyCostMicros,
  monthlyCostMicros: limits.monthlyCostMicros,
  dailyTokens: limits.dailyTokens,
  monthlyTokens: limits.monthlyTokens,
);

/// [use] in the app's terms.
BudgetUse budgetUseOf(protocol.AssistantUse use) =>
    BudgetUse(costMicros: use.costMicros, tokens: use.tokens);

/// A month's [figures] in the app's terms.
AssistantUse useOf(protocol.AssistantMonthFigures figures) => AssistantUse(
  assistant: figures.assistant,
  month: figures.month,
  requests: figures.requests,
  inputTokens: figures.inputTokens,
  outputTokens: figures.outputTokens,
  costMicros: figures.costMicros,
  account: figures.account.uuid,
  handle: figures.handle,
);

/// What [call] gives; the instance's refusals, and failing to reach it, as
/// `AssistantFailed`.
Future<T> _failing<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on Exception catch (error) {
    throw failureOf(error);
  }
}
