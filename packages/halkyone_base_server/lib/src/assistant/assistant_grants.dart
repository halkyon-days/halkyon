import 'dart:math';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/src/assistant/assistants_config.dart';
import 'package:halkyone_base_server/src/auth/membership.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:halkyone_llm/halkyone_llm.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

// The operator's assistants granted to people, each person's budget for
// them together, and what each person used (Halkyon's ADR 0021, points
// 6 and 8, D38 to D44, D58 and D59): on the register alone, as accounts
// are; a member offers none (D43). The figures are counted per person,
// assistant and UTC day, never what was asked.

/// How many UTC months of figures are kept (D41): this one and the two
/// before it, so last month's are there all this month.
const assistantFiguresMonths = 3;

/// At most this many grantees found at once ([assistantGrantees]), as
/// accounts are (`maxAccountsFound`).
const maxGranteesFound = 50;

Never _refused(AssistantRefusal refusal, {DateTime? resetsAt}) =>
    throw AssistantRefusedException(refusal: refusal, resetsAt: resetsAt);

Never _refusedForOperator(OperatorRefusal reason) =>
    throw OperatorRefusedException(reason: reason);

/// What a person agrees to of [assistant] (D40): its protocol and the
/// provider's host (`anthropic api.anthropic.com`), not its model.
String providerOf(AssistantSetting assistant) =>
    '${assistant.endpoint.protocol.key} ${assistant.endpoint.host}';

/// When a person agreed to each provider ([providerOf]) by their
/// [grants], the first time (D66): an agreement is to what goes where, so
/// it holds for every assistant of that provider, those granted later too.
Map<String, DateTime> _agreementsOf(Iterable<AssistantGrant> grants) {
  final agreed = <String, DateTime>{};
  for (final grant in grants) {
    if ((grant.agreedTo, grant.agreedAt) case (final to?, final at?)) {
      if (agreed[to] case final before? when !at.isBefore(before)) {
        continue;
      }
      agreed[to] = at;
    }
  }
  return agreed;
}

/// The UTC day [time] is in, at its midnight (D42).
DateTime utcDayOf(DateTime time) {
  final utc = time.toUtc();
  return DateTime.utc(utc.year, utc.month, utc.day);
}

/// The UTC month [time] is in, at midnight of its first day.
DateTime utcMonthOf(DateTime time) {
  final utc = time.toUtc();
  return DateTime.utc(utc.year, utc.month);
}

/// The assistant [id] as this service offers it: none on a member (D43),
/// nor where the operator doesn't set it (D44).
AssistantSetting? _offered(Serverpod pod, String id) =>
    isMember(pod) ? null : assistantsOf(pod).named(id);

/// [person]'s budget; null for none, so no limits.
Future<AssistantBudget?> _budgetOf(
  Session session,
  UuidValue person, {
  Transaction? transaction,
}) =>
    // SELECT … FROM "assistant_budget" WHERE "authUserId" = $1
    AssistantBudget.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(person),
      transaction: transaction,
    );

/// [budget]'s limits; every one null for none.
AssistantLimits _limitsOf(AssistantBudget? budget) => AssistantLimits(
  dailyCostMicros: budget?.dailyCostMicros,
  monthlyCostMicros: budget?.monthlyCostMicros,
  dailyTokens: budget?.dailyTokens,
  monthlyTokens: budget?.monthlyTokens,
);

/// What one UTC day and month used, of every assistant together.
typedef _Used = ({AssistantUse today, AssistantUse thisMonth});

final _noneUsed = (
  today: AssistantUse(costMicros: 0, tokens: 0),
  thisMonth: AssistantUse(costMicros: 0, tokens: 0),
);

