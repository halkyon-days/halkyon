import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/app/halkyon_frame.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/assistant_pane_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/composer_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/assistant_field.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/assistant_pane.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/favourite_studysets.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The frame around the four tabs, every Halkyon app's ([NavigationFrame]):
/// a navigation rail at the side from medium windows on, the app's icon atop
/// it, and a navigation bar flush with the bottom below that. Every tab
/// keeps its own stack of screens, and the navigation stays visible on all
/// of them; screens that need the whole window are routes outside the shell.
///
/// Choosing the tab that is already selected goes back to its first screen,
/// as Material prescribes; on its first screen already, it scrolls that
/// screen back to its top (the developer's, 17 Nov 2026).
class const AppShell({
  /// The tabs' navigators, from `StatefulShellRoute`.
  required final StatefulNavigationShell navigationShell,

  /// Where the router is: the favourite holding the studyset shown there
  /// shows as open in the rail and the sidebar.
  required final Uri location,

  /// How many things are new behind the Profile tab, for its badge; none
  /// without.
  final int Function(BuildContext context)? profileBadge,

  /// Whether the navigation bar below medium windows steps aside, for a
  /// screen with a bar of its own at the bottom (decided 2026-10-11,
  /// [NavigationFrame.hidesNavigationBar]).
  final bool hidesNavigationBar = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final destinations = _destinations(l10n);
    // The Profile tab says how many things are new behind it.
    final unseen = profileBadge?.call(context) ?? 0;
    Widget icon(_Destination destination, Widget icon) =>
        identical(destination, destinations.last)
        ? Badge.count(
            count: unseen,
            isLabelVisible: unseen > 0,
            child: icon,
          )
        : icon;
    // After an update, what's new shows once.
    return WhatsNewOnUpdate(
      // The favourites on the rail and in the open sidebar (16 Nov 2026).
      child: FavouriteStudysets(
        builder: (context, favourites) => NavigationFrame(
          // The assistant's button at the rail's foot and its pane beside
          // the rail, from expanded windows on (16 Nov 2026; at the window's
          // start since 27 Nov 2026, as Vaia's opens); at the open sidebar's
          // foot a field reading who answers (17 Nov 2026).
          railFoot: assistantOn(context) ? const AssistantRailButton() : null,
          sidebarFoot: assistantOn(context)
              ? const AssistantSidebarField()
              : null,
          sidePane:
              assistantOn(context) &&
                  context.select<AssistantPaneCubit, bool>(
                    (pane) => pane.state.open,
                  )
              ? const AssistantPane()
              : null,
          paneAtStart: true,
          // As wide as its border was last dragged on this device (17 Nov
          // 2026).
          paneWidth:
              context.select<DeviceSettingsBloc, double?>(
                (settings) => settings.state.assistantPaneWidth,
              ) ??
              NavigationFrame.sidePaneWidth,
          onPaneWidthChanged: (width) => context.read<DeviceSettingsBloc>().add(
            DeviceSettingsEventAssistantPaneResized(width),
          ),
          // The favourite holding the studyset in view shows as open; the
          // closed rail lists them unless Settings says not to (the
          // developer's, 19 Dec 2026, in place of a toggle on the rail),
          // whatever the open sidebar's heading folds.
          railItems: _favouritesOnRail(context)
              ? favouriteRailItems(
                  context,
                  favourites.studysets,
                  open: favourites.holding(studysetShownAt(location)),
                )
              : const [],
          sidebarSections: FavouritesSidebarSection(
            favourites: favourites.studysets,
            open: favourites.holding(studysetShownAt(location)),
            folded: _favouritesFolded(context),
            onFolded: (folded) => context.read<DeviceSettingsBloc>().add(
              DeviceSettingsEventSidebarSectionFolded(
                FavouritesSidebarSection.name,
                folded: folded,
              ),
            ),
          ),
          // Sync held back on mobile data asks above every tab (ADR 0042).
          banner: mobileDataBannerOf(context),
          appName: l10n.appTitle,
          // The icon has a white background, which the frame's rounded tile
          // keeps reading on light and dark rails alike.
          icon: halkyonIcon,
          // The bar's wave and chosen tab: Learn's purple, its icon's last colour.
          accent: PaletteColor.purple.background,
          // Open into the sidebar or not, as the device keeps it (decided
          // 10 Nov 2026).
          sidebarOpen: context.select<DeviceSettingsBloc, bool>(
            (settings) => settings.state.sidebarOpen,
          ),
          onSidebarChanged: (open) => context.read<DeviceSettingsBloc>().add(
            DeviceSettingsEventSidebarChosen(open),
          ),
          selectedIndex: navigationShell.currentIndex,
          onSelected: (index) {
            // Another tab keeps the assistant's field as it is (D69); the
            // same tab again goes back to its first screen, as navigating,
            // and the Library always does: a studyset left open there is
            // reached again from Home, its favourites and back (the
            // developer's, 27 Nov 2026).
            if (index != navigationShell.currentIndex) {
              context.read<ComposerCubit>().switchingTab();
            }
            navigationShell.goBranch(
              index,
              initialLocation:
                  index == navigationShell.currentIndex || index == libraryTab,
            );
          },
          // On its first screen, the tab chosen again scrolls back to its
          // top (17 Nov 2026): halkyone_ui's frame does, unasked.
          showsFirstScreen: (index) => showsFirstScreen(
            navigationShell,
            index,
            location,
          ),
          hidesNavigationBar: hidesNavigationBar,
          destinations: [
            for (final destination in destinations)
              (
                label: destination.label,
                icon: icon(destination, destination.icon),
                selectedIcon: icon(destination, destination.selectedIcon),
              ),
          ],
          child: AssistantPaneScope(
            child: AssistantShortcut(child: navigationShell),
          ),
        ),
      ),
    );
  }
}

