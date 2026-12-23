import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/assistant/widget/assistant_grants_screen.dart';
import 'package:halkyone_app/src/operator/bloc/operator_list_cubit.dart';
import 'package:halkyone_app/src/operator/bloc/operator_overview_cubit.dart';
import 'package:halkyone_app/src/operator/model/operated_account.dart';
import 'package:halkyone_app/src/operator/widget/account_suggestion_field.dart';
import 'package:halkyone_app/src/operator/widget/instance_operator_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

typedef _Accounts = OperatorListCubit<OperatedAccount>;
typedef _AccountsState = OperatorListState<OperatedAccount>;

String _idOf(OperatedAccount account) => account.id;

/// An account taken off a list after [failed], unless it failed for
/// another reason than its being gone ([OperatorProblem.notFound]).
OperatedAccount? _goneUnless(OperatedAccount account, OperatorFailed? failed) =>
    failed == null || failed.problem == OperatorProblem.notFound
    ? null
    : account;

/// Says the list's last problem in a snack bar, its [builder] below.
class const _ProblemListener({
  required final Widget Function(_AccountsState) builder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocConsumer<_Accounts, _AccountsState>(
    listenWhen: (previous, current) =>
        current.problem != null && current.problem != previous.problem,
    listener: (context, state) =>
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(
              operatorProblemText(
                HalkyonAppLocalizations.of(context),
                state.problem,
              ),
            ),
          ),
        ),
    builder: (context, state) => builder(state),
  );
}

/// A list's rows in a card, or [empty] for none, and the row of its next
/// page while it is read.
class const _ListCard({
  required final _AccountsState state,
  required final List<Widget> tiles,
  required final String empty,
  final Widget? top,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SectionCard(
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?top,
        ...dividedTiles([
          if (tiles.isEmpty) ListTile(title: Text(empty)) else ...tiles,
        ]),
        if (state.loadingMore) const OperatorLoadingMore(),
      ],
    ),
  );
}

/// The accounts that wait for the operator (Halkyon's ADR 0021, D21,
/// D33, D62), the longest waiting first, a page at a time as the list is
/// scrolled: each approved once its person confirmed the words read out to
/// them, or refused, and taken off the list.
class const WaitingScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final operators = AppScope.of(context).instanceOperators;
    return BlocProvider(
      create: (context) => _Accounts(
        (query, offset) => operators.waiting(offset: offset),
        _idOf,
      )..load(),
      child: const _WaitingView(),
    );
  }
}

class const _WaitingView() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return _ProblemListener(
      builder: (state) => OperatorPage(
        title: l10n.operatorWaitingTitle,
        onNearEnd: () => unawaited(context.read<_Accounts>().more()),
        children: [
          if (state.loading)
            const OperatorLoading()
          else if (state.unreadable case final failed?)
            OperatorUnreadable(
              failed,
              onRetry: () => unawaited(context.read<_Accounts>().load()),
            )
          else
            _ListCard(
              state: state,
              empty: l10n.operatorNobodyWaits,
              tiles: [
                for (final account in state.items)
                  ListTile(
                    leading: Icon(operatorAccountIcon(account)),
                    title: Text(operatorHandleText(l10n, account.handle)),
                    subtitle: Text(
                      account.suspended
                          ? l10n.operatorSuspendedSince(
                              operatorDay(context, account.waitingSince!),
                            )
                          : l10n.operatorNewSince(
                              operatorDay(context, account.waitingSince!),
                            ),
                    ),
                    trailing: state.busy == account.id
                        ? const ButtonLoadingIndicator()
                        : const Icon(LucideIcons.chevronRight),
                    onTap: state.busy == null
                        ? () => unawaited(_review(context, account))
                        : null,
                  ),
              ],
            ),
        ],
      ),
    );
  }

  /// The account's words to read out, then approved, or refused after
  /// asking.
  Future<void> _review(BuildContext context, OperatedAccount account) async {
    final l10n = HalkyonAppLocalizations.of(context);
    final cubit = context.read<_Accounts>();
    final operators = AppScope.of(context).instanceOperators;
    final theme = Theme.of(context);
    final choice = await showDialog<_Choice>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(operatorHandleText(l10n, account.handle)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.waitMatchingCode,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                for (final word in account.words ?? const <String>[])
                  Text(word, style: theme.textTheme.titleLarge),
              ],
            ),
            const SizedBox(height: 16),
            Text(l10n.operatorApproveNote),
          ],
        ),
        actions: [
          if (!account.suspended)
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
              onPressed: () => Navigator.of(context).pop(_Choice.refuse),
              child: Text(l10n.operatorRefuse),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(_Choice.approve),
            child: Text(l10n.operatorApprove),
          ),
        ],
      ),
    );
    if (!context.mounted) {
      return;
    }
    switch (choice) {
      case _Choice.approve:
        await cubit.act(
          account.id,
          () => operators.approve(account.id),
          after: _goneUnless,
        );
      case _Choice.refuse:
        if (await confirmDestructiveAction(
          context,
          title: l10n.operatorRefuseTitle,
          message: l10n.operatorRefuseMessage,
          confirmLabel: l10n.operatorRefuse,
        )) {
          await cubit.act(
            account.id,
            () => operators.refuse(account.id),
            after: _goneUnless,
          );
        }
      case null:
    }
  }
}

