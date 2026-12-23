import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/assistant/bloc/assistant_grant_cubit.dart';
import 'package:halkyone_app/src/assistant/bloc/assistant_use_cubit.dart';
import 'package:halkyone_app/src/assistant/model/assistant_amount.dart';
import 'package:halkyone_app/src/assistant/model/assistant_grant.dart';
import 'package:halkyone_app/src/assistant/model/assistant_offer.dart';
import 'package:halkyone_app/src/assistant/model/assistant_provider.dart';
import 'package:halkyone_app/src/assistant/widget/assistant_provider_view.dart';
import 'package:halkyone_app/src/assistant/widget/assistant_use_view.dart';
import 'package:halkyone_app/src/assistant/widget/assistant_words.dart';
import 'package:halkyone_app/src/operator/bloc/operator_list_cubit.dart';
import 'package:halkyone_app/src/operator/bloc/operator_overview_cubit.dart';
import 'package:halkyone_app/src/operator/model/operated_account.dart';
import 'package:halkyone_app/src/operator/widget/account_suggestion_field.dart';
import 'package:halkyone_app/src/operator/widget/instance_operator_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

typedef _Grantees = OperatorListCubit<AssistantGrantee>;
typedef _GranteesState = OperatorListState<AssistantGrantee>;

/// The operator's assistants (Halkyon's ADR 0021, points 2, 6 and 8,
/// D58 to D62): those set up, by provider, with their efforts and whether
/// they have prices; granting several to several people at once; the
/// people granted, found by the start of their handle and read a page at
/// a time, each with their assistants and budget, changed or taken back;
/// and everyone's use by month. [OperatorOverviewCubit] above it holds the
/// assistants set.
class const AssistantGrantsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final assistants = AppScope.of(context).assistantOperators;
    return BlocProvider(
      create: (context) => _Grantees(
        (query, offset) => assistants.grantees(query, offset: offset),
        (grantee) => grantee.account,
      )..load(),
      child: const _GrantsView(),
    );
  }
}

class const _GrantsView() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final setUp = context.watch<OperatorOverviewCubit>().state.setUp;
    return BlocConsumer<_Grantees, _GranteesState>(
      listenWhen: (previous, current) =>
          current.problem != null && current.problem != previous.problem,
      listener: (context, state) =>
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(content: Text(operatorProblemText(l10n, state.problem))),
          ),
      builder: (context, state) => OperatorPage(
        title: l10n.assistantGrantsTitle,
        onNearEnd: () => unawaited(context.read<_Grantees>().more()),
        children: [
          _SetUpCard(setUp),
          const SizedBox(height: 12),
          _PeopleCard(state: state, setUp: setUp),
        ],
      ),
    );
  }
}

/// The assistants set up, by provider; granting them; everyone's use.
class const _SetUpCard(final AssistantsSetUp setUp) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return SectionCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: dividedTiles([
          for (final (provider, assistants) in byProvider(
            setUp.assistants,
            (assistant) => assistant.host,
          ))
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ProviderLabel(provider),
                  ),
                  for (final assistant in assistants)
                    ListTile(
                      leading: Icon(
                        LucideIcons.sparkles,
                        color: providerColor(provider),
                      ),
                      title: Text(assistant.name),
                      subtitle: Text(_aboutSetUp(l10n, assistant)),
                    ),
                ],
              ),
            ),
          if (setUp.assistants.isEmpty)
            ListTile(title: Text(l10n.assistantSetCount(0))),
          ListTile(
            leading: const Icon(LucideIcons.plus),
            title: Text(l10n.assistantGrant),
            enabled: setUp.assistants.isNotEmpty,
            onTap: () async {
              final grantees = context.read<_Grantees>();
              if (await showAssistantGrantSheet(context, setUp: setUp)) {
                await grantees.load();
              }
            },
          ),
          ListTile(
            leading: const Icon(LucideIcons.chartColumn),
            title: Text(l10n.assistantUseByMonth),
            trailing: const Icon(LucideIcons.chevronRight),
            onTap: () => unawaited(_showUse(context, setUp)),
          ),
        ]),
      ),
    );
  }

  /// Its model, its effort (D63), and that a budget counts only its tokens
  /// where it has no prices (D59).
  static String _aboutSetUp(
    HalkyonAppLocalizations l10n,
    SetUpAssistant assistant,
  ) => [
    l10n.assistantModelAt(assistant.model, assistant.host),
    if ((assistant.effort, assistant.maxEffort)
        case (
          final effort?,
          final most?,
        )
        when most != effort)
      l10n.assistantEffortSetUp(
        assistantEffortText(l10n, effort),
        assistantEffortText(l10n, most),
      )
    else if (assistant.effort case final effort?)
      l10n.assistantEffortFixed(assistantEffortText(l10n, effort)),
    if (!assistant.priced) l10n.assistantUnpriced,
  ].join(' · ');

  Future<void> _showUse(BuildContext context, AssistantsSetUp setUp) {
    final operators = AppScope.of(context).assistantOperators;
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => BlocProvider(
          create: (context) => AssistantUseCubit(operators.figures)..show(),
          child: _UseScreen(setUp),
        ),
      ),
    );
  }
}

