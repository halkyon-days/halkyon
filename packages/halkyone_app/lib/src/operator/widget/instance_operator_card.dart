import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/operator/bloc/operating_cubit.dart';
import 'package:halkyone_app/src/operator/widget/instance_operator_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// "This instance" for whoever operates it (Halkyon's ADR 0021, D34),
/// as tiles for an app's own list: its title, and how many accounts wait,
/// which leads to [InstanceOperatorScreen]; nothing for anyone else.
/// [OperatingCubit] above it says.
class const InstanceOperatorTiles({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final waiting = context.watch<OperatingCubit>().state;
    if (waiting == null) {
      return const SizedBox.shrink();
    }
    final l10n = HalkyonAppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text(
            l10n.operatorTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        ListTile(
          leading: const Icon(LucideIcons.userCheck),
          title: Text(l10n.operatorAccounts),
          subtitle: Text(l10n.operatorWaitingCount(waiting)),
          trailing: waiting > 0 ? CountBadge(count: waiting) : null,
          onTap: () => showInstanceOperatorScreen(context),
        ),
      ],
    );
  }
}

/// [InstanceOperatorTiles] in a card of an app's settings, with [below] of
/// space after it; nothing at all for anyone who doesn't operate the
/// instance.
class const InstanceOperatorCard({final double below = 0, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (context.watch<OperatingCubit>().state == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.only(bottom: below),
      child: const SectionCard(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: InstanceOperatorTiles(),
      ),
    );
  }
}

/// [child] (an app's Settings cog) with how many accounts wait for the
/// signed-in person, where they operate the instance (D34); as it is
/// otherwise. [OperatingCubit] above it says.
class const WaitingAccountsBadge({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final waiting = context.select<OperatingCubit, int?>(
      (cubit) => cubit.state,
    );
    if (waiting == null || waiting == 0) {
      return child;
    }
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: HalkyonAppLocalizations.of(context).operatorWaitingCount(waiting),
      child: Badge.count(
        count: waiting,
        backgroundColor: colors.primary,
        textColor: colors.onPrimary,
        child: child,
      ),
    );
  }
}