/// What each of [people] used on [now]'s UTC day and in its month, of all
/// their assistants together, those set no more too: what they cost was
/// spent all the same.
Future<Map<UuidValue, _Used>> _usedBy(
  Session session,
  Set<UuidValue> people,
  DateTime now,
) async {
  if (people.isEmpty) {
    return const {};
  }
  final day = utcDayOf(now);
  // SELECT … FROM "assistant_figures" WHERE "authUserId" = ANY($1)
  //   AND "day" >= $2
  final days = await AssistantFigures.db.find(
    session,
    where: (t) => t.authUserId.inSet(people) & (t.day >= utcMonthOf(now)),
  );
  final sums =
      <UuidValue, ({int cost, int tokens, int costToday, int tokensToday})>{};
  for (final figures in days) {
    final sum =
        sums[figures.authUserId] ??
        (cost: 0, tokens: 0, costToday: 0, tokensToday: 0);
    final tokens = figures.inputTokens + figures.outputTokens;
    final today = !figures.day.isBefore(day);
    sums[figures.authUserId] = (
      cost: sum.cost + figures.costMicros,
      tokens: sum.tokens + tokens,
      costToday: sum.costToday + (today ? figures.costMicros : 0),
      tokensToday: sum.tokensToday + (today ? tokens : 0),
    );
  }
  return {
    for (final MapEntry(key: person, value: sum) in sums.entries)
      person: (
        today: AssistantUse(costMicros: sum.costToday, tokens: sum.tokensToday),
        thisMonth: AssistantUse(costMicros: sum.cost, tokens: sum.tokens),
      ),
  };
}

/// What [person] is offered of assistants (point 6): those granted to them
/// that are set, in the operator's order, with their budget and what is
/// used of it.
Future<AssistantsOffered> assistantsOffered(
  Session session,
  UuidValue person,
) async {
  final pod = session.serverpod;
  final assistants = assistantsOf(pod);
  if (isMember(pod)) {
    return AssistantsOffered(
      assistants: const [],
      ownKeys: false,
      currency: assistants.currency,
      budget: _limitsOf(null),
      usedToday: _noneUsed.today,
      usedThisMonth: _noneUsed.thisMonth,
    );
  }
  // SELECT … FROM "assistant_grant" WHERE "authUserId" = $1
  final grants = {
    for (final grant in await AssistantGrant.db.find(
      session,
      where: (t) => t.authUserId.equals(person),
    ))
      grant.assistant: grant,
  };
  final agreements = _agreementsOf(grants.values);
  final used =
      (await _usedBy(session, {person}, clock.now()))[person] ?? _noneUsed;
  return AssistantsOffered(
    assistants: [
      for (final assistant in assistants.all)
        if (grants.containsKey(assistant.id))
          _offerOf(
            assistant,
            agreements[providerOf(assistant)],
            strength: assistants.strengthOf(assistant),
          ),
    ],
    ownKeys: assistants.ownKeys,
    currency: assistants.currency,
    budget: _limitsOf(await _budgetOf(session, person)),
    usedToday: used.today,
    usedThisMonth: used.thisMonth,
  );
}

/// [assistant] as offered to a person who agreed to its provider at
/// [agreedAt], if they have, [strength] strong (D71).
AssistantOffer _offerOf(
  AssistantSetting assistant,
  DateTime? agreedAt, {
  required int? strength,
}) => AssistantOffer(
  id: assistant.id,
  name: assistant.name,
  protocol: assistant.endpoint.protocol.key,
  host: assistant.endpoint.host,
  model: assistant.endpoint.model,
  images: assistant.images,
  agreedAt: agreedAt,
  effort: _effortOf(assistant.effort),
  efforts: [for (final effort in assistant.efforts) _effortOf(effort)!],
  strength: strength,
);

/// [effort] as the protocol names it.
AssistantEffort? _effortOf(LlmEffort? effort) =>
    effort == null ? null : AssistantEffort.fromJson(effort.key);

/// [person] agrees to what goes where with [assistant] (D40), its provider
/// as it is now, and so with every assistant of that provider they have
/// (D66): each of those grants keeps it, so taking one back leaves it with
/// the others. Refused ([AssistantRefusal.notGranted]) without a grant of
/// it, or where it isn't set.
Future<void> agreeToAssistant(
  Session session,
  UuidValue person,
  String assistant,
) async {
  final pod = session.serverpod;
  final setting =
      _offered(pod, assistant) ?? _refused(AssistantRefusal.notGranted);
  final provider = providerOf(setting);
  // SELECT … FROM "assistant_grant" WHERE "authUserId" = $1
  final grants = await AssistantGrant.db.find(
    session,
    where: (t) => t.authUserId.equals(person),
  );
  if (!grants.any((grant) => grant.assistant == assistant)) {
    _refused(AssistantRefusal.notGranted);
  }
  final now = clock.now();
  // UPDATE "assistant_grant" SET "agreedAt" = $1, "agreedTo" = $2
  //   WHERE "id" = ANY($3), one statement per grant: those of [person] of
  //   assistants set with the same provider.
  await AssistantGrant.db.update(session, [
    for (final grant in grants)
      if (_offered(pod, grant.assistant) case final other?
          when providerOf(other) == provider)
        grant.copyWith(agreedAt: now, agreedTo: provider),
  ]);
}

