import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// What an amount of a budget or of use is counted in (Halkyon's ADR
/// 0021, D59): money, or tokens.
enum AssistantLimitUnit() {
  /// Millionths of the instance's currency (`AssistantsOffer.currency`).
  money,

  /// Tokens, the request's and the answer's together.
  tokens,
}

/// A person's budget for all their assistants together (Halkyon's
/// ADR 0021, D58 and D59): a limit per UTC day and month, in money and in
/// tokens, each null for none. Whichever runs out first stops them: the
/// money the assistants with prices, the tokens every one.
final class const AssistantBudget({
  /// The most a UTC day may cost, in millionths of the currency.
  final int? dailyCostMicros,

  /// The most a UTC month may cost, in millionths of the currency.
  final int? monthlyCostMicros,

  /// The most tokens a UTC day may use.
  final int? dailyTokens,

  /// The most tokens a UTC month may use.
  final int? monthlyTokens,
}) with Equatable {
  /// No limits.
  static const none = AssistantBudget();

  /// Whether it has no limit at all.
  bool get isNone =>
      dailyCostMicros == null &&
      monthlyCostMicros == null &&
      dailyTokens == null &&
      monthlyTokens == null;

  @override
  List<Object?> get props => [
    dailyCostMicros,
    monthlyCostMicros,
    dailyTokens,
    monthlyTokens,
  ];
}

/// What a person used of all their assistants together in a UTC day or
/// month, as their budget counts it (D58).
final class const BudgetUse({
  /// What it cost, in millionths of the currency.
  final int costMicros = 0,

  /// The tokens, of every assistant.
  final int tokens = 0,
}) with Equatable {
  /// Nothing used.
  static const nothing = BudgetUse();

  @override
  List<Object?> get props => [costMicros, tokens];
}

/// One of a budget's limits with what is left of it: the day's or the
/// month's, in money or tokens.
typedef BudgetLeft = ({
  AssistantLimitUnit unit,
  bool daily,
  int limit,
  int left,
});

/// The limits [budget] sets, the day's before the month's and money before
/// tokens, each with what is left after [today] and [thisMonth].
List<BudgetLeft> budgetLeft(
  AssistantBudget budget, {
  required BudgetUse today,
  required BudgetUse thisMonth,
}) => [
  for (final (unit, daily, limit, used) in [
    (AssistantLimitUnit.money, true, budget.dailyCostMicros, today.costMicros),
    (AssistantLimitUnit.tokens, true, budget.dailyTokens, today.tokens),
    (
      AssistantLimitUnit.money,
      false,
      budget.monthlyCostMicros,
      thisMonth.costMicros,
    ),
    (AssistantLimitUnit.tokens, false, budget.monthlyTokens, thisMonth.tokens),
  ])
    if (limit != null)
      (unit: unit, daily: daily, limit: limit, left: max(0, limit - used)),
];

/// An assistant the operator granted to the signed-in person (Halkyon
/// Halkyon's ADR 0021, points 6 and 9): who answers, how much it may think,
/// and whether the person agreed to what goes where.
final class const OfferedAssistant({
  /// The ID the operator gave it, which questions name.
  required final String id,

  /// The name people see.
  required final String name,

  /// The protocol it is asked in (`anthropic`, `openai`,
  /// `openai-responses`).
  required final String protocol,

  /// The provider's host, which receives what is asked.
  required final String host,

  /// The model that answers.
  required final String model,

  /// Whether it reads images.
  final bool images = false,

  /// When the person agreed to what goes where, as it is now (D40); null
  /// until they do, or once it moved to another provider.
  final DateTime? agreedAt,

  /// The effort a question takes unless it names one (D63); null: the
  /// model's own.
  final LlmEffort? effort,

  /// The efforts a question may name, from the least; empty: none to
  /// choose.
  final List<LlmEffort> efforts = const [],

  /// How strong it is beside the others, 1 to 3, shown as bars (D71);
  /// null where the operator's settings don't tell.
  final int? strength,
}) with Equatable {
  /// Whether the person agreed to what goes where.
  bool get agreed => agreedAt != null;

  @override
  List<Object?> get props => [
    id,
    name,
    protocol,
    host,
    model,
    images,
    agreedAt,
    effort,
    efforts,
    strength,
  ];
}

/// The assistants the instance offers the signed-in person, with their
/// budget for them together and what is used of it.
final class const AssistantsOffer({
  /// Those granted to them, in the operator's order.
  final List<OfferedAssistant> assistants = const [],

  /// Whether they may add assistants with their own keys (D5, D6).
  final bool ownKeys = false,

  /// The currency of what is counted in money (ISO 4217).
  final String currency = 'USD',

  /// Their budget (D58); none: no limits.
  final AssistantBudget budget = AssistantBudget.none,

  /// What this UTC day used so far.
  final BudgetUse usedToday = BudgetUse.nothing,

  /// What this UTC month used so far.
  final BudgetUse usedThisMonth = BudgetUse.nothing,
}) with Equatable {
  /// Nothing offered: an instance without assistants, or a member (D43).
  static const none = AssistantsOffer();

  /// The budget's limits with what is left of each.
  List<BudgetLeft> get left =>
      budgetLeft(budget, today: usedToday, thisMonth: usedThisMonth);

  @override
  List<Object?> get props => [
    assistants,
    ownKeys,
    currency,
    budget,
    usedToday,
    usedThisMonth,
  ];
}

/// What a person used of one assistant in one UTC month: their own, or,
/// for the operator, anyone's (D3).
final class const AssistantUse({
  /// The assistant's ID.
  required final String assistant,

  /// The month's first day, in UTC.
  required final DateTime month,
  final int requests = 0,
  final int inputTokens = 0,
  final int outputTokens = 0,

  /// What it cost, in millionths of the instance's currency, at the prices
  /// of when it was counted; 0 without prices.
  final int costMicros = 0,

  /// Whose: the account's ID.
  final String? account,

  /// Their handle; null for one without.
  final String? handle,
}) with Equatable {
  /// The tokens of the requests and the answers together.
  int get tokens => inputTokens + outputTokens;

  @override
  List<Object?> get props => [
    assistant,
    month,
    requests,
    inputTokens,
    outputTokens,
    costMicros,
    account,
    handle,
  ];
}

/// The first day of [at]'s UTC month, in UTC.
DateTime utcMonthOf(DateTime at) {
  final utc = at.toUtc();
  return DateTime.utc(utc.year, utc.month);
}
