import 'dart:async';

import 'package:halkyone_app/src/assistant/data/assistant_gateway.dart';
import 'package:halkyone_app/src/assistant/data/assistant_repository.dart';
import 'package:halkyone_app/src/assistant/model/assistant_failed.dart';
import 'package:halkyone_app/src/assistant/model/assistant_grant.dart';
import 'package:halkyone_app/src/assistant/model/assistant_offer.dart';
import 'package:halkyone_app/src/assistant/model/own_assistant.dart';
import 'package:halkyone_app/src/operator/model/operated_account.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// An [AssistantGateway] without a server, as the instance offers its
/// assistants to the device's person (Halkyon's ADR 0021): [offer]
/// as granted, agreeing marks one agreed, [answers] answer each question,
/// [use] is the person's figures. [failing] makes every call fail.
class FakeAssistantGateway() implements AssistantGateway {
  /// What the instance offers.
  AssistantsOffer offer = AssistantsOffer.none;

  /// What each question is answered with, the first first; a question with
  /// none left fails as the instance would without a provider.
  final answers = <List<LlmEvent>>[];

  /// The questions asked, by assistant.
  final asked = <(String, LlmRequest)>[];

  /// The person's figures, the latest month first.
  List<AssistantUse> use = const [];

  /// The calls made, by name and what they named, in order.
  final calls = <String>[];

  /// Thrown by every call while set.
  AssistantFailed? failing;

  Future<T> _call<T>(String name, T Function() answer) async {
    calls.add(name);
    if (failing case final failure?) {
      throw failure;
    }
    return answer();
  }

  @override
  Future<AssistantsOffer> offered() => _call('offered', () => offer);

  @override
  Future<void> agree(String assistant) => _call('agree $assistant', () {
    final granted = offer.assistants.where((each) => each.id == assistant);
    if (granted.isEmpty) {
      throw const AssistantFailed(AssistantProblem.notGranted);
    }
    // As the instance agrees: to what goes where, so every assistant of
    // the provider (Halkyon's ADR 0021, D66).
    final provider = (granted.first.protocol, granted.first.host);
    offer = AssistantsOffer(
      assistants: [
        for (final each in offer.assistants)
          if ((each.protocol, each.host) == provider && !each.agreed)
            _agreed(each)
          else
            each,
      ],
      ownKeys: offer.ownKeys,
      currency: offer.currency,
      budget: offer.budget,
      usedToday: offer.usedToday,
      usedThisMonth: offer.usedThisMonth,
    );
  });

  @override
  Stream<LlmEvent> ask(String assistant, LlmRequest request) {
    calls.add('ask $assistant');
    asked.add((assistant, request));
    if (failing case final failure?) {
      return Stream.error(failure);
    }
    if (answers.isEmpty) {
      return Stream.error(
        const AssistantFailed(AssistantProblem.providerFailed),
      );
    }
    return Stream.fromIterable(answers.removeAt(0));
  }

  @override
  Future<List<AssistantUse>> figures() => _call('figures', () => use);

  static OfferedAssistant _agreed(OfferedAssistant assistant) =>
      OfferedAssistant(
        id: assistant.id,
        name: assistant.name,
        protocol: assistant.protocol,
        host: assistant.host,
        model: assistant.model,
        images: assistant.images,
        agreedAt: DateTime.utc(2026, 10, 25, 12),
        effort: assistant.effort,
        efforts: assistant.efforts,
        strength: assistant.strength,
      );
}

/// An [AssistantOperatorGateway] without a server: the assistants [set]
/// up, the [people] granted with their budgets, refusing as the
/// instance does (an assistant not set, a limit below 0, an account not
/// among [accounts]), and [use] by month. [failing] makes every call fail.
class FakeAssistantOperatorGateway() implements AssistantOperatorGateway {
  /// What the operator set in `deploy/assistants.env`.
  AssistantsSetUp set = const AssistantsSetUp();

  /// The accounts that can be granted one, by ID, with their handles.
  final accounts = <String, String?>{};

  /// The people granted, by account, in the order first granted.
  final people = <String, AssistantGrantee>{};

  /// Everyone's figures, by the month's first day.
  final use = <DateTime, List<AssistantUse>>{};

  /// The calls made, by name and what they named, in order.
  final calls = <String>[];

  /// Thrown by every call while set.
  Exception? failing;

  static final _grantedAt = DateTime.utc(2026, 10, 25, 12);

  Future<T> _call<T>(String name, T Function() answer) async {
    calls.add(name);
    if (failing case final failure?) {
      throw failure;
    }
    return answer();
  }

  @override
  Future<AssistantsSetUp> setUp() => _call(
    'setUp',
    () => AssistantsSetUp(
      assistants: set.assistants,
      currency: set.currency,
      ownKeys: set.ownKeys,
      people: people.values.where((each) => each.grants.isNotEmpty).length,
    ),
  );