/// The assistant [assistant] if [person] may ask it now: granted and set
/// (else [AssistantRefusal.notGranted]), agreed to as its provider is now
/// ([AssistantRefusal.notAgreed]), and neither this UTC month's limit of
/// their budget nor this day's reached ([AssistantRefusal.limitReached],
/// with when the first to lift resets): the money's where [assistant] has
/// prices, the tokens' always (D59), all their assistants counted together
/// (D58). Checked against what was counted before (D38).
Future<AssistantSetting> admittedAssistant(
  Session session,
  UuidValue person,
  String assistant,
) async {
  final setting =
      _offered(session.serverpod, assistant) ??
      _refused(AssistantRefusal.notGranted);
  // SELECT … FROM "assistant_grant" WHERE "authUserId" = $1
  final grants = await AssistantGrant.db.find(
    session,
    where: (t) => t.authUserId.equals(person),
  );
  if (!grants.any((grant) => grant.assistant == assistant)) {
    _refused(AssistantRefusal.notGranted);
  }
  // Agreed to its provider as it is now, by any of their grants (D66).
  if (!_agreementsOf(grants).containsKey(providerOf(setting))) {
    _refused(AssistantRefusal.notAgreed);
  }
  final budget = await _budgetOf(session, person);
  if (budget == null) {
    return setting;
  }
  final now = clock.now();
  final used = (await _usedBy(session, {person}, now))[person] ?? _noneUsed;
  final priced = setting.prices != null;
  bool reached(int? limit, int used) => limit != null && used >= limit;
  // The month's first: a day's reset lifts nothing while the month's limit
  // holds.
  if ((priced &&
          reached(budget.monthlyCostMicros, used.thisMonth.costMicros)) ||
      reached(budget.monthlyTokens, used.thisMonth.tokens)) {
    final month = utcMonthOf(now);
    _refused(
      AssistantRefusal.limitReached,
      resetsAt: DateTime.utc(month.year, month.month + 1),
    );
  }
  if ((priced && reached(budget.dailyCostMicros, used.today.costMicros)) ||
      reached(budget.dailyTokens, used.today.tokens)) {
    _refused(
      AssistantRefusal.limitReached,
      resetsAt: utcDayOf(now).add(const Duration(days: 1)),
    );
  }
  return setting;
}

/// Counts one request of [person] to [assistant] into its UTC day at [now]:
/// the tokens [inputTokens] and [outputTokens], and their cost at its prices
/// now (D38), kept as counted.
Future<void> countAssistantRequest(
  Session session, {
  required UuidValue person,
  required AssistantSetting assistant,
  required int inputTokens,
  required int outputTokens,
  required DateTime now,
}) => session.db.unsafeExecute(
  // One row per person, assistant and day, which each request adds to, in
  // one statement, so requests counted at once never lose one another.
  'INSERT INTO "assistant_figures" ("authUserId", "assistant", "day", '
  '"requests", "inputTokens", "outputTokens", "costMicros") '
  'VALUES (@person, @assistant, @day, 1, @input, @output, @cost) '
  'ON CONFLICT ("authUserId", "assistant", "day") DO UPDATE SET '
  '"requests" = "assistant_figures"."requests" + 1, '
  '"inputTokens" = "assistant_figures"."inputTokens" + EXCLUDED."inputTokens", '
  '"outputTokens" = "assistant_figures"."outputTokens" '
  '+ EXCLUDED."outputTokens", '
  '"costMicros" = "assistant_figures"."costMicros" + EXCLUDED."costMicros"',
  parameters: QueryParameters.named({
    'person': person.uuid,
    'assistant': assistant.id,
    'day': utcDayOf(now),
    'input': inputTokens,
    'output': outputTokens,
    'cost':
        assistant.prices?.costMicros(
          inputTokens: inputTokens,
          outputTokens: outputTokens,
        ) ??
        0,
  }),
);

