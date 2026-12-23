import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_paths.dart';
import 'package:halkyone_myrmex_flutter/src/app/pane_route.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/widget/filter_screen.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/widget/filters_screen.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_screen.dart';
import 'package:halkyone_myrmex_flutter/src/feature/report/widget/reporting_screen.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/widget/notifications.dart';
import 'package:halkyone_myrmex_flutter/src/settings/settings_screen.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/browse_tab.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/inbox_tab.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/myrmex_shell.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/today_tab.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/upcoming_tab.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

/// The router of one person's app (ADR 0033, D1), as Learn's and Taygete's:
/// the four tabs in a shell, each with its own stack of screens, and
/// Settings over them. Every route is built inside the person's scope, so
/// screens read their repositories from `PersonScope`.
GoRouter buildMyrmexRouter() => GoRouter(
  routes: [
    StatefulShellRoute(
      builder: (context, state, shell) =>
          MyrmexShell(shell: shell, location: state.uri),
      navigatorContainerBuilder: (context, shell, tabs) =>
          TabsStack(index: shell.currentIndex, children: tabs),
      // In the order of the shell's destinations (the developer's, 1 Nov:
      // Inbox first, though Today, at `/`, opens).
      branches: [
        StatefulShellBranch(
          routes: [
            PaneRoute(
              path: MyrmexPaths.inbox,
              build: (context, state) => const InboxTab(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            PaneRoute(
              path: MyrmexPaths.today,
              build: (context, state) => const TodayTab(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            PaneRoute(
              path: MyrmexPaths.upcoming,
              build: (context, state) => const UpcomingTab(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            PaneRoute(
              path: MyrmexPaths.browse,
              build: (context, state) => const BrowseTab(),
              routes: [
                PaneRoute(
                  path: 'projects/:id',
                  build: (context, state) =>
                      ProjectScreen(projectId: state.pathParameters['id']!),
                ),
                PaneRoute(
                  path: 'reporting',
                  build: (context, state) => const ReportingScreen(),
                ),
                PaneRoute(
                  path: 'filters',
                  build: (context, state) => const FiltersScreen(),
                  routes: [
                    PaneRoute(
                      path: ':id',
                      build: (context, state) =>
                          FilterScreen(filterId: state.pathParameters['id']!),
                    ),
                  ],
                ),
                PaneRoute(
                  path: 'labels/:id',
                  build: (context, state) =>
                      LabelScreen(labelId: state.pathParameters['id']!),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    // In the frame without the rail from medium windows on, as Learn's.
    GoRoute(
      path: MyrmexPaths.settings,
      builder: (context, state) => const FramedScreen(child: SettingsScreen()),
    ),
    GoRoute(
      path: MyrmexPaths.notifications,
      builder: (context, state) =>
          const FramedScreen(child: NotificationsScreen()),
    ),
    // Every Halkyon app's Profile (decided 2026-11-02): Todo has no tab of
    // its own for it, as Todoist keeps the account behind Browse.
    GoRoute(
      path: MyrmexPaths.profile,
      builder: (context, state) => const FramedScreen(child: HalkyonProfile()),
    ),
  ],
);
