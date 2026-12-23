import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_frame.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_lists.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/widget/notifications.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_selection.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/navigation_bar_hold.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/sidebar_sections.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/today_icon.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The frame around Todo's tabs (ADR 0033, D1, D2): halkyone_ui's
/// [NavigationFrame], as every Halkyon app's, with Inbox, Today, Upcoming
/// and Browse (Today opening), a bar flush with the foot below medium windows and a rail
/// with Todo's icon on top from medium on. Every tab keeps its own stack of
/// screens. After an update, what's new shows once (halkyone_app's
/// [WhatsNewOnUpdate]), where the app is given it.
class const MyrmexShell({
  /// The tabs' navigators, from `StatefulShellRoute`.
  required final StatefulNavigationShell shell,

  /// Where the router is, the task open in its `task` (D41).
  required final Uri location,
  super.key,
}) extends StatefulWidget {
  @override
  State<MyrmexShell> createState() => _MyrmexShellState();
}

class _MyrmexShellState() extends State<MyrmexShell> {
  /// The tasks chosen to act on together (D14): while choosing, the bar of
  /// what to do with them takes the navigation bar's place.
  final _selection = TaskSelection();

  /// Whoever holds the navigation bar away (a phone's Plan).
  final _hold = NavigationBarHold();

  /// Keeps the task pane, and the sheet or dialog it shows, as the frame
  /// moves the tabs between its phone's and its rail's layouts.
  final _taskPane = GlobalKey();

  @override
  void dispose() {
    _selection.dispose();
    _hold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shell = widget.shell;
    return TaskSelectionScope(
      notifier: _selection,
      child: ListenableBuilder(
        listenable: Listenable.merge([_selection, _hold]),
        builder: (context, child) => WhatsNewOnUpdate(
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
            sidebarSections: MyrmexSidebarSections(location: widget.location),
            // The favourites on the closed rail (16 Nov 2026), the one open
            // highlighted; none while they are folded in the sidebar (17
            // Nov 2026).
            railItems:
                context.select<LookCubit, bool>(
                  (look) => look.state.foldedSidebarSections.contains(
                    SidebarSections.favorites,
                  ),
                )
                ? const []
                : favoriteRailItems(
                    context,
                    context.watch<MyrmexCubit>().state,
                    location: widget.location,
                  ),
            appName: l10n.appTitle,
            icon: myrmexIcon,
            // The bar's wave and chosen tab: Todo's strawberry, its screens' wash.
            accent: PaletteColor.strawberry.background,
            selectedIndex: shell.currentIndex,
            hidesNavigationBar: _selection.active || _hold.held,
            // A tab chosen again goes back to its first screen; choosing tasks
            // ends with the tab.
            onSelected: (index) {
              _selection.end();
              shell.goBranch(
                index,
                initialLocation: index == shell.currentIndex,
              );
            },
            // On its first screen with no task open, the tab chosen again
            // scrolls back to its top instead, as Halkyon's (the
            // developer's, 17 Nov 2026); while choosing tasks it ends that,
            // as before.
            showsFirstScreen: _selection.active
                ? null
                : (index) =>
                      index == shell.currentIndex &&
                      widget.location.path ==
                          shell.route.branches[index].defaultRoute?.path &&
                      !widget.location.queryParameters.containsKey('task'),
            destinations: [
              (
                label: l10n.shellTabInbox,
                icon: const Icon(LucideIcons.inbox),
                selectedIcon: null,
              ),
              (
                label: l10n.shellTabToday,
                icon: const TodayIcon(),
                selectedIcon: null,
              ),
              (
                label: l10n.shellTabUpcoming,
                icon: const Icon(LucideIcons.calendarDays),
                selectedIcon: null,
              ),
              (
                label: l10n.shellTabBrowse,
                // The cog to Settings is atop Browse: the count of accounts
                // waiting for whoever operates the instance shows on its tab;
                // and the bell is, what waits in Notifications (D19).
                icon: const NotificationsBadge(
                  child: WaitingAccountsBadge(child: Icon(LucideIcons.menu)),
                ),
                selectedIcon: null,
              ),
            ],
            child: child!,
          ),
        ),
        // From expanded windows on, a task opens beside the list (D2).
        child: NavigationBarHoldScope(
          notifier: _hold,
          child: TaskPane(
            key: _taskPane,
            location: widget.location,
            child: shell,
          ),
        ),
      ),
    );
  }
}