enum _Choice() {
  approve,
  refuse,
}

/// Who operates the instance (Halkyon's ADR 0021, D22), the role
/// taken back, and an operator named by a handle suggested as it is typed
/// (D61). Read whole: an instance has a few.
class const OperatorsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final operators = AppScope.of(context).instanceOperators;
    return BlocProvider(
      create: (context) => _Accounts(
        // One page: everyone the instance gives.
        (query, offset) async =>
            offset == 0 ? await operators.operators() : const [],
        _idOf,
      )..load(),
      child: const _OperatorsView(),
    );
  }
}

class const _OperatorsView() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return _ProblemListener(
      builder: (state) => OperatorPage(
        title: l10n.operatorOperatorsTitle,
        children: [
          if (state.loading)
            const OperatorLoading()
          else if (state.unreadable case final failed?)
            OperatorUnreadable(
              failed,
              onRetry: () => unawaited(context.read<_Accounts>().load()),
            )
          else
            _ListCard(
              state: state,
              // Never shown: the row naming an operator is always there.
              empty: '',
              tiles: [
                for (final operator in state.items)
                  ListTile(
                    leading: const Icon(LucideIcons.shieldCheck),
                    title: Text(operatorHandleText(l10n, operator.handle)),
                    trailing: state.busy == operator.id
                        ? const ButtonLoadingIndicator()
                        : TextButton(
                            onPressed: state.busy == null
                                ? () => unawaited(_takeBack(context, operator))
                                : null,
                            child: Text(l10n.operatorTakeBack),
                          ),
                  ),
                ListTile(
                  leading: const Icon(LucideIcons.plus),
                  title: Text(l10n.operatorAppoint),
                  onTap: state.busy == null
                      ? () => unawaited(_appoint(context))
                      : null,
                ),
              ],
            ),
        ],
      ),
    );
  }

  /// Takes the role back from [operator], after asking.
  Future<void> _takeBack(BuildContext context, OperatedAccount operator) async {
    final l10n = HalkyonAppLocalizations.of(context);
    final cubit = context.read<_Accounts>();
    final operators = AppScope.of(context).instanceOperators;
    if (await confirmDestructiveAction(
      context,
      title: l10n.operatorTakeBackTitle,
      message: l10n.operatorTakeBackMessage,
      confirmLabel: l10n.operatorTakeBack,
    )) {
      await cubit.act(
        operator.id,
        () => operators.takeBack(operator.id),
        after: (operator, failed) => failed == null ? null : operator,
      );
    }
  }

  /// Names the account picked an operator, then reads who operates anew.
  Future<void> _appoint(BuildContext context) async {
    final cubit = context.read<_Accounts>();
    final operators = AppScope.of(context).instanceOperators;
    final picked = await showDialog<OperatedAccount>(
      context: context,
      builder: (context) => const _AppointDialog(),
    );
    if (picked?.handle case final handle?) {
      await cubit.act(
        picked!.id,
        () => operators.appoint(handle),
        after: (operator, failed) => operator,
      );
      if (cubit.state.problem == null) {
        await cubit.load();
      }
    }
  }
}

/// Asks for the account to name an operator: one of those its handle
/// suggests, as it is typed.
class const _AppointDialog() extends StatefulWidget {
  @override
  State<_AppointDialog> createState() => _AppointDialogState();
}

class _AppointDialogState() extends State<_AppointDialog> {
  OperatedAccount? _picked;

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.operatorAppoint),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.operatorAppointMessage),
              const SizedBox(height: 16),
              AccountSuggestionField(
                suggest: AppScope.of(context).instanceOperators.appointable,
                autofocus: true,
                onPicked: (account) => setState(() => _picked = account),
                onMatch: (account) => setState(() => _picked = account),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: switch (_picked) {
            final picked? => () => Navigator.of(context).pop(picked),
            null => null,
          },
          child: Text(l10n.operatorAppointConfirm),
        ),
      ],
    );
  }
}

