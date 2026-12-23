import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_paths.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The key of the bell atop Browse.
const notificationsButtonKey = ValueKey('notifications-button');

/// How many things wait in Notifications (ADR 0052, D19): the invitations
/// waiting for Join or Decline and the projects shared with the person,
/// new to them; 0 outside a sharing scope.
int notificationCountOf(BuildContext context) =>
    context.select<InvitationsCubit?, int>(
      (cubit) => cubit?.state.length ?? 0,
    ) +
    context.select<NewSharesCubit?, int>((cubit) => cubit?.state.length ?? 0);

/// [child] with the count of what waits in Notifications on it, where
/// anything does.
class const NotificationsBadge({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final count = notificationCountOf(context);
    if (count == 0) {
      return child;
    }
    final colors = Theme.of(context).colorScheme;
    return Badge.count(
      count: count,
      backgroundColor: colors.primary,
      textColor: colors.onPrimary,
      child: child,
    );
  }
}

/// The bell to Notifications, with its count (D19), as Todoist's.
class const NotificationsButton({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IconButton(
    key: notificationsButtonKey,
    tooltip: AppLocalizations.of(context).notificationsTitle,
    icon: const NotificationsBadge(child: Icon(LucideIcons.bell)),
    onPressed: () => context.push(MyrmexPaths.notifications),
  );
}

/// Notifications (ADR 0052, D19), over the tabs: the invitations waiting
/// for Join or Decline and the projects shared with the person, new to
/// them (halkyone_app's [SharedWithYou]); joining with a link from its app
/// bar. Where D11's notices come in step 5.
class const NotificationsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final appL10n = HalkyonAppLocalizations.of(context);
    final empty = notificationCountOf(context) == 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notificationsTitle),
        actions: [
          IconButton(
            tooltip: appL10n.joinWithLink,
            icon: const Icon(LucideIcons.link),
            onPressed: () => showJoinSpace(context),
          ),
        ],
      ),
      body: empty
          ? Center(
              child: EmptyListMessage(
                icon: LucideIcons.bell,
                title: l10n.notificationsNone,
                hint: l10n.notificationsNoneHint,
              ),
            )
          : Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: readableContentMaxWidth,
                ),
                child: ListView(
                  padding: const EdgeInsets.all(12),
                  children: const [SharedWithYou()],
                ),
              ),
            ),
    );
  }
}