/// Whether tab [index] of [shell] shows its first screen at [location]:
/// the path its branch starts at, whatever the query (the developer's, 17
/// Nov 2026). A screen of a branch's own at the top of its stack, such as
/// a studyset's note, counts as deeper, as it isn't the first.
bool showsFirstScreen(StatefulNavigationShell shell, int index, Uri location) =>
    index == shell.currentIndex &&
    location.path == shell.route.branches[index].defaultRoute?.path;

/// Whether the closed rail lists the favourites, as the device keeps it.
bool _favouritesOnRail(BuildContext context) =>
    context.select<DeviceSettingsBloc, bool>(
      (settings) => settings.state.favouritesOnRail,
    );

/// Whether the favourites are folded in the open sidebar, as the device
/// keeps it.
bool _favouritesFolded(BuildContext context) =>
    context.select<DeviceSettingsBloc, bool>(
      (settings) => settings.state.foldedSidebarSections.contains(
        FavouritesSidebarSection.name,
      ),
    );

/// A tab: its label and icons. Lucide's icons are outlines with few filled
/// companions: the library's book opens as it is chosen and shuts as
/// another tab is (halkyone_ui's `OpeningBookIcon`, the developer's feedback
/// of 18 Dec 2026, as Vaia's), and the other tabs show selection through
/// Material's highlight alone. No tab carries the sync trouble dot: the
/// Settings cogs do, where it leads to its explanation.
typedef _Destination = ({String label, Widget icon, Widget selectedIcon});

/// The Library's index among the tabs.
const libraryTab = 1;

/// The tabs, in the order of the router's branches.
List<_Destination> _destinations(AppLocalizations l10n) => [
  (
    label: l10n.shellTabHome,
    icon: const Icon(LucideIcons.house),
    selectedIcon: const Icon(LucideIcons.house),
  ),
  (
    label: l10n.shellTabLibrary,
    icon: const OpeningBookIcon(open: false),
    selectedIcon: const OpeningBookIcon(open: true),
  ),
  (
    label: l10n.shellTabExplore,
    icon: const Icon(LucideIcons.compass),
    selectedIcon: const Icon(LucideIcons.compass),
  ),
  (
    label: l10n.shellTabProfile,
    icon: const Icon(LucideIcons.user),
    selectedIcon: const Icon(LucideIcons.user),
  ),
];