/// The people with an assistant granted.
Future<Set<UuidValue>> _granted(Session session) async => {
  // SELECT … FROM "assistant_grant"
  for (final grant in await AssistantGrant.db.find(session)) grant.authUserId,
};

/// The assistants the operator set, without their keys, to grant from, and
/// how many people have any.
Future<AssistantsSetUp> assistantsSetUp(Session session) async {
  final assistants = assistantsOf(session.serverpod);
  return AssistantsSetUp(
    assistants: [
      for (final assistant in assistants.all)
        AssistantInfo(
          id: assistant.id,
          name: assistant.name,
          protocol: assistant.endpoint.protocol.key,
          host: assistant.endpoint.host,
          model: assistant.endpoint.model,
          images: assistant.images,
          priceInput: assistant.prices?.input,
          priceOutput: assistant.prices?.output,
          effort: _effortOf(assistant.effort),
          maxEffort: _effortOf(assistant.maxEffort),
        ),
    ],
    currency: assistants.currency,
    ownKeys: assistants.ownKeys,
    people: (await _granted(session)).length,
  );
}

/// [assistants] checked as set ([OperatorRefusal.assistantNotSet], D44),
/// and [budget]'s limits as 0 or more ([OperatorRefusal.invalidLimit]).
Set<String> _checked(
  Session session,
  List<String> assistants,
  AssistantLimits budget,
) {
  for (final assistant in assistants) {
    if (_offered(session.serverpod, assistant) == null) {
      _refusedForOperator(OperatorRefusal.assistantNotSet);
    }
  }
  final limits = [
    budget.dailyCostMicros,
    budget.monthlyCostMicros,
    budget.dailyTokens,
    budget.monthlyTokens,
  ];
  if (limits.any((limit) => (limit ?? 0) < 0)) {
    _refusedForOperator(OperatorRefusal.invalidLimit);
  }
  return assistants.toSet();
}

/// Refused ([OperatorRefusal.notFound]) unless every one of [accounts] is
/// known.
Future<void> _knownOrRefused(
  Session session,
  Set<UuidValue> accounts,
  Transaction transaction,
) async {
  // SELECT … FROM "serverpod_auth_core_user" WHERE "id" = ANY($1)
  final known = await AuthUser.db.count(
    session,
    where: (t) => t.id.inSet(accounts),
    transaction: transaction,
  );
  if (known != accounts.length) {
    _refusedForOperator(OperatorRefusal.notFound);
  }
}

/// Grants [person] each of [assistants] they don't have yet, the others'
/// agreements kept.
Future<void> _addGrants(
  Session session,
  UuidValue person,
  Set<String> assistants,
  Transaction transaction,
) async {
  // SELECT … FROM "assistant_grant" WHERE "authUserId" = $1
  final granted = {
    for (final grant in await AssistantGrant.db.find(
      session,
      where: (t) => t.authUserId.equals(person),
      transaction: transaction,
    ))
      grant.assistant,
  };
  final now = clock.now();
  final added = [
    for (final assistant in assistants.difference(granted))
      AssistantGrant(authUserId: person, assistant: assistant, grantedAt: now),
  ];
  if (added.isNotEmpty) {
    // INSERT INTO "assistant_grant" (…) VALUES (…), …
    await AssistantGrant.db.insert(session, added, transaction: transaction);
  }
}

