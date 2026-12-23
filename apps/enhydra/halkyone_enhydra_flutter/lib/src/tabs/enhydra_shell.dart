import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_frame.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The frame around Enhydra's tabs (ADR 0038, D1, D2, D14): halkyone_ui's
/// [NavigationFrame], as every Halkyon app's, with Today (where it opens),
/// Explore, the Journal and Profile, a bar flush with the foot below medium windows
/// and a rail with Enhydra's icon on top from medium on. Every tab keeps
/// its own stack of screens. After an update, what's new shows once
/// (halkyone_app's [WhatsNewOnUpdate]), where the app is given it.
class const EnhydraShell({
  /// The tabs' navigators, from `StatefulShellRoute`.
  required final StatefulNavigationShell shell,

  /// Where the router is: a tab chosen again while it shows its first
  /// screen scrolls that screen to the top (the developer's, 17 Nov 2026).
  required final Uri location,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return WhatsNewOnUpdate(
      child: NavigationFrame(
        // Sync held back on mobile data asks above every tab (ADR 0042).
        banner: mobileDataBannerOf(context),
        // Open into the sidebar or not, as the device keeps it (decided
        // 10 Nov 2026).
        sidebarOpen: context.select<LookCubit, bool>(
          (look) => look.state.sidebarOpen,
        ),
        onSidebarChanged: (open) =>
            context.read<LookCubit>().chooseSidebar(open: open),
        appName: l10n.appTitle,
        icon: enhydraIcon,
        // The bar's wave and chosen tab: Enhydra's fern, its screens' wash.
        accent: PaletteColor.fern.background,
        selectedIndex: shell.currentIndex,
        // A tab chosen again goes back to its first screen.
        onSelected: (index) => shell.goBranch(
          index,
          initialLocation: index == shell.currentIndex,
        ),
        // On its first screen, the frame scrolls it to the top itself.
        showsFirstScreen: (index) =>
            index == shell.currentIndex &&
            location.path == shell.route.branches[index].defaultRoute?.path,
        destinations: [
          (
            label: l10n.shellTabToday,
            icon: const Icon(LucideIcons.sun),
            selectedIcon: null,
          ),
          (
            label: l10n.shellTabExplore,
            icon: const Icon(LucideIcons.compass),
            selectedIcon: null,
          ),
          (
            label: l10n.shellTabJournal,
            icon: const Icon(LucideIcons.moonStar),
            selectedIcon: null,
          ),
          (
            label: l10n.shellTabProfile,
            // The count of accounts waiting for whoever operates the
            // instance, as Taygete's Profile carries it.
            icon: const WaitingAccountsBadge(child: Icon(LucideIcons.user)),
            selectedIcon: null,
          ),
        ],
        child: shell,
      ),
    );
  }
}
