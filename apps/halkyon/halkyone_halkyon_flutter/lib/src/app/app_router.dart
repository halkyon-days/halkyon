import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/app/pane_route.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/widget/studyset_files.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/app_shell.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/tab_visibility.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/assistant_pane.dart';
import 'package:halkyone_halkyon_flutter/src/feature/auth/widget/profile_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/bloc/card_composer_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_browser_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/composer/card_composer_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/course_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/widget/dictionary_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/model/discussion.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/widget/discussion_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/widget/discussions_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/suggestion_mode.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/widget/explore_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/bloc/inbox_count_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/home_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/book_reader_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/jellyfin_books_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/jellyfin_browser_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/watch_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/bloc/path_editor_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/bloc/path_runner_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/bloc/step_editor_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/path_editor_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/path_runner_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/step_editor_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/note/bloc/note_editor_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/note/widget/note_editor_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/widget/pdf_reader_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/widget/reading_timeline_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/widget/settings_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/bloc/study_session_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_focus.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/study_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/library_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_code_defaults.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_language_scope.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/bloc/jellyfin_tags_bloc.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The router of one person's app: the four tabs in a shell, each with its own
/// stack of screens, and the focused surfaces over them. Every route is built
/// inside the person's scope, so screens read their repositories from
/// [PersonScope]. The app opens at [initialLocation].
GoRouter buildRouter({String initialLocation = RoutePaths.home}) => GoRouter(
  // Every way back ticks, on each navigator (the developer's, 27 Nov 2026).
  observers: [BackHaptics()],
  initialLocation: initialLocation,
  routes: [
    StatefulShellRoute(
      builder: (context, state, navigationShell) => AppShell(
        navigationShell: navigationShell,
        location: state.uri,
        // Inside a studyset, its own bar at the bottom takes the
        // navigation bar's place.
        hidesNavigationBar: RoutePaths.isInsideStudyset(state.uri.path),
        // The inbox's threads with something new.
        profileBadge: (context) =>
            context.select<InboxCountBloc?, int>((bloc) => bloc?.state ?? 0) +
            // And the studysets shared with the person, new to them (D40).
            context.select<NewSharesCubit?, int>(
              (cubit) => cubit?.state.length ?? 0,
            ) +
            // And the invitations waiting for Join or Decline (ADR 0049).
            context.select<InvitationsCubit?, int>(
              (cubit) => cubit?.state.length ?? 0,
            ),
      ),
      navigatorContainerBuilder: tabsContainer,
      // In the order of the shell's destinations.
      branches: [
        StatefulShellBranch(
          observers: [BackHaptics()],
          routes: [
            PaneRoute(
              path: RoutePaths.home,
              build: (context, state) => const HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          observers: [BackHaptics()],
          routes: [
            PaneRoute(
              path: RoutePaths.library,
              build: (context, state) => const LibraryScreen(),
              // Nested, so a studyset's screen sits above the library in the
              // tab's stack.
              routes: [
                GoRoute(
                  path: 'studysets/:id',
                  // Keyed by the id: several studysets' screens can be on
                  // the stack at once, and must not share one page. Named by
                  // its location, so the way up finds it among them. A pane's
                  // page, as `PaneRoute`'s.
                  pageBuilder: (context, state) {
                    final id = state.pathParameters['id']!;
                    return StackedPage<void>(
                      key: ValueKey('studyset-$id'),
                      name: RoutePaths.studyset(id),
                      child: _studysetScreen(
                        context,
                        id,
                        importOnOpen:
                            state.uri.queryParameters['import'] == 'content',
                      ),
                    );
                  },
                ),
                // A course, above the library (ADR 0079, D7).
                PaneRoute(
                  path: 'courses/:id',
                  build: (context, state) =>
                      CourseScreen(courseId: state.pathParameters['id']!),
                ),
              ],
            ),
            // The dictionary of a studyset's language, to add words from.
            PaneRoute(
              path: '/studysets/:studysetId/dictionary',
              build: (context, state) {
                final studysetId = state.pathParameters['studysetId']!;
                return _inStudyset(
                  context,
                  studysetId,
                  (_, _) => DictionaryScreen(studysetId: studysetId),
                );
              },
            ),
            // The Jellyfin server's libraries, from the Library, beside the
            // tabs as a studyset's are (27 Nov 2026).
            PaneRoute(
              path: RoutePaths.jellyfinLibraries,
              build: (context, state) => const JellyfinBrowserScreen(),
            ),
            // Watching from Jellyfin for a studyset: the libraries, or what
            // an item of them holds.
            PaneRoute(
              path: '/studysets/:studysetId/jellyfin',
              build: (context, state) {
                final studysetId = state.pathParameters['studysetId']!;
                return _inStudyset(
                  context,
                  studysetId,
                  (_, _) => JellyfinBrowserScreen(
                    key: ValueKey(state.uri.queryParameters['in']),
                    studysetId: studysetId,
                    parentId: state.uri.queryParameters['in'],
                    name: state.uri.queryParameters['name'],
                  ),
                );
              },
            ),
            // A studyset's books from Jellyfin (ADR 0048, D1).
            PaneRoute(
              path: '/studysets/:studysetId/books',
              build: (context, state) {
                final studysetId = state.pathParameters['studysetId']!;
                return _inStudyset(
                  context,
                  studysetId,
                  (_, _) => JellyfinBooksScreen(
                    key: ValueKey(state.uri.queryParameters['in']),
                    studysetId: studysetId,
                    parentId: state.uri.queryParameters['in'],
                    name: state.uri.queryParameters['name'],
                  ),
                );
              },
            ),
          ],
        ),
        StatefulShellBranch(
          observers: [BackHaptics()],
          routes: [
            PaneRoute(
              path: RoutePaths.explore,
              build: (context, state) => const ExploreScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          observers: [BackHaptics()],
          routes: [
            PaneRoute(
              path: RoutePaths.profile,
              build: (context, state) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),
    // Over the tabs: they need the whole window.
    GoRoute(
      path: '/study/:studysetId',
      builder: (context, state) {
        final person = PersonDependencies.of(context);
        final studysetId = state.pathParameters['studysetId']!;
        return _inStudyset(
          context,
          studysetId,
          // The assistant's pane beside the card from expanded windows on
          // (17 Nov 2026).
          (studyset, _) => AssistantPaneFrame(
            child: MultiBlocProvider(
              providers: [
                BlocProvider(
                  create: (context) => StudySessionBloc(
                    person.studysets,
                    person.cards,
                    person.cardDeletions,
                    person.reviews,
                    person.tags,
                    person.paths,
                    person.settings,
                    studysetId,
                    focus: StudyFocus.fromQuery(state.uri.queryParameters),
                  )..add(const StudySessionEventStarted()),
                ),
                BlocProvider(
                  create: (context) =>
                      JellyfinTagsBloc(person.settings)
                        ..add(const JellyfinTagsEventStarted()),
                ),
              ],
              child: StudyScreen(
                studysetId: studysetId,
                title: studyset.content.title,
              ),
            ),
          ),
        );
      },
    ),
    // A studyset's notes and learning paths in the whole window, as
    // studying, its cards and its files are (the developer's, 19 Dec
    // 2026: the tabs beside them until then).
    // A note, new or stored; the new one's route first, as for cards.
    GoRoute(
      path: '/studysets/:studysetId/notes/new',
      builder: (context, state) =>
          _noteEditor(context, state.pathParameters['studysetId']!),
    ),
    GoRoute(
      path: '/studysets/:studysetId/notes/:noteId',
      builder: (context, state) => _noteEditor(
        context,
        state.pathParameters['studysetId']!,
        noteId: state.pathParameters['noteId'],
      ),
    ),
    // A learning path: worked through, written, and one of its steps
    // written.
    GoRoute(
      path: '/studysets/:studysetId/paths/:pathId',
      builder: (context, state) => _pathRunner(
        context,
        state.pathParameters['studysetId']!,
        state.pathParameters['pathId']!,
      ),
    ),
    GoRoute(
      path: '/studysets/:studysetId/paths/:pathId/edit',
      builder: (context, state) => _pathEditor(
        context,
        state.pathParameters['studysetId']!,
        state.pathParameters['pathId']!,
      ),
    ),
    GoRoute(
      path: '/studysets/:studysetId/paths/:pathId/steps/:stepId',
      builder: (context, state) => _stepEditor(
        context,
        state.pathParameters['studysetId']!,
        state.pathParameters['pathId']!,
        state.pathParameters['stepId']!,
      ),
    ),
    // Browsing a studyset's cards: searching, filtering and changing many at
    // once.
    GoRoute(
      path: '/studysets/:studysetId/flashcards',
      builder: (context, state) => _inStudyset(
        context,
        state.pathParameters['studysetId']!,
        (studyset, all) => FramedScreen(
          child: CardBrowserScreen(
            studyset: studyset,
            all: all,
            subtree: state.uri.queryParameters['subtree'] == '1',
          ),
        ),
      ),
    ),
    // A draft of the studyset looked at in the studyset's own screen, as
    // accepting it would leave it, ticked and accepted (Halkyon's ADR 0065,
    // D17): over the tabs, which it hides.
    GoRoute(
      path: '/studysets/:studysetId/drafts/:threadId',
      builder: (context, state) => _inStudyset(
        context,
        state.pathParameters['studysetId']!,
        (studyset, all) => SuggestionScreen(
          studysetId: studyset.id,
          threadId: state.pathParameters['threadId']!,
        ),
      ),
    ),
    // The composer: writing a studyset's cards, opened on a new card or on
    // one of them. Before the card route: its `new` would otherwise read as
    // a card's id.
    GoRoute(
      path: '/studysets/:studysetId/cards/new',
      builder: (context, state) =>
          _composer(context, state.pathParameters['studysetId']!),
    ),
    GoRoute(
      path: '/studysets/:studysetId/cards/:cardId',
      builder: (context, state) => _composer(
        context,
        state.pathParameters['studysetId']!,
        cardId: state.pathParameters['cardId'],
      ),
    ),
    GoRoute(
      path: RoutePaths.readingTimeline,
      builder: (context, state) => const ReadingTimelineScreen(),
    ),
    // A video of the Jellyfin server, watched in the whole window to learn
    // the words of its subtitles into a studyset.
    GoRoute(
      path: '/watch/:studysetId/:itemId',
      builder: (context, state) {
        final studysetId = state.pathParameters['studysetId']!;
        return _inStudyset(
          context,
          studysetId,
          (_, _) => WatchScreen(
            studysetId: studysetId,
            itemId: state.pathParameters['itemId']!,
          ),
        );
      },
    ),
    // The books of the Jellyfin server, from the Library (ADR 0048, D1),
    // and a book read alone in the whole window (D4).
    GoRoute(
      path: '/books',
      builder: (context, state) => FramedScreen(
        child: JellyfinBooksScreen(
          key: ValueKey(state.uri.queryParameters['in']),
          parentId: state.uri.queryParameters['in'],
          name: state.uri.queryParameters['name'],
        ),
      ),
    ),
    GoRoute(
      path: '/books/read/:itemId',
      builder: (context, state) => BookReaderScreen(
        itemId: state.pathParameters['itemId']!,
        studysetId: state.uri.queryParameters['studyset'],
      ),
    ),
    // A PDF, read in the whole window; at a page when asked.
    GoRoute(
      path: '/pdfs/:pdfId',
      builder: (context, state) => PdfReaderScreen(
        pdfId: state.pathParameters['pdfId']!,
        page: int.tryParse(state.uri.queryParameters['page'] ?? ''),
      ),
    ),
    // A published studyset's discussions, and each of them (ADR 0013).
    GoRoute(
      path: '/discussions/:publicId',
      builder: (context, state) => FramedScreen(
        child: DiscussionsScreen(
          publicId: state.pathParameters['publicId']!,
          topic: state.uri.queryParameters['topic'],
          version: int.tryParse(state.uri.queryParameters['version'] ?? ''),
          title: state.uri.queryParameters['title'],
          ask: targetFromQuery(state.uri.queryParameters['ask']),
        ),
      ),
      routes: [
        GoRoute(
          path: ':questionId',
          builder: (context, state) => FramedScreen(
            child: DiscussionScreen(
              questionId: state.pathParameters['questionId']!,
            ),
          ),
        ),
      ],
    ),
    GoRoute(
      path: RoutePaths.settings,
      builder: (context, state) => const FramedScreen(child: SettingsScreen()),
    ),
    // A link to join a shared studyset, as the app opens it (Halkyon's ADR
    // 0044, D39): the page's own address.
    GoRoute(
      path: '/join/:token',
      builder: (context, state) => FramedScreen(
        child: JoinScreen(token: state.pathParameters['token']!),
      ),
    ),
  ],
);

/// The learning path [pathId] of the studyset [studysetId], to work
/// through; a studyset gone says so.
Widget _pathRunner(BuildContext context, String studysetId, String pathId) {
  final person = PersonDependencies.of(context);
  return _inStudyset(
    context,
    studysetId,
    (studyset, _) => BlocProvider(
      create: (context) => PathRunnerBloc(
        person.paths,
        person.pathProgress,
        person.settings,
        studysetId,
        pathId,
      )..add(const PathRunnerEventStarted()),
      child: FramedScreen(
        child: PathRunnerScreen(studysetId: studysetId, pathId: pathId),
      ),
    ),
  );
}

/// The learning path [pathId] of the studyset [studysetId], to write.
/// Leaving closes its bloc, which saves what is unsaved.
Widget _pathEditor(BuildContext context, String studysetId, String pathId) {
  final person = PersonDependencies.of(context);
  return _inStudyset(
    context,
    studysetId,
    (studyset, _) => BlocProvider(
      create: (context) => PathEditorBloc(
        person.paths,
        person.tags,
        person.stepDeletions,
        studysetId,
        pathId,
      )..add(const PathEditorEventStarted()),
      child: FramedScreen(
        child: PathEditorScreen(studysetId: studysetId, pathId: pathId),
      ),
    ),
  );
}

/// The step [stepId] of the learning path [pathId], to write. Leaving
/// closes its bloc, which saves what is unsaved.
Widget _stepEditor(
  BuildContext context,
  String studysetId,
  String pathId,
  String stepId,
) {
  final person = PersonDependencies.of(context);
  return _inStudyset(
    context,
    studysetId,
    (studyset, _) => BlocProvider(
      create: (context) =>
          StepEditorBloc(person.paths, pathId, stepId)
            ..add(const StepEditorEventStarted()),
      child: const FramedScreen(child: StepEditorScreen()),
    ),
  );
}

Widget _studysetScreen(
  BuildContext context,
  String id, {
  bool importOnOpen = false,
}) => _inStudyset(
  context,
  id,
  (studyset, all) =>
      StudysetScreen(studyset: studyset, all: all, importOnOpen: importOnOpen),
  wayBack: (
    label: AppLocalizations.of(context).studysetBackToLibrary,
    onPressed: () => context.go(RoutePaths.library),
  ),
);

/// The studyset [id] among the person's dependencies above [context], for
/// [builder]'s screen, as the library's routes give it: within suggestion
/// mode, as the suggestion would leave it (Halkyon's ADR 0065, D17).
Widget inStudyset(
  BuildContext context,
  String id,
  Widget Function(Studyset studyset, List<Studyset> all) builder,
) => _inStudyset(context, id, builder);

/// The studyset [id] among the person's, for [builder]'s screen, its text
/// set for the studyset's languages ([StudysetLanguageScope]); a studyset
/// gone (deleted, or an old link) says so, leading back by [wayBack].
Widget _inStudyset(
  BuildContext context,
  String id,
  Widget Function(Studyset studyset, List<Studyset> all) builder, {
  ({String label, VoidCallback onPressed})? wayBack,
}) => FoundById<Studyset>(
  id: id,
  items: PersonDependencies.of(context).studysets.watchAll,
  idOf: (studyset) => studyset.id,
  wayBack: wayBack,
  builder: (studyset, all) => StudysetLanguageScope(
    studyset: studyset,
    all: all,
    // New code blocks start in its language of them (Halkyon's ADR 0062,
    // D10).
    child: StudysetCodeDefaults(
      studyset: studyset,
      all: all,
      studysets: PersonDependencies.of(context).studysets,
      // Files added on its screens are its own, sealed where it is private
      // (ADR 0019).
      // Every screen of a studyset washes its colour, its own or the nearest
      // above it.
      child: StudysetFiles(
        studysetId: studyset.id,
        child: ScreenColor(
          color:
              PaletteColor.byName(colorNameOf(studyset.id, all))?.background ??
              Brand.primary,
          // What the person may do there, shared with them as a Viewer or
          // not (Halkyon's ADR 0044, D30, D35, D36).
          child: StudysetAccess(
            shared: studyset.isShared,
            viewOnly: studyset.viewOnly,
            // Opened, a studyset someone shared is no longer new (D40).
            child: MarksShareSeen(
              space: studyset.sharedIn,
              child: builder(studyset, all),
            ),
          ),
        ),
      ),
    ),
  ),
);

/// The note [noteId] of the studyset [studysetId], or a new one without; a
/// studyset gone (deleted, or an old link) says so. Leaving the note closes
/// its bloc, which saves what is unsaved.
Widget _noteEditor(BuildContext context, String studysetId, {String? noteId}) {
  final person = PersonDependencies.of(context);
  return _inStudyset(
    context,
    studysetId,
    (_, _) => BlocProvider(
      create: (context) =>
          NoteEditorBloc(person.notes, person.tags, studysetId, noteId: noteId)
            ..add(const NoteEditorEventStarted()),
      child: const FramedScreen(child: NoteEditorScreen()),
    ),
  );
}

/// The composer of the studyset [studysetId]'s cards, opened on [cardId] if
/// given; a studyset gone (deleted, or an old link) says so.
Widget _composer(BuildContext context, String studysetId, {String? cardId}) {
  final person = PersonDependencies.of(context);
  return _inStudyset(
    context,
    studysetId,
    (studyset, _) => FramedScreen(
      child: BlocProvider(
        create: (context) => CardComposerBloc(
          person.cards,
          person.tags,
          studysetId,
          drafts: person.cardDrafts,
        )..add(const CardComposerEventStarted()),
        child: CardComposerScreen(
          studysetTitle: studyset.content.title,
          initialCardId: cardId,
        ),
      ),
    ),
  );
}