/// Sets [person]'s budget to [limits]; with none, they have none.
Future<void> _setBudget(
  Session session,
  UuidValue person,
  AssistantLimits limits,
  Transaction transaction,
) async {
  final budget = AssistantBudget(
    authUserId: person,
    dailyCostMicros: limits.dailyCostMicros,
    monthlyCostMicros: limits.monthlyCostMicros,
    dailyTokens: limits.dailyTokens,
    monthlyTokens: limits.monthlyTokens,
  );
  final none = [
    budget.dailyCostMicros,
    budget.monthlyCostMicros,
    budget.dailyTokens,
    budget.monthlyTokens,
  ].every((limit) => limit == null);
  switch ((
    await _budgetOf(session, person, transaction: transaction),
    none,
  )) {
    case (final set?, true):
      // DELETE FROM "assistant_budget" WHERE "id" = $1
      await AssistantBudget.db.deleteRow(
        session,
        set,
        transaction: transaction,
      );
    case (final set?, false):
      // UPDATE "assistant_budget" SET … WHERE "id" = $1
      await AssistantBudget.db.updateRow(
        session,
        budget.copyWith(id: set.id),
        transaction: transaction,
      );
    case (null, false):
      // INSERT INTO "assistant_budget" (…) VALUES (…)
      await AssistantBudget.db.insertRow(
        session,
        budget,
        transaction: transaction,
      );
    case (null, true):
      break;
  }
}

/// Grants each of [accounts] each of [assistants] they don't have yet, the
/// agreements of those they have kept, and sets each one's budget to
/// [budget] (D58), all or nothing. Refused for an assistant not set
/// ([OperatorRefusal.assistantNotSet], D44), a limit below 0
/// ([OperatorRefusal.invalidLimit]) and an account unknown
/// ([OperatorRefusal.notFound]).
Future<void> grantAssistants(
  Session session, {
  required List<UuidValue> accounts,
  required List<String> assistants,
  required AssistantLimits budget,
}) async {
  final people = accounts.toSet();
  await _refuseAgents(session, people);
  final granted = _checked(session, assistants, budget);
  await session.db.transaction((transaction) async {
    await _knownOrRefused(session, people, transaction);
    for (final person in people) {
      await _addGrants(session, person, granted, transaction);
      await _setBudget(session, person, budget, transaction);
    }
  });
}

/// Refuses where any of [people] is an agent (Halkyon's ADR 0044, D45),
/// which uses none of the operator's assistants.
Future<void> _refuseAgents(Session session, Set<UuidValue> people) async {
  if ((await AccountRegister.of(
    session.serverpod,
  ).agentOwners(session, people)).isNotEmpty) {
    _refusedForOperator(OperatorRefusal.isAgent);
  }
}

/// Gives [account] exactly [assistants], taking back the others, the
/// agreements of those kept kept, and [budget]; with no assistants, the
/// budget goes too. Refused as [grantAssistants] is.
Future<void> changeAssistants(
  Session session, {
  required UuidValue account,
  required List<String> assistants,
  required AssistantLimits budget,
}) async {
  await _refuseAgents(session, {account});
  final kept = _checked(session, assistants, budget);
  await session.db.transaction((transaction) async {
    await _knownOrRefused(session, {account}, transaction);
    // DELETE FROM "assistant_grant" WHERE "authUserId" = $1
    //   AND NOT ("assistant" = ANY($2))
    await AssistantGrant.db.deleteWhere(
      session,
      where: (t) => kept.isEmpty
          ? t.authUserId.equals(account)
          : t.authUserId.equals(account) & t.assistant.notInSet(kept),
      transaction: transaction,
    );
    await _addGrants(session, account, kept, transaction);
    await _setBudget(
      session,
      account,
      kept.isEmpty ? _limitsOf(null) : budget,
      transaction,
    );
  });
}

/// Takes every assistant back from [account], and their budget; their
/// figures stay until their time. Refused ([OperatorRefusal.notFound]) for
/// one with neither.
Future<void> revokeAssistants(Session session, UuidValue account) async {
  final revoked = await session.db.transaction((transaction) async {
    // DELETE FROM "assistant_grant" WHERE "authUserId" = $1
    final grants = await AssistantGrant.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(account),
      transaction: transaction,
    );
    // DELETE FROM "assistant_budget" WHERE "authUserId" = $1
    final budgets = await AssistantBudget.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(account),
      transaction: transaction,
    );
    return grants.length + budgets.length;
  });
  if (revoked == 0) {
    _refusedForOperator(OperatorRefusal.notFound);
  }
}