/// Every account of the instance (Halkyon's ADR 0021, D23, D62), by
/// handle, found by its start, a page at a time as the list is scrolled:
/// suspended, named operators, or granted assistants, each changed in its
/// place.
class const AccountsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final operators = AppScope.of(context).instanceOperators;
    return BlocProvider(
      create: (context) => _Accounts(
        (query, offset) =>
            operators.accountsStartingWith(query, offset: offset),
        _idOf,
      )..load(),
      child: const _AccountsView(),
    );
  }
}

class const _AccountsView() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    // Whether an assistant can be granted from an account's menu.
    final granting = context.select<OperatorOverviewCubit, bool>(
      (cubit) => cubit.state.setUp.assistants.isNotEmpty,
    );
    return _ProblemListener(
      builder: (state) => OperatorPage(
        title: l10n.operatorAccountsTitle,
        onNearEnd: () => unawaited(context.read<_Accounts>().more()),
        children: [
          _ListCard(
            state: state,
            empty: l10n.operatorFoundNone,
            top: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: TextField(
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: l10n.operatorHandle,
                  prefixText: '@',
                  prefixIcon: const Icon(LucideIcons.search),
                ),
                onChanged: (query) =>
                    unawaited(context.read<_Accounts>().find(query)),
              ),
            ),
            tiles: [
              if (state.loading)
                const OperatorLoadingMore()
              else if (state.unreadable case final failed?)
                ListTile(title: Text(operatorProblemText(l10n, failed)))
              else
                for (final account in state.items)
                  _AccountTile(account, state: state, granting: granting),
            ],
          ),
        ],
      ),
    );
  }
}

class const _AccountTile(
  final OperatedAccount account, {
  required final _AccountsState state,
  required final bool granting,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final actions = [
      if (!account.waits && !account.isOperator) _Action.suspend,
      if (!account.isOperator && account.handle != null) _Action.appoint,
      if (granting && account.handle != null && !account.waits) _Action.grant,
    ];
    return ListTile(
      leading: Icon(operatorAccountIcon(account)),
      title: Text(operatorHandleText(l10n, account.handle)),
      subtitle: Text(
        [
          l10n.operatorMadeOn(operatorDay(context, account.since)),
          if (account.isOperator) l10n.operatorIsOperator,
          if (account.suspended)
            l10n.operatorIsSuspended
          else if (account.waits)
            l10n.operatorIsWaiting,
        ].join(' · '),
      ),
      trailing: state.busy == account.id
          ? const ButtonLoadingIndicator()
          : actions.isEmpty
          ? null
          : PopupMenuButton<_Action>(
              icon: const Icon(LucideIcons.ellipsisVertical),
              enabled: state.busy == null,
              onSelected: (action) => unawaited(_act(context, action)),
              itemBuilder: (context) => [
                for (final action in actions)
                  PopupMenuItem(
                    value: action,
                    child: Text(switch (action) {
                      _Action.suspend => l10n.operatorSuspend,
                      _Action.appoint => l10n.operatorMakeOperator,
                      _Action.grant => l10n.assistantGrant,
                    }),
                  ),
              ],
            ),
    );
  }

  Future<void> _act(BuildContext context, _Action action) async {
    final l10n = HalkyonAppLocalizations.of(context);
    final cubit = context.read<_Accounts>();
    final operators = AppScope.of(context).instanceOperators;
    switch (action) {
      case _Action.suspend:
        if (await confirmDestructiveAction(
          context,
          title: l10n.operatorSuspendTitle,
          message: l10n.operatorSuspendMessage,
          confirmLabel: l10n.operatorSuspend,
        )) {
          await cubit.act(
            account.id,
            () => operators.suspend(account.id),
            // As the instance has it now: waiting, suspended.
            after: (account, failed) => failed != null
                ? account
                : OperatedAccount(
                    id: account.id,
                    handle: account.handle,
                    since: account.since,
                    waitingSince: clock.now(),
                    suspended: true,
                  ),
          );
        }
      case _Action.appoint:
        await cubit.act(
          account.id,
          () => operators.appoint(account.handle!),
          // An operator now, approved with it where it waited.
          after: (account, failed) => failed != null
              ? account
              : OperatedAccount(
                  id: account.id,
                  handle: account.handle,
                  since: account.since,
                  isOperator: true,
                ),
        );
      case _Action.grant:
        await showAssistantGrantSheet(
          context,
          setUp: context.read<OperatorOverviewCubit>().state.setUp,
          accounts: [account],
        );
    }
  }
}

enum _Action() {
  suspend,
  appoint,
  grant,
}
