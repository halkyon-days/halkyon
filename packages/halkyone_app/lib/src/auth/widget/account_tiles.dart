import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/auth/bloc/session_bloc.dart';
import 'package:halkyone_app/src/instance/instance_scope.dart';
import 'package:halkyone_app/src/instance/widget/account_switcher_sheet.dart';
import 'package:halkyone_app/src/keeping/sign_in_keeping.dart';
import 'package:halkyone_app/src/password/model/account_security.dart';
import 'package:halkyone_app/src/password/model/password_failed.dart';
import 'package:halkyone_app/src/password/widget/delete_account_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The account in use, as an app's settings show it (decided 2026-10-16):
/// on which instance it is signed in; switching to the account on another
/// instance, where the device keeps accounts on several ([InstanceScope]);
/// signing out; deleting it, after asking. What only the app can say, it
/// gives: what deleting the account takes with it.
class const AccountTiles({
  /// What deleting the account takes with it, as the question before asks.
  required final String deleteMessage,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final busy = switch (context.watch<SessionBloc>().state) {
      SessionStateActive(:final busy) => busy,
      _ => null,
    };
    final instances = InstanceScope.maybeOf(context);
    final instance =
        instances?.choice.current?.name ??
        AppScope.of<AppDependencies<Disposable>>(context).serverName;
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: const Icon(LucideIcons.userCheck),
          title: Text(l10n.accountSignedInOn(instance)),
        ),
        // The browser's choice for this session (ADR 0046, D14).
        if (AppScope.of<AppDependencies<Disposable>>(
          context,
        ).keeping.offered)
          const _KeepSignedInSwitch(),
        // The accounts on this device, one per instance.
        if (instances != null && instances.choice.switchable)
          ListTile(
            leading: const Icon(LucideIcons.users),
            title: Text(l10n.accountSwitch),
            subtitle: Text(instances.choice.current?.name ?? ''),
            onTap: () => showAccountSwitcher(context),
          ),
        // While one is under way, its tile says so and neither starts again.
        ListTile(
          leading: const Icon(LucideIcons.logOut),
          title: Text(l10n.accountSignOut),
          trailing: busy == SessionAction.signOut
              ? const ButtonLoadingIndicator()
              : null,
          onTap: busy == null
              ? () => context.read<SessionBloc>().add(
                  const SessionEventSignOutRequested(),
                )
              : null,
        ),
        ListTile(
          leading: Icon(LucideIcons.trash2, color: theme.colorScheme.error),
          title: Text(
            l10n.accountDelete,
            style: TextStyle(color: theme.colorScheme.error),
          ),
          trailing: busy == SessionAction.delete
              ? const ButtonLoadingIndicator()
              : null,
          onTap: busy == null ? () => _delete(context) : null,
        ),
      ],
    );
    // A failure keeps the person here: said once, as it happens.
    return BlocListener<SessionBloc, SessionState>(
      listenWhen: (previous, current) =>
          current is SessionStateActive &&
          current.problem != null &&
          previous != current,
      listener: (context, state) {
        final text = switch ((state as SessionStateActive).problem!) {
          SessionProblem.signOutFailed => l10n.accountSignOutFailed,
          SessionProblem.deleteFailed => l10n.accountDeleteFailed,
        };
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(text)));
      },
      child: column,
    );
  }

  /// Deletes the account with everything in it, after asking; an account
  /// with a password only with it and a code (ADR 0017), which a sheet asks
  /// for.
  Future<void> _delete(BuildContext context) async {
    final l10n = HalkyonAppLocalizations.of(context);
    final session = context.read<SessionBloc>();
    final passwords = AppScope.of(context).passwords;
    if (!await confirmDestructiveAction(
      context,
      title: l10n.accountDeleteTitle,
      message: deleteMessage,
      confirmLabel: l10n.accountDelete,
    )) {
      return;
    }
    final AccountSecurity security;
    try {
      security = await passwords.security();
    } on Object catch (error) {
      if (error is PasswordFailed && error.problem != PasswordProblem.failed) {
        // The instance refused to say (no passwords offered there): the
        // session's own deletion, which the instance checks.
        session.add(const SessionEventDeleteRequested());
        return;
      }
      // Out of reach, or anything else: said so, nothing deleted (the short
      // reading: a deletion by the session alone, refused for an account
      // with a password, showed a spinner, then nothing).
      if (error is! PasswordFailed) {
        log('Reading the account failed: ${error.runtimeType}', name: 'Auth');
      }
      if (context.mounted) {
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(l10n.passwordFailed)));
      }
      return;
    }
    if (!security.hasPassword) {
      session.add(const SessionEventDeleteRequested());
    } else if (context.mounted) {
      // Without a second factor that works, a code by mail confirms it.
      await showDeleteAccountWithPassword(
        context,
        byMail: !security.secondFactorWorks,
      );
    }
  }
}

/// *Keep me signed in* for the session in use, on the web alone (ADR 0046,
/// D14): what was chosen at signing in, changed here.
class const _KeepSignedInSwitch() extends StatefulWidget {
  @override
  State<_KeepSignedInSwitch> createState() => _KeepSignedInSwitchState();
}

class _KeepSignedInSwitchState() extends State<_KeepSignedInSwitch> {
  /// Null until read, and while it changes.
  bool? _kept;

  SignInKeeping get _keeping =>
      AppScope.of<AppDependencies<Disposable>>(context).keeping;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  Future<void> _read() async {
    final kept = await _keeping.kept();
    if (mounted) {
      setState(() => _kept = kept);
    }
  }

  Future<void> _change({required bool kept}) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final failed = HalkyonAppLocalizations.of(context).keepSignedInFailed;
    setState(() => _kept = null);
    try {
      await _keeping.keep(kept: kept);
    } on Object catch (error) {
      // Its type only: never what was kept.
      log('Keeping the session failed: ${error.runtimeType}', name: 'Keeping');
      messenger?.showSnackBar(SnackBar(content: Text(failed)));
    }
    await _read();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final kept = _kept;
    return SwitchListTile(
      secondary: const Icon(LucideIcons.keyRound),
      title: Text(l10n.keepSignedIn),
      subtitle: Text(l10n.keepSignedInDetail),
      value: kept ?? false,
      onChanged: kept == null ? null : (kept) => _change(kept: kept),
    );
  }
}