/// The people with an assistant granted whose handle starts with [start],
/// whatever its case, by handle, [maxGranteesFound] from [offset] on:
/// those without a handle aren't found.
Future<List<AssistantGrantee>> assistantGrantees(
  Session session, {
  required String start,
  required int offset,
}) async {
  final key = start.trim().toLowerCase();
  final granted = await _granted(session);
  if (!RegExp(r'^[a-z0-9_]*$').hasMatch(key) || granted.isEmpty) {
    return const [];
  }
  // SELECT "authUserId" FROM "public_profile" WHERE "handleKey" LIKE $1
  //   AND "authUserId" = ANY($2) ORDER BY "handleKey" LIMIT 50 OFFSET $3
  final profiles = await PublicProfile.db.find(
    session,
    where: (t) =>
        t.handleKey.like('${key.replaceAll('_', r'\_')}%') &
        t.authUserId.inSet(granted),
    orderBy: (t) => t.handleKey,
    limit: maxGranteesFound,
    offset: max(offset, 0),
  );
  return await _granteesOf(session, [
    for (final profile in profiles) profile.authUserId,
  ]);
}

/// Those of [accounts] with an assistant granted or a budget, in their
/// order.
Future<List<AssistantGrantee>> assistantGranteesOf(
  Session session,
  List<UuidValue> accounts,
) => _granteesOf(session, accounts.toSet().toList());

Future<List<AssistantGrantee>> _granteesOf(
  Session session,
  List<UuidValue> accounts,
) async {
  if (accounts.isEmpty) {
    return const [];
  }
  final people = accounts.toSet();
  final assistants = assistantsOf(session.serverpod);
  // SELECT … FROM "assistant_grant" WHERE "authUserId" = ANY($1)
  final grants = await AssistantGrant.db.find(
    session,
    where: (t) => t.authUserId.inSet(people),
  );
  // SELECT … FROM "assistant_budget" WHERE "authUserId" = ANY($1)
  final budgets = {
    for (final budget in await AssistantBudget.db.find(
      session,
      where: (t) => t.authUserId.inSet(people),
    ))
      budget.authUserId: budget,
  };
  final handles = await _handlesOf(session, people);
  final used = await _usedBy(session, people, clock.now());
  return [
    for (final person in accounts)
      if (grants.any((grant) => grant.authUserId == person) ||
          budgets.containsKey(person))
        AssistantGrantee(
          account: person,
          handle: handles[person],
          assistants:
              [
                for (final grant in grants)
                  if (grant.authUserId == person)
                    AssistantGranted(
                      assistant: grant.assistant,
                      assistantSet: assistants.named(grant.assistant) != null,
                      grantedAt: grant.grantedAt,
                      // Its provider's agreement, by any of their grants
                      // (D66).
                      agreedAt: switch (assistants.named(grant.assistant)) {
                        final setting? => _agreementsOf(
                          grants.where((each) => each.authUserId == person),
                        )[providerOf(setting)],
                        _ => null,
                      },
                    ),
              ]..sort(
                (a, b) => _assistantOrder(assistants, a.assistant, b.assistant),
              ),
          budget: _limitsOf(budgets[person]),
          usedToday: (used[person] ?? _noneUsed).today,
          usedThisMonth: (used[person] ?? _noneUsed).thisMonth,
        ),
  ];
}

/// Everyone's figures of [month]'s UTC month, per person and assistant, by
/// handle, then in the operator's order of assistants.
Future<List<AssistantMonthFigures>> everyonesAssistantFigures(
  Session session,
  DateTime month,
) async {
  final first = utcMonthOf(month);
  // SELECT … FROM "assistant_figures" WHERE "day" >= $1 AND "day" < $2
  final days = await AssistantFigures.db.find(
    session,
    where: (t) =>
        (t.day >= first) & (t.day < DateTime.utc(first.year, first.month + 1)),
  );
  final handles = await _handlesOf(session, {
    for (final day in days) day.authUserId,
  });
  final months = _byMonth(days, handles: handles);
  final assistants = assistantsOf(session.serverpod);
  return months..sort(
    (a, b) => _byPersonAndAssistant(
      assistants,
      (a.handle, a.account, a.assistant),
      (b.handle, b.account, b.assistant),
    ),
  );
}

