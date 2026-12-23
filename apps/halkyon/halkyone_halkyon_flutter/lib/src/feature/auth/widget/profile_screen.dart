import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart' as app;
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/widget/discussion_inbox.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/bloc/inbox_count_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/widget/inbox_section.dart';
import 'package:halkyone_halkyon_flutter/src/feature/statistics/widget/profile_highlights.dart';
import 'package:halkyone_halkyon_flutter/src/feature/statistics/widget/statistics_view.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The profile tab: every Halkyon app's Profile (halkyone_app's
/// [app.HalkyonProfile], decided 2026-11-02), the person's own tab first
/// (who they are, their streak and this week's study time, then rows for
/// their account, Halkyon's inbox of discussions and feedback, and their
/// public profile), then My progress, in two tabs as Vaia has it (decided
/// 2026-10-12; its cards as Vaia's since 27 Nov 2026). Settings are behind
/// the gear.
class const ProfileScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return app.HalkyonProfile(
      color: Brand.primary,
      background: Theme.of(context).colorScheme.surfaceContainerLow,
      actions: [
        IconButton(
          icon: const app.WaitingAccountsBadge(
            child: app.SyncTroubleBadge(child: Icon(LucideIcons.settings)),
          ),
          tooltip: l10n.settingsTitle,
          onPressed: () => context.push(RoutePaths.settings),
        ),
        const SizedBox(width: 8),
      ],
      highlights: const [ProfileHighlights()],
      sections: [
        app.ProfileEntry(
          title: l10n.inboxTitle,
          icon: LucideIcons.inbox,
          trailing: const _InboxCount(),
          builder: (context) => const InboxSection(
            shared: SharedWithYou(),
            discussions: DiscussionInbox(),
            titled: false,
          ),
        ),
      ],
      tabs: [
        ScreenTab(
          label: l10n.profileTabStatistics,
          body: const StatisticsView(),
        ),
      ],
    );
  }
}

/// What is new in the inbox, as the navigation's badge counts it.
class const _InboxCount() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final count = context.select<InboxCountBloc?, int>(
      (bloc) => bloc?.state ?? 0,
    );
    return count == 0 ? const SizedBox.shrink() : Badge(label: Text('$count'));
  }
}
