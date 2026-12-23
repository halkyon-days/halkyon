import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/assistant/model/assistant_failed.dart';
import 'package:halkyone_app/src/assistant/model/assistant_offer.dart';
import 'package:halkyone_llm/halkyone_llm.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// [amount] in [unit] as people read it: money in [currency] (millionths
/// of it counted), tokens grouped by the language's thousands, without the
/// word "tokens" unless [named] ("1,650,000 of 2,000,000 tokens").
String assistantAmountText(
  BuildContext context,
  int amount,
  AssistantLimitUnit unit, {
  required String currency,
  bool named = true,
}) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final tokens = NumberFormat.decimalPattern(locale).format(amount);
  return switch (unit) {
    AssistantLimitUnit.money => NumberFormat.simpleCurrency(
      locale: locale,
      name: currency,
    ).format(amount / 1000000),
    AssistantLimitUnit.tokens when named => HalkyonAppLocalizations.of(
      context,
    ).assistantTokens(tokens),
    AssistantLimitUnit.tokens => tokens,
  };
}

/// [budget] in a line: "€1.00 a day · 2,000,000 tokens a month", or that
/// it has none (Halkyon's ADR 0021, D58).
String assistantBudgetText(
  BuildContext context,
  AssistantBudget budget, {
  required String currency,
}) {
  final l10n = HalkyonAppLocalizations.of(context);
  String amount(int limit, AssistantLimitUnit unit) =>
      assistantAmountText(context, limit, unit, currency: currency);
  return [
    if (budget.dailyCostMicros case final limit?)
      l10n.assistantPerDay(amount(limit, AssistantLimitUnit.money)),
    if (budget.dailyTokens case final limit?)
      l10n.assistantPerDay(amount(limit, AssistantLimitUnit.tokens)),
    if (budget.monthlyCostMicros case final limit?)
      l10n.assistantPerMonth(amount(limit, AssistantLimitUnit.money)),
    if (budget.monthlyTokens case final limit?)
      l10n.assistantPerMonth(amount(limit, AssistantLimitUnit.tokens)),
  ].join(' · ').ifEmpty(l10n.assistantNoLimits);
}

/// What is left of each of a budget's limits, a line each: "€0.40 of
/// €1.00 left today"; that it has none, where [left] is empty.
List<String> assistantLeftLines(
  BuildContext context,
  List<BudgetLeft> left, {
  required String currency,
}) {
  final l10n = HalkyonAppLocalizations.of(context);
  if (left.isEmpty) {
    return [l10n.assistantNoLimits];
  }
  return [
    for (final (:unit, :daily, :limit, left: rest) in left)
      (daily ? l10n.assistantLeftToday : l10n.assistantLeftThisMonth)(
        assistantAmountText(
          context,
          rest,
          unit,
          currency: currency,
          named: false,
        ),
        assistantAmountText(context, limit, unit, currency: currency),
      ),
  ];
}

/// [effort] as a word in the app's language ("extra high").
String assistantEffortText(HalkyonAppLocalizations l10n, LlmEffort effort) =>
    l10n.assistantEffort(effort.key);

/// [effort] as a name standing alone, as in a menu ("Extra high").
String assistantEffortName(HalkyonAppLocalizations l10n, LlmEffort effort) =>
    l10n.assistantEffortName(effort.key);

/// [failed] in the app's words; a reached limit with when it resets, in
/// the device's time.
String assistantProblemText(BuildContext context, AssistantFailed failed) {
  final l10n = HalkyonAppLocalizations.of(context);
  return switch (failed.problem) {
    AssistantProblem.notGranted => l10n.assistantProblemNotGranted,
    AssistantProblem.notAgreed => l10n.assistantProblemNotAgreed,
    AssistantProblem.limitReached => switch (failed.resetsAt) {
      final resets? => l10n.assistantProblemLimitReached(
        DateFormat.MMMd(
          Localizations.localeOf(context).toLanguageTag(),
        ).add_jm().format(resets.toLocal()),
      ),
      null => l10n.assistantProblemLimitReachedNow,
    },
    AssistantProblem.invalidEffort => l10n.assistantProblemInvalidEffort,
    AssistantProblem.imagesNotRead => l10n.assistantProblemImagesNotRead,
    AssistantProblem.malformed => l10n.assistantProblemMalformed,
    AssistantProblem.tooLarge => l10n.assistantProblemTooLarge,
    AssistantProblem.tooManyAtOnce => l10n.assistantProblemTooManyAtOnce,
    AssistantProblem.providerKey => l10n.assistantProblemProviderKey,
    AssistantProblem.providerBusy => l10n.assistantProblemProviderBusy,
    AssistantProblem.providerRefused => l10n.assistantProblemProviderRefused,
    AssistantProblem.providerFailed => l10n.assistantProblemProviderFailed,
    AssistantProblem.notAllowed => l10n.assistantProblemNotAllowed,
    AssistantProblem.failed => l10n.assistantProblemFailed,
  };
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}
