import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/assistant/widget/assistant_grants_screen.dart';
import 'package:halkyone_app/src/operator/bloc/operator_overview_cubit.dart';
import 'package:halkyone_app/src/operator/model/operated_account.dart';
import 'package:halkyone_app/src/operator/widget/operator_screens.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Opens [InstanceOperatorScreen] above the screen at [context].
Future<void> showInstanceOperatorScreen(BuildContext context) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => const InstanceOperatorScreen(),
      ),
    );

/// What the instance's operator does there (Halkyon's ADR 0021, D21
/// to D24, D62), as an overview with a row for each list, each its own
/// screen: the accounts that wait, approved or refused; who operates;
/// every account, found by the start of its handle; and the assistants
/// granted (step 2). However many wait, the assistants are a row away.
/// Never an account's content: only what the instance knows of it.
class const InstanceOperatorScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => OperatorOverviewCubit(
      AppScope.of(context).instanceOperators,
      AppScope.of(context).assistantOperators,
    )..load(),
    child: const _OverviewView(),
  );
}

class const _OverviewView() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final state = context.watch<OperatorOverviewCubit>().state;
    final counts = state.counts;
    return OperatorPage(
      title: l10n.operatorTitle,
      children: [
        if (state.loading)
          const OperatorLoading()
        else if (state.unreadable case final failed?)
          OperatorUnreadable(
            failed,
            onRetry: () =>
                unawaited(context.read<OperatorOverviewCubit>().load()),
          )
        else
          SectionCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: dividedTiles([
                ListTile(
                  leading: const Icon(LucideIcons.userPlus),
                  title: Text(l10n.operatorWaitingTitle),
                  subtitle: Text(l10n.operatorWaitingCount(counts.waiting)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (counts.waiting > 0) ...[
                        CountBadge(count: counts.waiting),
                        const SizedBox(width: 8),
                      ],
                      const Icon(LucideIcons.chevronRight),
                    ],
                  ),
                  onTap: () => _open(context, const WaitingScreen()),
                ),
                ListTile(
                  leading: const Icon(LucideIcons.shieldCheck),
                  title: Text(l10n.operatorOperatorsTitle),
                  subtitle: Text(l10n.operatorOperatorsCount(counts.operators)),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => _open(context, const OperatorsScreen()),
                ),
                ListTile(
                  leading: const Icon(LucideIcons.users),
                  title: Text(l10n.operatorAccountsTitle),
                  subtitle: Text(l10n.operatorAccountsCount(counts.accounts)),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => _open(context, const AccountsScreen()),
                ),
                // Nothing where no assistant is set and none granted.
                if (state.showsAssistants)
                  ListTile(
                    leading: const Icon(LucideIcons.sparkles),
                    title: Text(l10n.assistantGrantsTitle),
                    subtitle: Text(
                      [
                        l10n.assistantSetCount(state.setUp.assistants.length),
                        l10n.assistantPeopleCount(state.setUp.people),
                      ].join(' · '),
                    ),
                    trailing: const Icon(LucideIcons.chevronRight),
                    onTap: () => _open(context, const AssistantGrantsScreen()),
                  ),
              ]),
            ),
          ),
      ],
    );
  }

  /// Opens [screen], the overview's cubit above it for what it reads of
  /// the instance.
  void _open(BuildContext context, Widget screen) {
    final overview = context.read<OperatorOverviewCubit>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            BlocProvider.value(value: overview, child: screen),
      ),
    );
  }
}

/// One of the operator's screens, laid out as an app's settings: [title]
/// above [children], as wide as text reads well. [onNearEnd] is called as
/// the end of a list read a page at a time comes near, or is in view
/// already, to read the next page.
class const OperatorPage({
  required final String title,
  required final List<Widget> children,
  final VoidCallback? onNearEnd,
  super.key,
}) extends StatefulWidget {
  @override
  State<OperatorPage> createState() => _OperatorPageState();
}

class _OperatorPageState() extends State<OperatorPage> {
  /// How close to the end, in pixels, the next page is read: rows a few
  /// screens' height before it.
  static const _nearEnd = 600.0;

  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _check() {
    if (widget.onNearEnd case final more?
        when mounted &&
            _scroll.hasClients &&
            _scroll.position.extentAfter < _nearEnd) {
      more();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (widget.onNearEnd != null) {
      // A page that doesn't fill the screen is near its end already.
      WidgetsBinding.instance.addPostFrameCallback((_) => _check());
    }
    return TopGradient(
      color: AppPrimary.of(context).deep,
      background: theme.colorScheme.surfaceContainerLow,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          systemOverlayStyle: TopGradient.overlayStyle(context),
          title: Text(widget.title),
        ),
        body: NotificationListener<ScrollNotification>(
          onNotification: (_) {
            _check();
            return false;
          },
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: readableContentMaxWidth,
              ),
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.all(12),
                children: widget.children,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// [tiles] with a divider between each two, as an app's settings' cards
/// have them.
List<Widget> dividedTiles(List<Widget> tiles) => [
  for (final (index, tile) in tiles.indexed) ...[
    if (index > 0) const Divider(height: 1),
    tile,
  ],
];

/// An operator's screen while it is read the first time.
class const OperatorLoading({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 48),
    child: Center(child: AppLoadingIndicator()),
  );
}

/// The row after a list's last while its next page is read.
class const OperatorLoadingMore({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 16),
    child: Center(child: ButtonLoadingIndicator()),
  );
}

/// Why an operator's screen couldn't be read, with [onRetry].
class const OperatorUnreadable(
  final OperatorFailed failed, {
  required final VoidCallback onRetry,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Text(
            failed.problem == OperatorProblem.failed
                ? l10n.sessionUnreachable
                : operatorProblemText(l10n, failed),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: Text(l10n.tryAgain)),
        ],
      ),
    );
  }
}

/// [failed] in the app's words.
String operatorProblemText(
  HalkyonAppLocalizations l10n,
  OperatorFailed? failed,
) => switch (failed?.problem) {
  OperatorProblem.notFound => l10n.operatorNotFound,
  OperatorProblem.isOperator => l10n.operatorIsOperatorProblem,
  OperatorProblem.lastOperator => l10n.operatorLastOperator,
  OperatorProblem.assistantNotSet => l10n.operatorAssistantNotSet,
  OperatorProblem.invalidLimit => l10n.operatorInvalidLimit,
  OperatorProblem.notAllowed => l10n.operatorNotAllowed,
  OperatorProblem.isAgent => l10n.operatorIsAgent,
  OperatorProblem.failed || null => l10n.operatorFailed,
};

/// What [account] is to the instance, as an icon, the same on every one of
/// the operator's screens.
IconData operatorAccountIcon(OperatedAccount account) => switch (account) {
  OperatedAccount(isOperator: true) => LucideIcons.shieldCheck,
  OperatedAccount(suspended: true) => LucideIcons.userX,
  OperatedAccount(waits: true) => LucideIcons.userPlus,
  _ => LucideIcons.user,
};

/// A handle as people know it: `@anna`, or that there is none yet.
String operatorHandleText(HalkyonAppLocalizations l10n, String? handle) =>
    switch (handle) {
      final handle? => '@$handle',
      null => l10n.operatorNoHandle,
    };

/// [at]'s day in the device's time and language.
String operatorDay(BuildContext context, DateTime at) => DateFormat.yMMMd(
  Localizations.localeOf(context).toLanguageTag(),
).format(at.toLocal());
