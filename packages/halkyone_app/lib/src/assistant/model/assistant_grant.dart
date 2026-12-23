import 'package:equatable/equatable.dart';
import 'package:halkyone_app/src/assistant/model/assistant_offer.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// An assistant the operator set in `deploy/assistants.env`, as the
/// operator's screen shows it (Halkyon's ADR 0021, point 4): never
/// its key.
final class const SetUpAssistant({
  required final String id,
  required final String name,
  required final String protocol,
  required final String host,
  required final String model,
  final bool images = false,

  /// What a million of the request's tokens cost, in the instance's
  /// currency; null without prices.
  final double? priceInput,

  /// What a million of the answer's tokens cost; null without prices.
  final double? priceOutput,

  /// The effort a question takes unless it names one (D63); null: the
  /// model's own.
  final LlmEffort? effort,

  /// The highest effort a question may name; null: none to choose.
  final LlmEffort? maxEffort,
}) with Equatable {
  /// Whether it has prices, so it counts against a budget's money as well
  /// as its tokens (D59).
  bool get priced => priceInput != null && priceOutput != null;

  @override
  List<Object?> get props => [
    id,
    name,
    protocol,
    host,
    model,
    images,
    priceInput,
    priceOutput,
    effort,
    maxEffort,
  ];
}

/// The assistants the operator set, for their screen.
final class const AssistantsSetUp({
  /// Each, in the operator's order; none where none is set.
  final List<SetUpAssistant> assistants = const [],

  /// The currency of the prices (ISO 4217).
  final String currency = 'USD',

  /// Whether people may add their own keys.
  final bool ownKeys = false,

  /// How many people have an assistant granted.
  final int people = 0,
}) with Equatable {
  /// The assistant [id] names; null for one not set (any more).
  SetUpAssistant? named(String id) {
    for (final assistant in assistants) {
      if (assistant.id == id) {
        return assistant;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [assistants, currency, ownKeys, people];
}

/// An assistant granted to a person, as the operator sees it (D2, D4).
final class const AssistantGrant({
  /// The assistant's ID.
  required final String assistant,

  /// Whether the assistant is still set; a grant of one taken out of the
  /// file stays, unused.
  final bool assistantSet = true,
  required final DateTime grantedAt,

  /// When the person agreed to what goes where; null until they do.
  final DateTime? agreedAt,
}) with Equatable {
  @override
  List<Object?> get props => [assistant, assistantSet, grantedAt, agreedAt];
}

/// A person granted assistants, as the operator sees them (D58): which,
/// their budget for all of them, and what they used of it.
final class const AssistantGrantee({
  /// The account's ID.
  required final String account,

  /// Its handle; null for one without.
  final String? handle,

  /// Their assistants, in the operator's order (those set no more last).
  final List<AssistantGrant> grants = const [],

  /// Their budget; none: no limits.
  final AssistantBudget budget = AssistantBudget.none,

  /// What this UTC day used so far.
  final BudgetUse usedToday = BudgetUse.nothing,

  /// What this UTC month used so far.
  final BudgetUse usedThisMonth = BudgetUse.nothing,
}) with Equatable {
  /// The budget's limits with what is left of each.
  List<BudgetLeft> get left =>
      budgetLeft(budget, today: usedToday, thisMonth: usedThisMonth);

  @override
  List<Object?> get props => [
    account,
    handle,
    grants,
    budget,
    usedToday,
    usedThisMonth,
  ];
}
