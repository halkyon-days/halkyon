import 'package:go_router/go_router.dart';
import 'package:halkyone_taygete_flutter/src/app/pane_route.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_paths.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/widget/day_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/widget/plan_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/recording_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/widget/route_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/workout_screen.dart';
import 'package:halkyone_taygete_flutter/src/settings/settings_screen.dart';
import 'package:halkyone_taygete_flutter/src/tabs/groups_tab.dart';
import 'package:halkyone_taygete_flutter/src/tabs/home_tab.dart';
import 'package:halkyone_taygete_flutter/src/tabs/maps_tab.dart';
import 'package:halkyone_taygete_flutter/src/tabs/profile_tab.dart';
import 'package:halkyone_taygete_flutter/src/tabs/record_tab.dart';
import 'package:halkyone_taygete_flutter/src/tabs/taygete_shell.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The router of one person's app (ADR 0030, D60), as Learn's: the five tabs
/// in a shell, each with its own stack of screens, and the editors, the
/// recording and a workout's page, in Home, over them (D63). Every route is built inside the person's scope, so
/// screens read their repositories from `PersonScope`. A route or plan is
/// handed to its editor as it is (`extra`): a new one exists nowhere else
/// yet.
GoRouter buildTaygeteRouter() => _router(GlobalKey());

/// The router, its navigator over the shell [root].
GoRouter _router(GlobalKey<NavigatorState> root) => GoRouter(
  navigatorKey: root,
  routes: [
    StatefulShellRoute(
      builder: (context, state, shell) =>
          TaygeteShell(shell: shell, location: state.uri),
      navigatorContainerBuilder: (context, shell, tabs) =>
          TabsStack(index: shell.currentIndex, children: tabs),
      // In the order of the shell's destinations; Record's branch stays
      // where the device doesn't record, its tab left out.
      branches: [
        StatefulShellBranch(
          routes: [
            PaneRoute(
              path: TaygetePaths.home,
              build: (context, state) => const HomeTab(),
              routes: [
                // In Home, so that back leads there, but over the shell,
                // its map to the foot of the screen (D63).
                GoRoute(
                  path: 'workouts/:id',
                  parentNavigatorKey: root,
                  builder: (context, state) =>
                      workoutPage(context, state.pathParameters['id']!),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            PaneRoute(
              path: TaygetePaths.maps,
              build: (context, state) => const MapsTab(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            PaneRoute(
              path: TaygetePaths.record,
              build: (context, state) => const RecordTab(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            PaneRoute(
              path: TaygetePaths.groups,
              build: (context, state) => const GroupsTab(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            PaneRoute(
              path: TaygetePaths.profile,
              build: (context, state) => const ProfileTab(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/routes/:id',
      builder: (context, state) => routePage(
        context,
        state.extra! as RouteContent,
        id: _stored(state),
      ),
    ),
    GoRoute(
      path: '/plans/:id',
      builder: (context, state) => planPage(
        context,
        state.extra! as PlanContent,
        id: _stored(state),
      ),
    ),
    // A day's page over the tabs, without the bar, its way back at its top
    // left (the developer's review of 3 Nov 2026).
    GoRoute(
      path: '/days/:date',
      builder: (context, state) =>
          dayPage(context, dateOfKey(state.pathParameters['date'])!),
    ),
    GoRoute(
      path: TaygetePaths.recording,
      builder: (context, state) => const RecordingScreen(),
    ),
    // In the frame without the rail from medium windows on, as Learn's.
    GoRoute(
      path: TaygetePaths.settings,
      builder: (context, state) => const FramedScreen(child: SettingsScreen()),
    ),
  ],
);

/// The stored row an editor's location names; null for a new one.
String? _stored(GoRouterState state) => switch (state.pathParameters['id']) {
  'new' => null,
  final id => id,
};
