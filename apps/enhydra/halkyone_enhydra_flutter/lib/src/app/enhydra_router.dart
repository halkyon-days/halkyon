import 'package:go_router/go_router.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_paths.dart';
import 'package:halkyone_enhydra_flutter/src/app/pane_route.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/widget/dream_screen.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/bloc/listening_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/widget/course_screen.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/widget/library_credits_screen.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/widget/library_item_screen.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/widget/listening_screen.dart';
import 'package:halkyone_enhydra_flutter/src/feature/practice/widget/practice_screen.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/bloc/sitting_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/widget/sitting_screen.dart';
import 'package:halkyone_enhydra_flutter/src/settings/settings_screen.dart';
import 'package:halkyone_enhydra_flutter/src/tabs/enhydra_shell.dart';
import 'package:halkyone_enhydra_flutter/src/tabs/explore_tab.dart';
import 'package:halkyone_enhydra_flutter/src/tabs/journal_tab.dart';
import 'package:halkyone_enhydra_flutter/src/tabs/profile_tab.dart';
import 'package:halkyone_enhydra_flutter/src/tabs/today_tab.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

/// The router of one person's app (ADR 0038, D1, D2, D14, D16), as Learn's
/// and Taygete's: the four tabs in a shell, each with its own stack of
/// screens (the library's items and courses in Explore's), and the sitting,
/// a recording playing, a dream, Settings and the library's credits over
/// them. Every route is built
/// inside the person's scope, so screens read their repositories from
/// `PersonScope`.
/// A sitting is handed its plan as it is (`extra`); without one (a link
/// from elsewhere) it goes back to Today.
GoRouter buildEnhydraRouter() => GoRouter(
  routes: [
    StatefulShellRoute(
      builder: (context, state, shell) =>
          EnhydraShell(shell: shell, location: state.uri),
      navigatorContainerBuilder: (context, shell, tabs) =>
          TabsStack(index: shell.currentIndex, children: tabs),
      branches: [
        StatefulShellBranch(
          routes: [
            PaneRoute(
              path: EnhydraPaths.today,
              build: (context, state) => const TodayTab(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            PaneRoute(
              path: EnhydraPaths.explore,
              build: (context, state) => const ExploreTab(),
              routes: [
                PaneRoute(
                  path: 'practices/:id',
                  build: (context, state) =>
                      PracticeScreen(practiceId: state.pathParameters['id']!),
                ),
                // The instance's library (D16): an item, as a lesson of the
                // course the query names where it does, and a course.
                PaneRoute(
                  path: 'library/:id',
                  build: (context, state) => LibraryItemScreen(
                    itemId: state.pathParameters['id']!,
                    courseId: state.uri.queryParameters['course'],
                  ),
                ),
                PaneRoute(
                  path: 'courses/:id',
                  build: (context, state) =>
                      CourseScreen(courseId: state.pathParameters['id']!),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            PaneRoute(
              path: EnhydraPaths.journal,
              build: (context, state) => const JournalTab(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            PaneRoute(
              path: EnhydraPaths.profile,
              build: (context, state) => const ProfileTab(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: EnhydraPaths.sitting,
      redirect: (context, state) =>
          state.extra is SittingPlan ? null : EnhydraPaths.today,
      builder: (context, state) =>
          SittingScreen(plan: state.extra! as SittingPlan),
    ),
    // A library recording playing (D16), handed its plan as the sitting
    // is.
    GoRoute(
      path: EnhydraPaths.listening,
      redirect: (context, state) =>
          state.extra is ListeningPlan ? null : EnhydraPaths.explore,
      builder: (context, state) =>
          ListeningScreen(plan: state.extra! as ListeningPlan),
    ),
    GoRoute(
      path: EnhydraPaths.libraryCredits,
      builder: (context, state) =>
          const FramedScreen(child: LibraryCreditsScreen()),
    ),
    // A dream, new or kept (D14), in the frame without the rail, as
    // Settings: writing on waking wants the whole screen.
    GoRoute(
      path: EnhydraPaths.newDream,
      builder: (context, state) => FramedScreen(
        child: DreamScreen(
          speak: state.uri.queryParameters['speak'] == '1',
        ),
      ),
      routes: [
        GoRoute(
          path: ':id',
          builder: (context, state) => FramedScreen(
            child: DreamScreen(dreamId: state.pathParameters['id']),
          ),
        ),
      ],
    ),
    // In the frame without the rail from medium windows on, as Learn's.
    GoRoute(
      path: EnhydraPaths.settings,
      builder: (context, state) => const FramedScreen(child: SettingsScreen()),
    ),
  ],
);
