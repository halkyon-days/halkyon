import 'dart:async';

import 'package:flag/flag.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/auth/bloc/session_bloc.dart';
import 'package:halkyone_app/src/instance/instance.dart';
import 'package:halkyone_app/src/instance/instance_choice.dart';
import 'package:halkyone_app/src/instance/instance_scope.dart';
import 'package:halkyone_app/src/instance/widget/instance_location.dart';
import 'package:halkyone_app/src/instance/widget/instance_step.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The accounts on this device, one per instance, the one in use marked, as
/// Mastodon's apps list them, each with where its instance keeps people's
/// data once it says (its flag in place of the initial): tapping another
/// switches to it, its trailing button removes it from the device, and Add
/// account adds one on another instance.
Future<void> showAccountSwitcher(BuildContext context) => showAdaptiveSheet(
  context,
  builder: (sheetContext) => const _AccountSwitcherSheet(),
);

class const _AccountSwitcherSheet() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final choice = InstanceScope.maybeOf(context)!.choice;
    return SheetScaffold(
      title: l10n.accountsTitle,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final instance in choice.known)
            _AccountTile(
              instance: instance,
              inUse: instance == choice.current,
            ),
          const Divider(height: 1),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.plus),
            title: Text(l10n.accountAdd),
            onTap: () {
              Navigator.of(context)
                ..pop()
                ..push(
                  MaterialPageRoute<void>(
                    builder: (routeContext) => const AddAccountScreen(),
                  ),
                );
            },
          ),
        ],
      ),
    );
  }
}

class const _AccountTile({
  required final Instance instance,
  required final bool inUse,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = HalkyonAppLocalizations.of(context);
    final choice = InstanceScope.maybeOf(context)!.choice;
    // Which account is in use there, while someone is signed in; no
    // session while the app is held closed (an app too old for its
    // instance, `InstanceGate`).
    final account = switch ((inUse, context.watch<SessionBloc?>()?.state)) {
      (true, SessionStateActive()) => l10n.accountSignedIn,
      _ => null,
    };
    return InstanceLocationBuilder(
      instance: instance,
      builder: (context, flag, words) => ListTile(
        contentPadding: EdgeInsets.zero,
        // The flag of where the instance keeps people's data, once it says.
        leading: flag != null && Flag.flagsCode.contains(flag.toLowerCase())
            ? InstanceFlag(flag, size: 40)
            : CircleAvatar(
                child: Text(instance.name.characters.first.toUpperCase()),
              ),
        title: Text(instance.name),
        subtitle: switch ([?account, ?words]) {
          [] => null,
          final lines => Text(lines.join('\n')),
        },
        isThreeLine: account != null && (words?.contains('\n') ?? false),
        trailing: inUse
            ? Icon(LucideIcons.circleCheck, color: theme.colorScheme.primary)
            : IconButton(
                icon: const Icon(LucideIcons.x),
                tooltip: l10n.accountRemoveTooltip,
                onPressed: () => _remove(context, choice),
              ),
        // The sheet goes first, so the app rebuilding on the other instance
        // doesn't meet an open route.
        onTap: inUse
            ? null
            : () {
                Navigator.of(context).pop();
                unawaited(choice.use(instance));
              },
      ),
    );
  }

  Future<void> _remove(BuildContext context, InstanceChoice choice) async {
    final l10n = HalkyonAppLocalizations.of(context);
    final navigator = Navigator.of(context);
    if (await confirmDestructiveAction(
      context,
      title: l10n.accountRemoveTitle,
      message: l10n.accountRemoveMessage(instance.name),
      confirmLabel: l10n.accountRemoveConfirm,
    )) {
      navigator.pop();
      await choice.remove(instance);
    }
  }
}

/// Adds an account on another instance: the instance chosen, the app moves
/// there and asks how to start, as on a first start, unless the device has
/// an account there already.
class const AddAccountScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final scope = InstanceScope.maybeOf(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountAdd)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: InstanceStep(
              builtIn: scope.choice.builtIn,
              checker: scope.checker,
              access: scope.access,
              subtitle: l10n.accountAddSubtitle,
              // The app rebuilds on the instance, without this screen.
              onChosen: scope.choice.use,
            ),
          ),
        ),
      ),
    );
  }
}
