import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_frame.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/auth/bloc/session_bloc.dart';
import 'package:halkyone_app/src/auth/bloc/wait_cubit.dart';
import 'package:halkyone_app/src/auth/model/account_wait.dart';
import 'package:halkyone_app/src/instance/instance_scope.dart';
import 'package:halkyone_app/src/instance/widget/account_switcher_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Where the wait stands while an account signed in or up to here waits
/// for the instance's operator (Halkyon's ADR 0021, D31), laid out as
/// the start screen: the account's handle, the four words the operator
/// reads out for the person to match (D33), and, asked anew every 30
/// seconds and as the app comes back ([WaitCubit]), whether it was
/// approved. A new account can be deleted with its pass; a suspended one
/// can't (its deletion takes its owner's password and a code, ADR 0017).
/// Approved, the person signs in once more, as they did before.
class const WaitScreen({super.key}) extends StatefulWidget {
  @override
  State<WaitScreen> createState() => _WaitState();
}

class _WaitState() extends State<WaitScreen> {
  late final _cubit = WaitCubit(AppScope.of(context).auth);
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _cubit.check);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _cubit.close();
    super.dispose();
  }

  Future<void> _delete() async {
    final l10n = HalkyonAppLocalizations.of(context);
    if (await confirmDestructiveAction(
      context,
      title: l10n.waitDeleteTitle,
      message: l10n.waitDeleteMessage,
      confirmLabel: l10n.waitDelete,
    )) {
      await _cubit.delete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final instance =
        InstanceScope.maybeOf(context)?.choice.current?.name ??
        AppScope.of(context).serverName;
    final wait = context.select<SessionBloc, AccountWait?>(
      (session) => switch (session.state) {
        SessionStateWaiting(:final wait) => wait,
        _ => null,
      },
    );
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: wait == null
                  // Going: the start screen or the person's app follows.
                  ? const SizedBox.shrink()
                  : BlocBuilder<WaitCubit, WaitState>(
                      bloc: _cubit,
                      builder: (context, screen) => Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            AppFrameScope.of(context).name(context),
                            style: theme.textTheme.headlineSmall,
                            textAlign: TextAlign.center,
                          ),
                          if (wait.handle case final handle?) ...[
                            const SizedBox(height: 8),
                            Text(
                              '@$handle',
                              style: theme.textTheme.titleMedium,
                              textAlign: TextAlign.center,
                            ),
                          ],
                          const SizedBox(height: 24),
                          ..._body(context, wait, screen, instance),
                          if (InstanceScope.maybeOf(
                                context,
                              )?.choice.switchable ??
                              false) ...[
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: screen.deleting
                                  ? null
                                  : () => showAccountSwitcher(context),
                              child: Text(l10n.startOtherInstance),
                            ),
                          ],
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _body(
    BuildContext context,
    AccountWait wait,
    WaitState screen,
    String instance,
  ) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final problem = switch (screen.problem) {
      WaitProblem.unreachable => l10n.waitUnreachable(instance),
      WaitProblem.deleteFailed => l10n.waitDeleteFailed,
      null => null,
    };
    final signOut = TextButton(
      onPressed: screen.deleting ? null : _cubit.leave,
      child: Text(l10n.accountSignOut),
    );
    switch (wait.state) {
      case AccountWaitState.approved:
        return [
          Text(l10n.waitApproved(instance), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: _cubit.leave, child: Text(l10n.startSignIn)),
        ];
      case AccountWaitState.ended:
        return [
          Text(l10n.waitEnded(instance), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: _cubit.leave, child: Text(l10n.waitBack)),
        ];
      case AccountWaitState.waiting || AccountWaitState.suspended:
        final suspended = wait.state == AccountWaitState.suspended;
        return [
          Text(
            suspended
                ? l10n.waitSuspended(instance)
                : l10n.waitWaiting(instance),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          SectionCard(
            child: Column(
              children: [
                Text(
                  l10n.waitMatchingCode,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                // Each word on its own, so none breaks across lines.
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    for (final word in wait.words)
                      Text(word, style: theme.textTheme.titleLarge),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.waitMatchingNote(instance),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          if (problem != null) ...[
            Text(
              problem,
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.error),
            ),
            const SizedBox(height: 8),
          ],
          OutlinedButton(
            onPressed: screen.checking || screen.deleting
                ? null
                : _cubit.checkNow,
            child: screen.checking
                ? const ButtonLoadingIndicator()
                : Text(l10n.waitCheckNow),
          ),
          const SizedBox(height: 8),
          signOut,
          if (!suspended)
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
              onPressed: screen.deleting ? null : _delete,
              child: screen.deleting
                  ? const ButtonLoadingIndicator()
                  : Text(l10n.waitDelete),
            ),
        ];
    }
  }
}