  @override
  Future<List<AssistantGrantee>> grantees({
    required String startingWith,
    required int offset,
  }) => _call(
    'grantees $startingWith $offset',
    () => [
      for (final grantee in people.values)
        if (grantee.grants.isNotEmpty &&
            (grantee.handle?.toLowerCase().startsWith(
                  startingWith.toLowerCase(),
                ) ??
                false))
          grantee,
    ].sortedByHandle().skip(offset).take(operatorPageSize).toList(),
  );

  @override
  Future<List<AssistantGrantee>> granteesOf(List<String> accounts) => _call(
    'granteesOf ${accounts.join(' ')}',
    () => [
      for (final account in accounts) ?people[account],
    ],
  );

  void _check(List<String> assistants, AssistantBudget budget) {
    if (assistants.any((assistant) => set.named(assistant) == null)) {
      throw const OperatorFailed(OperatorProblem.assistantNotSet);
    }
    final limits = [
      budget.dailyCostMicros,
      budget.monthlyCostMicros,
      budget.dailyTokens,
      budget.monthlyTokens,
    ];
    if (limits.any((limit) => (limit ?? 0) < 0)) {
      throw const OperatorFailed(OperatorProblem.invalidLimit);
    }
  }

  AssistantGrantee _with(
    String account,
    Iterable<String> assistants,
    AssistantBudget budget,
  ) {
    final before = people[account];
    return AssistantGrantee(
      account: account,
      handle: accounts[account],
      grants: [
        for (final assistant in assistants)
          before?.grants
                  .where((grant) => grant.assistant == assistant)
                  .firstOrNull ??
              AssistantGrant(assistant: assistant, grantedAt: _grantedAt),
      ],
      budget: budget,
      usedToday: before?.usedToday ?? BudgetUse.nothing,
      usedThisMonth: before?.usedThisMonth ?? BudgetUse.nothing,
    );
  }

  @override
  Future<void> grant({
    required List<String> accounts,
    required List<String> assistants,
    required AssistantBudget budget,
  }) => _call('grant ${accounts.join(' ')} ${assistants.join(' ')}', () {
    _check(assistants, budget);
    if (accounts.any((account) => !this.accounts.containsKey(account))) {
      throw const OperatorFailed(OperatorProblem.notFound);
    }
    for (final account in accounts) {
      final had = [
        for (final grant in people[account]?.grants ?? const <AssistantGrant>[])
          grant.assistant,
      ];
      people[account] = _with(account, {...had, ...assistants}, budget);
    }
  });

  @override
  Future<void> change({
    required String account,
    required List<String> assistants,
    required AssistantBudget budget,
  }) => _call('change $account ${assistants.join(' ')}', () {
    _check(assistants, budget);
    if (!accounts.containsKey(account)) {
      throw const OperatorFailed(OperatorProblem.notFound);
    }
    if (assistants.isEmpty) {
      people.remove(account);
    } else {
      people[account] = _with(account, assistants, budget);
    }
  });

  @override
  Future<void> revoke(String account) => _call('revoke $account', () {
    if (people.remove(account) == null) {
      throw const OperatorFailed(OperatorProblem.notFound);
    }
  });

  @override
  Future<List<AssistantUse>> figures(DateTime month) =>
      _call('figures ${month.toIso8601String()}', () => use[month] ?? const []);
}

extension on List<AssistantGrantee> {
  List<AssistantGrantee> sortedByHandle() => this
    ..sort(
      (a, b) => (a.handle ?? '').toLowerCase().compareTo(
        (b.handle ?? '').toLowerCase(),
      ),
    );
}

/// An [OwnAssistantStore] in memory, as an app's settings keep a person's
/// own assistants; refusing every key while [unsealed].
class MemoryOwnAssistantStore() implements OwnAssistantStore {
  final _assistants = <OwnAssistant>[];
  final _changes = StreamController<List<OwnAssistant>>.broadcast();

  /// Whether the settings would be readable by the instance, so keys are
  /// refused.
  bool unsealed = false;

  /// The assistants kept, in the order added.
  List<OwnAssistant> get assistants => List.unmodifiable(_assistants);

  @override
  Stream<List<OwnAssistant>> watch() async* {
    yield assistants;
    yield* _changes.stream;
  }

  @override
  Future<void> save(OwnAssistant assistant) async {
    if (unsealed) {
      throw const OwnAssistantRefused();
    }
    final index = _assistants.indexWhere((each) => each.id == assistant.id);
    if (index < 0) {
      _assistants.add(assistant);
    } else {
      _assistants[index] = assistant;
    }
    _changes.add(assistants);
  }

  @override
  Future<void> remove(String id) async {
    _assistants.removeWhere((each) => each.id == id);
    _changes.add(assistants);
  }
}