/// [person]'s own figures, month by month, the latest first, without a
/// handle.
Future<List<AssistantMonthFigures>> ownAssistantFigures(
  Session session,
  UuidValue person,
) async {
  // SELECT … FROM "assistant_figures" WHERE "authUserId" = $1
  final days = await AssistantFigures.db.find(
    session,
    where: (t) => t.authUserId.equals(person),
  );
  final assistants = assistantsOf(session.serverpod);
  return _byMonth(days, handles: const {})..sort((a, b) {
    final byMonth = b.month.compareTo(a.month);
    return byMonth != 0
        ? byMonth
        : _assistantOrder(assistants, a.assistant, b.assistant);
  });
}

/// [days] added up per person, assistant and UTC month.
List<AssistantMonthFigures> _byMonth(
  List<AssistantFigures> days, {
  required Map<UuidValue, String> handles,
}) {
  final months = <(UuidValue, String, DateTime), AssistantMonthFigures>{};
  for (final day in days) {
    final key = (day.authUserId, day.assistant, utcMonthOf(day.day));
    final sum = months[key];
    months[key] = AssistantMonthFigures(
      account: day.authUserId,
      handle: handles[day.authUserId],
      assistant: day.assistant,
      month: key.$3,
      requests: (sum?.requests ?? 0) + day.requests,
      inputTokens: (sum?.inputTokens ?? 0) + day.inputTokens,
      outputTokens: (sum?.outputTokens ?? 0) + day.outputTokens,
      costMicros: (sum?.costMicros ?? 0) + day.costMicros,
    );
  }
  return months.values.toList();
}

/// [accounts]' handles, by account; those without one left out.
Future<Map<UuidValue, String>> _handlesOf(
  Session session,
  Set<UuidValue> accounts,
) async {
  if (accounts.isEmpty) {
    return const {};
  }
  // SELECT … FROM "public_profile" WHERE "authUserId" = ANY($1)
  return {
    for (final profile in await PublicProfile.db.find(
      session,
      where: (t) => t.authUserId.inSet(accounts),
    ))
      profile.authUserId: profile.handle,
  };
}

/// By handle, whatever its case (those without one last, by account), then
/// [_assistantOrder].
int _byPersonAndAssistant(
  Assistants assistants,
  (String?, UuidValue, String) a,
  (String?, UuidValue, String) b,
) {
  final byHandle = switch ((a.$1, b.$1)) {
    (final x?, final y?) => x.toLowerCase().compareTo(y.toLowerCase()),
    (_?, null) => -1,
    (null, _?) => 1,
    (null, null) => 0,
  };
  if (byHandle != 0) {
    return byHandle;
  }
  final byAccount = a.$2.uuid.compareTo(b.$2.uuid);
  return byAccount != 0 ? byAccount : _assistantOrder(assistants, a.$3, b.$3);
}

/// In the operator's order, those set no more after, by ID.
int _assistantOrder(Assistants assistants, String a, String b) {
  int place(String id) {
    final index = assistants.all.indexWhere((assistant) => assistant.id == id);
    return index < 0 ? assistants.all.length : index;
  }

  final byPlace = place(a).compareTo(place(b));
  return byPlace != 0 ? byPlace : a.compareTo(b);
}

/// Forgets the figures of the days before the [assistantFiguresMonths] UTC
/// months up to [now] (D41), and returns how many days went. Daily, with the
/// pruning.
Future<int> forgetOldAssistantFigures(
  Session session, {
  required DateTime now,
}) async {
  final month = utcMonthOf(now);
  // DELETE FROM "assistant_figures" WHERE "day" < $1
  final forgotten = await AssistantFigures.db.deleteWhere(
    session,
    where: (t) =>
        t.day <
        DateTime.utc(month.year, month.month - (assistantFiguresMonths - 1)),
  );
  return forgotten.length;
}

/// Deletes [person]'s grants, budget and figures, with the account
/// (`deletePerson`).
Future<void> deleteAssistantDataOf(
  Session session,
  UuidValue person, {
  required Transaction transaction,
}) async {
  // DELETE FROM "assistant_grant" WHERE "authUserId" = $1
  await AssistantGrant.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(person),
    transaction: transaction,
  );
  // DELETE FROM "assistant_budget" WHERE "authUserId" = $1
  await AssistantBudget.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(person),
    transaction: transaction,
  );
  // DELETE FROM "assistant_figures" WHERE "authUserId" = $1
  await AssistantFigures.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(person),
    transaction: transaction,
  );
}