/// The people granted assistants, found by the start of their handle.
class const _PeopleCard({
  required final _GranteesState state,
  required final AssistantsSetUp setUp,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final tiles = [
      for (final grantee in state.items)
        _GranteeTile(grantee, state: state, setUp: setUp),
    ];
    return SectionCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: TextField(
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l10n.assistantPeopleTitle,
                prefixText: '@',
                prefixIcon: const Icon(LucideIcons.search),
              ),
              onChanged: (query) =>
                  unawaited(context.read<_Grantees>().find(query)),
            ),
          ),
          ...dividedTiles([
            if (state.loading)
              const OperatorLoadingMore()
            else if (state.unreadable case final failed?)
              ListTile(title: Text(operatorProblemText(l10n, failed)))
            else if (tiles.isEmpty)
              ListTile(
                title: Text(
                  state.query.trim().isEmpty
                      ? l10n.assistantGrantsNone
                      : l10n.assistantGranteesFoundNone,
                ),
              )
            else
              ...tiles,
          ]),
          if (state.loadingMore) const OperatorLoadingMore(),
        ],
      ),
    );
  }
}

class const _GranteeTile(
  final AssistantGrantee grantee, {
  required final _GranteesState state,
  required final AssistantsSetUp setUp,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final notAgreed = grantee.grants
        .where((grant) => grant.assistantSet && grant.agreedAt == null)
        .length;
    return ListTile(
      leading: const Icon(LucideIcons.user),
      title: Text(operatorHandleText(l10n, grantee.handle)),
      subtitle: Text(
        [
          [
            for (final grant in grantee.grants)
              switch (setUp.named(grant.assistant)) {
                final assistant? when grant.assistantSet => assistant.name,
                _ => l10n.assistantNameUnset(grant.assistant),
              },
          ].join(', '),
          ...assistantLeftLines(
            context,
            grantee.left,
            currency: setUp.currency,
          ),
          if (notAgreed > 0) l10n.assistantNotAgreedCount(notAgreed),
        ].join('\n'),
      ),
      trailing: state.busy == grantee.account
          ? const ButtonLoadingIndicator()
          : PopupMenuButton<_GranteeAction>(
              icon: const Icon(LucideIcons.ellipsisVertical),
              enabled: state.busy == null,
              onSelected: (action) => unawaited(_act(context, action)),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: _GranteeAction.change,
                  child: Text(l10n.assistantGrantChange),
                ),
                PopupMenuItem(
                  value: _GranteeAction.revoke,
                  child: Text(l10n.assistantRevoke),
                ),
              ],
            ),
      onTap: state.busy == null
          ? () => unawaited(_act(context, _GranteeAction.change))
          : null,
    );
  }

  Future<void> _act(BuildContext context, _GranteeAction action) async {
    final l10n = HalkyonAppLocalizations.of(context);
    final cubit = context.read<_Grantees>();
    final assistants = AppScope.of(context).assistantOperators;
    switch (action) {
      case _GranteeAction.change:
        if (await showAssistantGrantSheet(
          context,
          setUp: setUp,
          grantee: grantee,
        )) {
          // As the instance has them now; gone, where none is left.
          await cubit.act(
            grantee.account,
            Future<void>.value,
            after: (grantee, failed) async =>
                (await assistants.granteesOf([grantee.account])).firstOrNull,
          );
        }
      case _GranteeAction.revoke:
        if (await confirmDestructiveAction(
          context,
          title: l10n.assistantRevokeAllTitle,
          message: l10n.assistantRevokeMessage,
          confirmLabel: l10n.assistantRevoke,
        )) {
          await cubit.act(
            grantee.account,
            () => assistants.revoke(grantee.account),
            after: (grantee, failed) =>
                failed == null || failed.problem == OperatorProblem.notFound
                ? null
                : grantee,
          );
        }
    }
  }
}

enum _GranteeAction() {
  change,
  revoke,
}

/// Opens the sheet granting assistants of [setUp] to several people at
/// once, [accounts] among them at first, or changing [grantee]'s
/// assistants and budget; whether anything was saved.
Future<bool> showAssistantGrantSheet(
  BuildContext context, {
  required AssistantsSetUp setUp,
  List<OperatedAccount> accounts = const [],
  AssistantGrantee? grantee,
}) async {
  final operators = AppScope.of(context).assistantOperators;
  final saved = await showAdaptiveSheet<bool>(
    context,
    swipeable: false,
    builder: (context) => BlocProvider(
      create: (context) => AssistantGrantCubit(
        operators,
        setUp: setUp,
        accounts: accounts,
        grantee: grantee,
      ),
      child: _GrantSheet(setUp),
    ),
  );
  return saved ?? false;
}

class const _GrantSheet(final AssistantsSetUp setUp) extends StatefulWidget {
  @override
  State<_GrantSheet> createState() => _GrantSheetState();
}

/// A budget's field: what it limits, in which unit, and its text.
final class _Limit(
  final AssistantLimitUnit unit,
  final bool daily,
  final int? limit,
) {
  late final field = TextEditingController(text: limitText(limit, unit));

  /// Whether what was typed isn't a number, once saving was asked.
  bool invalid = false;

  /// What was typed, in the unit's amounts; null for no limit; refused as
  /// [invalid].
  int? read() {
    try {
      invalid = false;
      return limitFromText(field.text, unit);
    } on FormatException {
      invalid = true;
      return null;
    }
  }
}

class _GrantSheetState() extends State<_GrantSheet> {
  late final AssistantGrantee? _grantee = context
      .read<AssistantGrantCubit>()
      .state
      .grantee;
  late final _budget = _grantee?.budget ?? AssistantBudget.none;
  late final _moneyDaily = _Limit(
    AssistantLimitUnit.money,
    true,
    _budget.dailyCostMicros,
  );
  late final _moneyMonthly = _Limit(
    AssistantLimitUnit.money,
    false,
    _budget.monthlyCostMicros,
  );
  late final _tokensDaily = _Limit(
    AssistantLimitUnit.tokens,
    true,
    _budget.dailyTokens,
  );
  late final _tokensMonthly = _Limit(
    AssistantLimitUnit.tokens,
    false,
    _budget.monthlyTokens,
  );

  List<_Limit> get _limits => [
    _moneyDaily,
    _moneyMonthly,
    _tokensDaily,
    _tokensMonthly,
  ];

  @override
  void dispose() {
    for (final limit in _limits) {
      limit.field.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final budget = AssistantBudget(
      dailyCostMicros: _moneyDaily.read(),
      monthlyCostMicros: _moneyMonthly.read(),
      dailyTokens: _tokensDaily.read(),
      monthlyTokens: _tokensMonthly.read(),
    );
    setState(() {});
    if (_limits.any((limit) => limit.invalid)) {
      return;
    }
    final navigator = Navigator.of(context);
    if (await context.read<AssistantGrantCubit>().save(budget)) {
      navigator.pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<AssistantGrantCubit>().state;
    final setUp = widget.setUp;
    final grantee = state.grantee;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final heading = theme.textTheme.titleSmall;
    final priced = setUp.assistants.any((assistant) => assistant.priced);
    final unset = [
      for (final grant in grantee?.grants ?? const <AssistantGrant>[])
        if (!grant.assistantSet || setUp.named(grant.assistant) == null)
          grant.assistant,
    ];
    return SheetScaffold(
      title: grantee == null
          ? l10n.assistantGrant
          : operatorHandleText(l10n, grantee.handle),
      busy: state.busy,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (grantee == null) ...[
            ExplainedTitle(
              l10n.assistantPeopleTitle,
              help: l10n.assistantGrantNote,
              style: heading,
            ),
            const SizedBox(height: 8),
            if (state.accounts.isNotEmpty) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final account in state.accounts)
                    InputChip(
                      label: Text(operatorHandleText(l10n, account.handle)),
                      onDeleted: state.busy
                          ? null
                          : () => context.read<AssistantGrantCubit>().remove(
                              account.id,
                            ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            AccountSuggestionField(
              suggest: AppScope.of(context).assistantOperators.grantable,
              exclude: {for (final account in state.accounts) account.id},
              clearOnPick: true,
              autofocus: state.accounts.isEmpty,
              enabled: !state.busy,
              onPicked: (account) =>
                  context.read<AssistantGrantCubit>().add(account),
            ),
            const SizedBox(height: 16),
          ],
          Text(l10n.assistantGrantsTitle, style: heading),
          for (final (provider, assistants) in byProvider(
            setUp.assistants,
            (assistant) => assistant.host,
          ))
            _ProviderChoice(
              provider: provider,
              assistants: assistants,
              chosen: state.chosen,
              enabled: !state.busy,
            ),
          if (unset.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              l10n.assistantGrantUnsetDropped(unset.join(', ')),
              style: muted,
            ),
          ],
          const SizedBox(height: 16),
          ExplainedTitle(
            l10n.assistantGrantBudget,
            help: [
              l10n.assistantGrantLimitHelper,
              if (priced) l10n.assistantGrantMoneyNote,
            ].join(' '),
            style: heading,
          ),
          const SizedBox(height: 8),
          if (priced)
            _LimitRow(
              daily: _moneyDaily,
              monthly: _moneyMonthly,
              suffix: setUp.currency,
              enabled: !state.busy,
            ),
          _LimitRow(
            daily: _tokensDaily,
            monthly: _tokensMonthly,
            suffix: null,
            enabled: !state.busy,
          ),
          if (grantee == null && state.replaced.isNotEmpty) ...[
            const SizedBox(height: 16),
            _Replaced(state.replaced, currency: setUp.currency),
          ],
          if (state.refused case final refused?) ...[
            const SizedBox(height: 8),
            Text(
              operatorProblemText(l10n, refused),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
        ],
      ),
      footer: FilledButton(
        onPressed: state.canSave ? () => unawaited(_save()) : null,
        child: Text(
          grantee == null
              ? l10n.assistantGrantSave
              : MaterialLocalizations.of(context).saveButtonLabel,
        ),
      ),
    );
  }
}

/// A provider's assistants to choose, each, or all at once by the
/// provider's own box, ticked in its colour.
class const _ProviderChoice({
  required final AssistantProvider provider,
  required final List<SetUpAssistant> assistants,
  required final Set<String> chosen,
  required final bool enabled,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final color = providerColor(provider);
    final ids = [for (final assistant in assistants) assistant.id];
    final count = ids.where(chosen.contains).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          tristate: true,
          activeColor: color,
          value: switch (count) {
            0 => false,
            _ when count == ids.length => true,
            _ => null,
          },
          enabled: enabled,
          title: ProviderLabel(provider),
          onChanged: (_) => context.read<AssistantGrantCubit>().chooseAll(
            ids,
            on: count < ids.length,
          ),
        ),
        for (final assistant in assistants)
          CheckboxListTile(
            contentPadding: const EdgeInsetsDirectional.only(start: 32),
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: color,
            value: chosen.contains(assistant.id),
            enabled: enabled,
            title: Text(assistant.name),
            subtitle: Text(
              l10n.assistantModelAt(assistant.model, assistant.host),
            ),
            onChanged: (on) => context.read<AssistantGrantCubit>().choose(
              assistant.id,
              on: on ?? false,
            ),
          ),
      ],
    );
  }
}

/// A day's and a month's limit side by side, in [suffix] (tokens where
/// null).
class const _LimitRow({
  required final _Limit daily,
  required final _Limit monthly,
  required final String? suffix,
  required final bool enabled,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    Widget field(_Limit limit) => Expanded(
      child: TextField(
        controller: limit.field,
        enabled: enabled,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: switch ((limit.unit, limit.daily)) {
            (AssistantLimitUnit.money, true) => l10n.assistantGrantMoneyDaily,
            (AssistantLimitUnit.money, false) =>
              l10n.assistantGrantMoneyMonthly,
            (AssistantLimitUnit.tokens, true) => l10n.assistantGrantTokensDaily,
            (AssistantLimitUnit.tokens, false) =>
              l10n.assistantGrantTokensMonthly,
          },
          suffixText: suffix,
          errorText: limit.invalid ? l10n.assistantGrantLimitInvalid : null,
          errorMaxLines: 2,
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [field(daily), const SizedBox(width: 12), field(monthly)],
      ),
    );
  }
}

/// The people whose budget a grant replaces, each with theirs now.
class const _Replaced(
  final List<AssistantGrantee> replaced, {
  required final String currency,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: theme.colorScheme.onTertiaryContainer),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.assistantGrantReplaces(replaced.length)),
              const SizedBox(height: 4),
              for (final grantee in replaced)
                Text(
                  '${operatorHandleText(l10n, grantee.handle)}: '
                  '${assistantBudgetText(context, grantee.budget, currency: currency)}',
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Everyone's use by month, as the operator's screen opens it.
class const _UseScreen(final AssistantsSetUp _set) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => OperatorPage(
    title: HalkyonAppLocalizations.of(context).assistantUseTitle,
    children: [
      SectionCard(
        child: AssistantUseView(
          names: {
            for (final assistant in _set.assistants)
              assistant.id: assistant.name,
          },
          currency: _set.currency,
          byPerson: true,
        ),
      ),
    ],
  );
}
