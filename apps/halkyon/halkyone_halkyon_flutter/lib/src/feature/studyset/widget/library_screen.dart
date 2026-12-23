import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/subject.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/widget/anki_import_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/widget/add_missing_files.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/widget/import_archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_topic.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/assistant_field.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/bloc/courses_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/course_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/course_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/widget/export_library.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/widget/start_practising.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/bloc/published_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/widget/share_button.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/studyset_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/model/library_shelves.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/delete_studyset.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/delete_studysets.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/deleted_studyset_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/material_menu.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/selectable_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/sliver_card_rows.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_language_scope.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_navigation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/subject_look.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/subject_picker.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The library tab: the person's studysets as cards in a grid, on shelves
/// as Vaia's (ADR 0041, D8), their courses among them (ADR 0079, A6), a switch
/// at the top showing either alone: the favourites (their shelf back on 21 Nov
/// 2026, beside Home's), then those studied or changed in the last 7 days,
/// the last month and before, narrowed to one subject
/// where the person chose one; archived ones in a section of their own
/// below, closed until opened. A search above the grid finds studysets by title and secondary
/// title, archived ones too.
///
/// Creating a studyset is a floating button in compact windows, which slides
/// away while reading onwards, and a button in the app bar from medium
/// windows on.
class const LibraryScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final person = PersonDependencies.of(context);
    return BlocProvider(
      create: (context) => StudysetListBloc(
        person.studysets,
        person.studysetProgress,
        person.cards,
        person.paths,
        person.pdfSources,
        person.reviews,
        person.pathProgress,
      )..add(const StudysetListEventStarted()),
      child: BlocProvider(
        create: (context) => PublishedCubit(person.publishing),
        // the person's courses among them (ADR 0079, A6)
        child: BlocProvider(
          create: (context) => CoursesCubit(person.courses, person.studysets),
          child: const _Library(),
        ),
      ),
    );
  }
}

class const _Library() extends StatefulWidget {
  @override
  State<_Library> createState() => _LibraryState();
}

class _LibraryState() extends State<_Library> {
  /// Whether only what has something to study now shows, as a pull down
  /// asks (the developer's list of 17 Dec 2026, Molly's unread chats).
  var _toStudy = false;
  final _query = TextEditingController();

  /// The section scrolled into, named under the title; none at the top.
  final _section = ValueNotifier<String?>(null);

  /// The grid, to scroll back to its top from the title.
  final _grid = GlobalKey<_GridState>();

  /// The studysets selected, to delete them together; null while none are
  /// being selected (the developer's, 20 Dec 2026).
  Set<String>? _selected;

  void _select(Set<String>? selected) => setState(() => _selected = selected);

  /// Asks, then deletes the studysets selected, and stops selecting.
  Future<void> _deleteSelected(BuildContext context) async {
    final state = context.read<StudysetListBloc>().state;
    final selected = _selected;
    if (selected == null || state is! StudysetListStateLoaded) {
      return;
    }
    if (await deleteStudysets(context, selected, progress: state.progress) &&
        mounted) {
      _select(null);
    }
  }

  /// The grid scrolled into [section], or out of every one.
  void _scrolledInto(String? section) {
    if (mounted) {
      _section.value = section;
    }
  }

  @override
  void dispose() {
    _query.dispose();
    _section.dispose();
    super.dispose();
  }

  /// Asks what to import as new studysets, and imports it: an Anki deck,
  /// which becomes a studyset of its own, or an archive, a studyset with
  /// everything in it and its progress, opened once in. Learning paths and
  /// flashcards as text go into a studyset, from its Import content.
  Future<void> _import(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final chosen = await showAdaptiveSheet<_LibraryImport>(
      context,
      builder: (sheetContext) => SheetScaffold(
        title: l10n.libraryImport,
        body: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(LucideIcons.graduationCap),
              title: Text(l10n.studysetImportAnki),
              subtitle: Text(l10n.libraryImportAnkiHint),
              onTap: () => Navigator.of(sheetContext).pop(_LibraryImport.anki),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(LucideIcons.archive),
              title: Text(l10n.libraryImportArchive),
              subtitle: Text(l10n.libraryImportArchiveHint),
              onTap: () =>
                  Navigator.of(sheetContext).pop(_LibraryImport.archive),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(LucideIcons.fileCheck),
              title: Text(l10n.libraryMissingFiles),
              subtitle: Text(l10n.libraryMissingFilesHint),
              onTap: () =>
                  Navigator.of(sheetContext).pop(_LibraryImport.missingFiles),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted) {
      return;
    }
    switch (chosen) {
      case _LibraryImport.anki:
        await importFromAnki(context);
      case _LibraryImport.archive:
        if (await importArchive(context) case final id? when context.mounted) {
          context.go(RoutePaths.studyset(id));
        }
      case _LibraryImport.missingFiles:
        await addMissingFiles(context);
      case null:
        break;
    }
  }

  /// Syncs, and asks again which studysets are published.
  void _refresh(BuildContext context) {
    context.read<SyncStatusBloc>().add(const SyncStatusEventSyncRequested());
    unawaited(context.read<PublishedCubit>().refresh());
  }

  Future<void> _create(BuildContext context) async {
    final bloc = context.read<StudysetListBloc>();
    final content = await showStudysetSheet(context);
    if (content == null || !context.mounted) {
      return;
    }
    if (PersonDependencies.of(context).studysets.keysMissing) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).privacyKeysMissing),
        ),
      );
      return;
    }
    bloc.add(StudysetListEventCreateRequested(content));
  }

  /// Asks what to create, a studyset or a course (the developer's list of 17
  /// Dec 2026: from one button, as a studyset's Add material asks).
  Future<void> _createWhat(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final course = await showTileChoice(
      context,
      title: l10n.libraryCreate,
      choices: [
        (
          icon: LucideIcons.libraryBig,
          label: l10n.libraryCreateStudysetTile,
          value: false,
        ),
        (
          icon: LucideIcons.route,
          label: l10n.libraryCreateCourseTile,
          value: true,
        ),
      ],
    );
    if (course == null || !context.mounted) {
      return;
    }
    await (course ? _newCourse(context) : _create(context));
  }

  /// Makes a course and opens it (ADR 0079, D7).
  Future<void> _newCourse(BuildContext context) async {
    final courses = PersonDependencies.of(context).courses;
    final router = GoRouter.of(context);
    if (await showCourseSheet(context) case final content?) {
      final id = await courses.create(content);
      unawaited(router.push<void>(RoutePaths.course(id)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final wide = context.windowSize.isAtLeastMedium;
    // A Refresh in the menu where sync is asked for (12 Dec's); pulling the
    // list down narrows it to what is to study (the developer's, 17 Dec 2026).
    final create = wide
        ? null
        : FloatingActionButton(
            tooltip: l10n.libraryCreate,
            onPressed: ticked(() => _createWhat(context)),
            child: const Icon(LucideIcons.plus),
          );
    final asks = assistantOn(context);
    // Searching the web at the lower left, Create studyset at the lower
    // right (decided 2026-10-16, as Vaia has them), staying where they are
    // while the list scrolls, which ends with room for them (the
    // developer's, 19 Dec 2026: steadier than their sliding away).
    final selected = _selected;
    final fab = switch ((asks, create)) {
      _ when selected != null => null,
      (true, final create?) => AssistantButton(
        topic: const AssistantTopicLearning(),
        end: create,
      ),
      (true, null) => const AssistantButton(
        topic: AssistantTopicLearning(),
      ),
      (false, _) => create,
    };
    final screen = TopGradient(
      color: Brand.primary,
      background: theme.colorScheme.surfaceContainerLow,
      child: Scaffold(
        // The cards stand out from it by their shadow.
        backgroundColor: Colors.transparent,
        // The keyboard covers the screen rather than shrinking it while the
        // assistant's field is open, which lifts itself above it (D69).
        resizeToAvoidBottomInset: !composerOpen(context),
        // The search grows out of its button, Ctrl+K opening it too
        // (the developer's, 27 Nov and 17 Dec 2026).
        appBar: SearchAppBar(
          backgroundColor: Colors.transparent,
          systemOverlayStyle: TopGradient.overlayStyle(context),
          controller: _query,
          hintText: l10n.librarySearchHint,
          searchTooltip: l10n.librarySearchTooltip,
          onChanged: (_) => setState(() {}),
          // The section scrolled into small beneath it, as the
          // Profile's tab (the developer's list of 17 Dec 2026).
          title: ValueListenableBuilder(
            valueListenable: _section,
            builder: (context, section, _) => FoldingTitle(
              title: selected == null
                  ? l10n.libraryTitle
                  : l10n.librarySelected(selected.length),
              section: section,
              onTap: () => _grid.currentState?._toTop(),
            ),
          ),
          leading: selected == null
              ? null
              : IconButton(
                  icon: const Icon(LucideIcons.x),
                  tooltip: l10n.librarySelectEnd,
                  onPressed: () => _select(null),
                ),
          actions: selected != null
              ? [
                  IconButton(
                    icon: const Icon(LucideIcons.listChecks),
                    tooltip: l10n.librarySelectAll,
                    onPressed: () => _grid.currentState?._selectShown(),
                  ),
                  IconButton(
                    icon: const Icon(LucideIcons.trash2),
                    color: theme.colorScheme.error,
                    tooltip: l10n.librarySelectDelete,
                    onPressed: selected.isEmpty
                        ? null
                        : () => unawaited(_deleteSelected(context)),
                  ),
                ]
              : [
                  // The person's Jellyfin (ADR 0048, D1).
                  const _JellyfinButton(),
                  // Import, Export, Join and Refresh behind one button (a
                  // course is created beside a studyset, 17 Dec 2026).
                  PopupMenuButton<_LibraryOption>(
                    icon: const Icon(LucideIcons.ellipsisVertical),
                    tooltip: l10n.libraryOptions,
                    onSelected: (option) => switch (option) {
                      _LibraryOption.select => _select(const {}),
                      _LibraryOption.import => unawaited(_import(context)),
                      _LibraryOption.export => unawaited(
                        exportLibrary(context),
                      ),
                      _LibraryOption.join => unawaited(
                        showJoinSpace(context),
                      ),
                      _LibraryOption.refresh => _refresh(context),
                      _LibraryOption.about => unawaited(
                        showAboutSheet(context, _aboutLibrary),
                      ),
                    },
                    itemBuilder: (context) => [
                      for (final (option, icon, text) in [
                        (
                          _LibraryOption.select,
                          LucideIcons.listChecks,
                          l10n.librarySelect,
                        ),
                        (
                          _LibraryOption.import,
                          LucideIcons.fileInput,
                          l10n.libraryImport,
                        ),
                        (
                          _LibraryOption.export,
                          LucideIcons.fileOutput,
                          l10n.libraryExportTitle,
                        ),
                        (
                          _LibraryOption.join,
                          LucideIcons.link,
                          l10n.libraryJoin,
                        ),
                        (
                          _LibraryOption.refresh,
                          LucideIcons.refreshCw,
                          l10n.libraryRefresh,
                        ),
                        (
                          _LibraryOption.about,
                          LucideIcons.circleQuestionMark,
                          l10n.libraryAbout,
                        ),
                      ])
                        PopupMenuItem(
                          value: option,
                          child: ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(icon),
                            title: Text(text),
                          ),
                        ),
                    ],
                  ),
                  if (wide)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: FilledButton.tonalIcon(
                        onPressed: ticked(() => _createWhat(context)),
                        icon: const Icon(LucideIcons.plus),
                        label: Text(l10n.libraryCreate),
                      ),
                    ),
                ],
        ),
        // Over the fade above the navigation bar on a phone, which the
        // screen paints beneath it, its cards running on beneath both.
        extendBody: true,
        floatingActionButtonLocation: FrameFade.buttonLocation(
          context,
          switch ((asks, create)) {
            (true, _?) => FloatingActionButtonLocation.centerFloat,
            (true, null) => FloatingActionButtonLocation.startFloat,
            (false, _) => FloatingActionButtonLocation.endFloat,
          },
        ),
        floatingActionButton: fab,
        bottomNavigationBar: const FrameFade(),
        body: BlocBuilder<StudysetListBloc, StudysetListState>(
          builder: (context, state) => switch (state) {
            StudysetListStateLoading() => const _LoadingGrid(),
            StudysetListStateFailed() => const _Pullable(
              child: _Failed(),
            ),
            // Empty only without courses either: with some, the shelves
            // hold them (the developer's, 18 Dec 2026).
            StudysetListStateLoaded(studysets: [], deleted: [])
                when !_hasCourses(context) =>
              const _Pullable(child: _EmptyLibrary()),
            StudysetListStateLoaded(
              :final studysets,
              :final progress,
              :final deleted,
            ) =>
              _Grid(
                key: _grid,
                onSection: _scrolledInto,
                studysets: studysets,
                progress: progress,
                deleted: deleted,
                query: _query.text,
                toStudy: _toStudy,
                selected: selected,
                onSelected: _select,
                onToStudy: (on) {
                  // Felt as the list narrows or widens again.
                  tick();
                  setState(() => _toStudy = on);
                },
              ),
          },
        ),
      ),
    );
    // Back and Escape stop selecting; a search open closes first.
    return AppShortcut(
      activator: const SingleActivator(LogicalKeyboardKey.escape),
      onPressed: selected == null ? null : () => _select(null),
      child: PopScope(
        canPop: selected == null,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _query.text.isEmpty) {
            _select(null);
          }
        },
        child: screen,
      ),
    );
  }
}

/// While the studysets are read: skeletons of their cards, laid out as the
/// grid lays them out, shimmering (decided 2026-11-01, as Vaia shows its
/// library loading, over a spinner).
class const _LoadingGrid() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Shimmer(
    child: CustomScrollView(
      physics: const NeverScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(_GridState._spacing),
          sliver: SliverGrid.builder(
            gridDelegate: _GridState._layout,
            itemCount: 6,
            itemBuilder: (context, index) => const _SkeletonCard(),
          ),
        ),
      ],
    ),
  );
}

/// A studyset's card as a skeleton: its colour's strip, its title and
/// secondary title, what it holds, its progress.
class const _SkeletonCard() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Card(
    child: Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(width: 40, height: 6, radius: 3),
          SizedBox(height: 16),
          FractionallySizedBox(
            widthFactor: 0.7,
            child: SkeletonBox(height: 18),
          ),
          SizedBox(height: 8),
          FractionallySizedBox(
            widthFactor: 0.45,
            child: SkeletonBox(height: 14),
          ),
          Spacer(),
          FractionallySizedBox(
            widthFactor: 0.55,
            child: SkeletonBox(height: 12),
          ),
          SizedBox(height: 12),
          SkeletonBox(height: 6, radius: 3),
        ],
      ),
    ),
  );
}

/// The studysets couldn't be read: why, and a way to try again.
class const _Failed() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.circleAlert,
              size: 48,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(
              l10n.libraryUnreadable,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.read<StudysetListBloc>().add(
                const StudysetListEventRetried(),
              ),
              child: Text(l10n.libraryRetry),
            ),
          ],
        ),
      ),
    );
  }
}

/// Whether the courses' shelf has something to show: a course, or that
/// they couldn't be read.
bool _hasCourses(BuildContext context) => context.select<CoursesCubit, bool>(
  (cubit) => cubit.state.failed || (cubit.state.courses?.isNotEmpty ?? false),
);

/// A line in the middle of the library, such as "No studysets yet".
/// Syncs now, and asks which studysets are out on Explore: what pulling
/// the library down does.
Future<void> _syncNow(BuildContext context) => Future.wait([
  syncAndWait(context.read<SyncStatusBloc>()),
  context.read<PublishedCubit>().refresh(),
]);

/// [child] in the whole room, pulled down to sync as the studysets are:
/// an empty library too, as its studysets may only be on their way.
class const _Pullable({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final room = CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [SliverFillRemaining(hasScrollBody: false, child: child)],
    );
    return AppRefreshIndicator(onRefresh: () => _syncNow(context), child: room);
  }
}

/// What an empty library says: until this device's first sync has gone
/// through (decided 2026-10-17), that the library is on its way, as it
/// comes all at once; then that there are no studysets yet.
class const _EmptyLibrary() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = context.watch<SyncStatusBloc>().state;
    if (status.syncedHere || status.hasTrouble) {
      return _Message(l10n.libraryEmpty);
    }
    final instance =
        InstanceScope.maybeOf(context)?.choice.current?.name ??
        Dependencies.of(context).serverName;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const AppLoadingIndicator(),
        _Message(l10n.libraryOnItsWay(instance)),
      ],
    );
  }
}

class const _Message(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// The cards: active studysets, then the archive's section, then Recently
/// deleted's (open at first, as Vaia shows it), saying how long they wait.
class const _Grid({
  /// Called with the section scrolled into, the one whose header has gone
  /// under the app bar, or none.
  required final ValueChanged<String?> onSection,
  required final List<Studyset> studysets,
  required final Map<String, StudyProgress> progress,
  required final List<Studyset> deleted,
  required final String query,

  /// Whether only the studysets with something to study now show.
  required final bool toStudy,

  /// Shows only those, or everything again.
  required final ValueChanged<bool> onToStudy,

  /// The studysets selected; null while none are being selected.
  required final Set<String>? selected,
  required final ValueChanged<Set<String>> onSelected,
  super.key,
}) extends StatefulWidget {
  @override
  State<_Grid> createState() => _GridState();
}

/// The room the floating buttons take at the foot: a button's 56 and the
/// 16 it stands above the navigation bar.
const _buttonsRoom = 72.0;

class _GridState() extends State<_Grid> with TickerProviderStateMixin {
  /// Whether the sections are open: both folded as the library opens,
  /// Recently deleted too since 2 Dec 2026 (the developer's), its count
  /// saying what it holds; a tap opens them while the library stays.
  var _archiveOpen = false;
  var _deletedOpen = false;

  /// Whether the sections are open during a search: each search opens
  /// them, so their matches show, and a tap folds them until it ends.
  var _archiveOpenInSearch = true;
  var _deletedOpenInSearch = true;

  /// Each notch of a mouse's wheel glides (halkyone_ui, 17 Nov 2026).
  final _scroll = SmoothWheelScrollController();

  /// The sections whose cards are coming in or going, by name, each with
  /// its wave's clock (the developer's list of 17 Dec 2026: a section
  /// opening scrolls to its top, its cards coming in one after another,
  /// row by row; closing takes them out the other way round, then folds).
  final _waves = <String, AnimationController>{};

  /// The sections whose cards are going, still open until they are gone.
  final _closing = <String>{};

  /// Each section's header, to scroll to as it opens.
  final _headers = <String, GlobalKey>{};

  /// How many cards a wave brings in one after another; those after come
  /// with the last of them.
  static const _waveCards = 12;

  /// The studysets that can be selected, in the order they show, as built
  /// last; and the one tapped last, from which Shift selects on.
  var _selectable = <String>[];
  String? _tapped;

  /// Selects every studyset shown beside those selected before; none of
  /// them where all were.
  void _selectShown() {
    final selected = widget.selected ?? const {};
    widget.onSelected(
      selected.containsAll(_selectable)
          ? selected.difference({..._selectable})
          : {...selected, ..._selectable},
    );
  }

  /// Selects [id] or no longer; with Shift held, everything from the one
  /// tapped before to it.
  void _toggleSelected(String id) {
    final selected = widget.selected ?? const {};
    final from = _selectable.indexOf(_tapped ?? '');
    final to = _selectable.indexOf(id);
    _tapped = id;
    if (HardwareKeyboard.instance.isShiftPressed && from >= 0 && to >= 0) {
      widget.onSelected({
        ...selected,
        ..._selectable.sublist(math.min(from, to), math.max(from, to) + 1),
      });
      return;
    }
    widget.onSelected(
      selected.contains(id) ? (selected.difference({id})) : {...selected, id},
    );
  }

  /// The sections' names and labels, in the list's order, as built last.
  var _sections = <(String, String)>[];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_followSection);
  }

  /// Names the section scrolled into: the last whose header has gone
  /// wholly under the app bar, none before the first's has (as long as
  /// some of a header shows, it names its section itself).
  void _followSection() {
    if (!mounted || !_scroll.hasClients) {
      return;
    }
    final pixels = _scroll.position.pixels;
    String? current;
    for (final (name, label) in _sections) {
      final box = _headers[name]?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) {
        continue;
      }
      final viewport = RenderAbstractViewport.maybeOf(box);
      if (viewport == null) {
        continue;
      }
      final top = viewport.getOffsetToReveal(box, 0).offset;
      if (top + box.size.height > pixels + 0.5) {
        break;
      }
      current = label;
    }
    widget.onSection(current);
  }

  /// Back to the top, the menus above the sections with it.
  void _toTop() {
    if (!_scroll.hasClients) {
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(0);
    } else {
      _scroll.animateTo(
        0,
        duration: TabTopScroll.duration,
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    for (final wave in _waves.values) {
      wave.dispose();
    }
    // Gone with the grid (a search matching nothing, the library emptied):
    // no section under the title then, once the frame is over.
    final onSection = widget.onSection;
    WidgetsBinding.instance.addPostFrameCallback((_) => onSection(null));
    _scroll.dispose();
    super.dispose();
  }

  /// Opens the section [name] of [count] cards, or closes it where [open],
  /// [toggle] doing so: opening, its cards come in as a wave and its header
  /// scrolls to the top; closing, they go first. At once without
  /// animations.
  void _fold(
    String name, {
    required bool open,
    required int count,
    required VoidCallback toggle,
  }) {
    final wave = _waves[name];
    if (wave != null && _closing.remove(name)) {
      // Tapped again while its cards go: they come back.
      setState(() {});
      unawaited(wave.forward().whenComplete(() => _settled(name, wave)));
      return;
    }
    _waves.remove(name)?.dispose();
    if (MediaQuery.disableAnimationsOf(context)) {
      toggle();
      if (!open) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _toHeader(name));
      }
      return;
    }
    final next = AnimationController(
      vsync: this,
      duration: Stagger.total(math.min(count, _waveCards)),
    );
    _waves[name] = next;
    if (open) {
      next.value = 1;
      setState(() => _closing.add(name));
      unawaited(
        next.reverse().whenComplete(() {
          if (!mounted || _waves[name] != next || !_closing.remove(name)) {
            return;
          }
          _waves.remove(name);
          next.dispose();
          toggle();
          setState(() {});
        }),
      );
    } else {
      toggle();
      setState(() {});
      unawaited(next.forward().whenComplete(() => _settled(name, next)));
      WidgetsBinding.instance.addPostFrameCallback((_) => _toHeader(name));
    }
  }

  /// The wave of [name] come in: its cards stand as they are.
  void _settled(String name, AnimationController wave) {
    if (!mounted || _waves[name] != wave) {
      return;
    }
    _waves.remove(name);
    wave.dispose();
    setState(() {});
  }

  /// Scrolls the header of [name] to the top of the list, as far as there
  /// is room below it.
  void _toHeader(String name) {
    final header = _headers[name]?.currentContext;
    if (!mounted || header == null) {
      return;
    }
    Scrollable.ensureVisible(
      header,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  /// The header of the section [name], open or not as [open] says unless
  /// its cards are going, [toggle] opening or closing it.
  Widget _header(
    String name, {
    required String label,
    required int count,
    required bool open,
    required VoidCallback toggle,
  }) {
    _sections.add((name, label));
    return _SectionHeader(
      key: _headers.putIfAbsent(name, GlobalKey.new),
      label: label,
      count: count,
      open: open && !_closing.contains(name),
      onToggle: () => _fold(name, open: open, count: count, toggle: toggle),
    );
  }

  /// Card [index] of the section [name], in its wave while one runs.
  Widget _waved(String name, int index, Widget card) {
    final wave = _waves[name];
    return StaggeredRowTransition(
      animation: wave == null
          ? kAlwaysCompleteAnimation
          : Stagger.row(
              wave,
              math.min(index, _waveCards),
              total: wave.duration!,
            ),
      child: card,
    );
  }

  /// The To study chip, scrolled into view in its row as it comes.
  final _toStudyChip = GlobalKey();

  /// Whether a pointer hovers the row of menus, which offers To study
  /// unselected, as a card offers its heart (the developer's, 18 Dec 2026:
  /// a mouse can't pull the list down).
  var _hoveringMenus = false;

  @override
  void didUpdateWidget(_Grid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query.isEmpty && widget.query.isNotEmpty) {
      _archiveOpenInSearch = true;
      _deletedOpenInSearch = true;
    }
    if (widget.toStudy && !oldWidget.toStudy) {
      _showToStudyChip();
    }
  }

  /// Where a phone runs out of room, the row shows the To study chip
  /// coming, and again as its × grows in.
  void _showToStudyChip() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_toStudyChip.currentContext case final chip? when chip.mounted) {
      Scrollable.ensureVisible(
        chip,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: MediaQuery.disableAnimationsOf(chip)
            ? Duration.zero
            : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  });

  static const _spacing = 12.0;

  // The skeletons' grid while the studysets are read: as many columns as
  // fit cards up to 400 dp wide, as SliverCardRows lays the cards out, each as
  // tall as a card with its subject at the text's own size.
  static const _layout = SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: 400,
    mainAxisExtent: 199,
    crossAxisSpacing: _spacing,
    mainAxisSpacing: _spacing,
  );

  /// How well [item] matches [query], lower first: its title starting
  /// with it, a word of its title starting with it, its title holding it,
  /// then its secondary title alike; null for no match.
  static int? _rankOf(LibraryItem item, String query) {
    int? rankIn(String? text) {
      final lower = text?.toLowerCase();
      if (lower == null || !lower.contains(query)) {
        return null;
      }
      if (lower.startsWith(query)) {
        return 0;
      }
      return lower.contains(
            RegExp(r'(^|[^\p{L}\p{N}])' + RegExp.escape(query), unicode: true),
          )
          ? 1
          : 2;
    }

    if (rankIn(item.title) case final rank?) {
      return rank;
    }
    if (rankIn(item.secondaryTitle) case final rank?) {
      return 3 + rank;
    }
    return null;
  }

  /// The studysets out on Explore, as last known.
  var _published = const <String>{};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    _published = context.watch<PublishedCubit>().state;
    // The sections as this build lists them, followed once laid out.
    _sections = [];
    WidgetsBinding.instance.addPostFrameCallback((_) => _followSection());
    final query = widget.query.trim().toLowerCase();
    final searching = query.isNotEmpty;
    // Whose the device keeps, a search looking within them, the dropdown
    // staying in view, as the subject's does (the developer's, 18 Dec
    // 2026; it had looked in them all since 16 Nov 2026).
    final sets = LibrarySets.named(
      context.select<DeviceSettingsBloc, String?>(
        (settings) => settings.state.librarySets,
      ),
    );
    final othersOwn = context.watch<SpaceOwnersCubit>().state;
    bool inTab(Studyset studyset) => sets.holds(studyset, othersOwn);
    final studysets = [
      for (final studyset in widget.studysets)
        if (inTab(studyset)) studyset,
    ];
    // Narrowed to the subject the device keeps, while one is in use (ADR
    // 0041, D8); all of them otherwise.
    final inUse = subjectsInUse(studysets);
    final kept = Subject.byId(
      context.select<DeviceSettingsBloc, String?>(
        (settings) => settings.state.librarySubject,
      ),
    );
    final subject = inUse.contains(kept) ? kept : null;
    // The shelves folded on this device (decided 17 Nov 2026); a search
    // shows its matches from every shelf, folded or not.
    final folded = context.select<DeviceSettingsBloc, Set<String>>(
      (settings) => settings.state.foldedShelves,
    );
    // Studysets, courses or both, as the device keeps it (the developer's,
    // 19 Dec 2026).
    final kind = LibraryKind.named(
      context.select<DeviceSettingsBloc, String?>(
        (settings) => settings.state.libraryKind,
      ),
    );
    final courses = context.watch<CoursesCubit>().state;
    bool listed(LibraryItem item) =>
        (!searching || _rankOf(item, query) != null) &&
        switch (item) {
          LibraryStudyset(:final studyset) =>
            kind != LibraryKind.courses &&
                (subject == null || filedUnder(studyset, subject)) &&
                (!widget.toStudy ||
                    (widget.progress[studyset.id]?.invited ?? 0) > 0),
          // A course has nothing due itself: what is to study is its
          // studysets'.
          LibraryCourse(:final course) =>
            kind != LibraryKind.studysets &&
                !widget.toStudy &&
                sets.holdsCourse(course) &&
                (subject == null ||
                    courseFiledUnder(course, subject, courses.studysets)),
        };
    final items = [
      for (final item in <LibraryItem>[
        for (final studyset in studysets) LibraryStudyset(studyset),
        for (final course in courses.courses ?? const <Course>[])
          LibraryCourse(course),
      ])
        if (listed(item)) item,
    ];
    final active = [
      for (final item in items)
        if (!item.isArchived) item,
    ];
    final shelves = shelvesOf(
      active,
      progress: widget.progress,
      now: clock.now().toUtc(),
    );
    // A search lists its matches by how well they match, in one grid, the
    // shelves' order within the same rank.
    final ranked = searching
        ? ([
                for (final (index, item) in [
                  for (final listed in shelves.values) ...listed,
                ].indexed)
                  (rank: _rankOf(item, query)!, index: index, item: item),
              ]..sort(
                (a, b) => a.rank != b.rank
                    ? a.rank.compareTo(b.rank)
                    : a.index.compareTo(b.index),
              ))
              .map((match) => match.item)
              .toList()
        : const <LibraryItem>[];
    // What is to study is neither archived nor deleted.
    final archived = mostRecentFirst([
      if (!widget.toStudy)
        for (final item in items)
          if (item.isArchived) item,
    ], widget.progress);
    final deleted = [
      if (!widget.toStudy)
        for (final studyset in widget.deleted)
          if (inTab(studyset) && listed(LibraryStudyset(studyset))) studyset,
    ];
    // The courses couldn't be read: said above the studysets, which show.
    final coursesUnreadable =
        courses.failed && kind != LibraryKind.studysets && !searching;
    // A search opens the sections, so their matches show, and a tap folds
    // them for the rest of it; closing the search brings them back as the
    // person left them.
    final archiveOpen = searching ? _archiveOpenInSearch : _archiveOpen;
    final deletedOpen = searching ? _deletedOpenInSearch : _deletedOpen;
    final selecting = widget.selected != null;
    if (!selecting) {
      _tapped = null;
    }
    _selectable = [
      for (final item in [
        if (searching)
          ...ranked
        else
          for (final MapEntry(key: shelf, value: listed) in shelves.entries)
            if (!folded.contains(shelf.name)) ...listed,
        if (archiveOpen) ...archived,
      ])
        if (item
            case LibraryStudyset(
              :final studyset,
            )
            when _canDelete(studyset, othersOwn))
          studyset.id,
    ];
    final list = CustomScrollView(
      controller: _scroll,
      // Pullable however few studysets there are.
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        // One row, as Vaia's: what is listed, the subject, then whose (the
        // developer's, 17 Nov and 20 Dec 2026); above a message saying
        // none are there, so the way back stays in view.
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(_spacing, 4, 0, 0),
            // One row, swiped sideways where a phone runs out of room, as
            // every list's filters (ADR 0061), so that the chip stays
            // beside the dropdowns.
            child: MouseRegion(
              onEnter: (_) => setState(() => _hoveringMenus = true),
              onExit: (_) => setState(() => _hoveringMenus = false),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsetsDirectional.only(end: 16),
                child: Row(
                  spacing: 8,
                  children: [
                    _KindDropdown(selected: kind),
                    _SubjectDropdown(subjects: inUse, selected: subject),
                    _SetsDropdown(selected: sets),
                    // Beside the dropdowns, growing in and shrinking away as
                    // the pull narrows the list and a tap widens it again (the
                    // developer's, 18 Dec 2026), its room kept while hidden,
                    // so that nothing moves as it comes and goes (the
                    // developer's, 19 Dec 2026: the row grew under the
                    // pointer, and the screen below it with it).
                    NotificationListener<SizeChangedLayoutNotification>(
                      onNotification: (_) {
                        if (widget.toStudy) {
                          _showToStudyChip();
                        }
                        return true;
                      },
                      child: SizeChangedLayoutNotifier(
                        child: _ToStudyChip(
                          key: _toStudyChip,
                          shown: widget.toStudy || _hoveringMenus,
                          selected: widget.toStudy,
                          onChanged: widget.onToStudy,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (coursesUnreadable)
          SliverToBoxAdapter(child: _Message(l10n.coursesUnreadable)),
        if (active.isEmpty &&
            archived.isEmpty &&
            deleted.isEmpty &&
            !coursesUnreadable)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _Message(switch (sets) {
              _ when searching && kind == LibraryKind.courses =>
                l10n.libraryCoursesNoMatches,
              _ when searching => l10n.librarySearchNoMatches,
              _ when widget.toStudy => l10n.libraryToStudyNone,
              LibrarySets.saved when kind == LibraryKind.courses =>
                l10n.libraryCoursesSavedEmpty,
              _ when kind == LibraryKind.courses =>
                l10n.libraryCoursesYoursEmpty,
              LibrarySets.all || LibrarySets.yours => l10n.libraryYoursEmpty,
              LibrarySets.saved => l10n.librarySavedEmpty,
            }),
          ),
        if (searching && ranked.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              _spacing,
              _spacing,
              _spacing,
              _spacing,
            ),
            sliver: SliverCardRows(
              count: ranked.length,
              builder: (context, index) => _card(context, ranked[index]),
            ),
          ),
        if (!searching)
          for (final MapEntry(key: shelf, value: listed)
              in shelves.entries) ...[
            SliverToBoxAdapter(
              child: _header(
                shelf.name,
                label: _shelfLabel(l10n, shelf),
                count: listed.length,
                open: !folded.contains(shelf.name),
                toggle: () => context.read<DeviceSettingsBloc>().add(
                  DeviceSettingsEventShelfFolded(
                    shelf.name,
                    folded: !folded.contains(shelf.name),
                  ),
                ),
              ),
            ),
            if (!folded.contains(shelf.name))
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  _spacing,
                  0,
                  _spacing,
                  _spacing,
                ),
                sliver: SliverCardRows(
                  count: listed.length,
                  builder: (context, index) => _waved(
                    shelf.name,
                    index,
                    _card(context, listed[index]),
                  ),
                ),
              ),
          ],
        if (archived.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: _header(
              _archivedSection,
              label: l10n.libraryArchivedSection,
              count: archived.length,
              open: archiveOpen,
              toggle: () => setState(() {
                if (searching) {
                  _archiveOpenInSearch = !_archiveOpenInSearch;
                } else {
                  _archiveOpen = !_archiveOpen;
                }
              }),
            ),
          ),
          if (archiveOpen)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                _spacing,
                0,
                _spacing,
                _spacing,
              ),
              sliver: SliverCardRows(
                count: archived.length,
                builder: (context, index) => _waved(
                  _archivedSection,
                  index,
                  _card(context, archived[index]),
                ),
              ),
            ),
        ],
        if (deleted.isNotEmpty && !selecting) ...[
          SliverToBoxAdapter(
            child: _header(
              _deletedSection,
              label: l10n.libraryDeletedSection,
              count: deleted.length,
              open: deletedOpen,
              toggle: () => setState(() {
                if (searching) {
                  _deletedOpenInSearch = !_deletedOpenInSearch;
                } else {
                  _deletedOpen = !_deletedOpen;
                }
              }),
            ),
          ),
          if (deletedOpen) ...[
            const SliverToBoxAdapter(child: _DeletedNote()),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                _spacing,
                0,
                _spacing,
                _spacing,
              ),
              sliver: SliverCardRows(
                count: deleted.length,
                builder: (context, index) => _waved(
                  _deletedSection,
                  index,
                  _deletedCard(context, deleted[index]),
                ),
              ),
            ),
          ],
        ],
        // Room to scroll the last cards out from under what floats over
        // the foot: the navigation bar on a phone, and the buttons over it,
        // which stay where they are (the developer's, 19 Dec 2026).
        SliverToBoxAdapter(
          child: SizedBox(
            height: MediaQuery.paddingOf(context).bottom + _buttonsRoom,
          ),
        ),
      ],
    );
    // Pulled down, only what has something to study now shows, or
    // everything again (the developer's list of 17 Dec 2026).
    return PullToFilter(
      onPulled: () => widget.onToStudy(!widget.toStudy),
      label: ({required armed}) => switch ((widget.toStudy, armed)) {
        (false, false) => l10n.libraryPullToStudy,
        (false, true) => l10n.libraryReleaseToStudy,
        (true, false) => l10n.libraryPullForEverything,
        (true, true) => l10n.libraryReleaseForEverything,
      },
      child: list,
    );
  }

  /// The archive's and Recently deleted's names among the sections.
  static const _archivedSection = 'archived';
  static const _deletedSection = 'deleted';

  /// Whether [studyset] may be the person's to delete, as the device knows
  /// it; the instance says for sure before anything is deleted.
  static bool _canDelete(Studyset studyset, Set<String> othersOwn) =>
      !studyset.viewOnly && !othersOwn.contains(studyset.sharedIn);

  Widget _card(BuildContext context, LibraryItem item) {
    final card = _plainCard(context, item);
    final selected = widget.selected;
    if (selected == null) {
      return card;
    }
    return SelectableCard(
      key: ValueKey(item.id),
      title: item.title,
      selected: selected.contains(item.id),
      onToggle: _selectable.contains(item.id)
          ? () => _toggleSelected(item.id)
          : null,
      child: card,
    );
  }

  Widget _plainCard(BuildContext context, LibraryItem item) => switch (item) {
    LibraryStudyset(:final studyset) => _languageCard(context, studyset),
    LibraryCourse(:final course) => CourseCard(
      key: ValueKey(course.id),
      course: course,
    ),
  };

  Widget _languageCard(BuildContext context, Studyset studyset) {
    final bloc = context.read<StudysetListBloc>();
    // Its title in its language's shapes: a Chinese studyset's 骨 as
    // Chinese draws it, not Japanese.
    return StudysetLanguageScope(
      key: ValueKey(studyset.id),
      studyset: studyset,
      all: widget.studysets,
      child: _studysetCard(context, bloc, studyset),
    );
  }

  Widget _studysetCard(
    BuildContext context,
    StudysetListBloc bloc,
    Studyset studyset,
  ) {
    return StudysetCard(
      studyset: studyset,
      progress: widget.progress[studyset.id],
      published: _published.contains(studyset.id),
      // The Share sheet: its people, then the community, whose row opens
      // the Publish sheet or what its privacy means.
      onShare: () => openVisibility(
        this.context,
        studyset: studyset,
        all: widget.studysets,
        published: _published.contains(studyset.id),
        openPublish: () async {
          final all = await PersonDependencies.of(
            this.context,
          ).studysets.all();
          if (mounted) {
            await showShareSheet(this.context, studyset: studyset, all: all);
          }
        },
      ),
      // Within the library tab, so its back button returns here.
      onOpen: () => context.go(RoutePaths.studyset(studyset.id)),
      onStudy: () async {
        await studyOrPractise(
          context,
          studyset.id,
          widget.progress[studyset.id],
        );
        // The session's reviews changed what is due.
        bloc.add(const StudysetListEventProgressRefreshRequested());
      },
      onToggleStar: () => toggleFavourite(this.context, studyset),
      // The grid's context, not the card's: it holds the list's bloc and
      // outlives the card's menu, and the card may be about to go.
      onOption: (option) => unawaited(
        doStudysetOption(
          this.context,
          option,
          studyset,
          onImport: () => unawaited(_openToImport(studyset)),
        ),
      ),
    );
  }

  /// Opens [studyset]'s screen, asking what to import into it: its imports
  /// run there.
  Future<void> _openToImport(Studyset studyset) async {
    final all = await PersonDependencies.of(context).studysets.all();
    if (mounted) {
      openStudyset(context, studyset.id, all, importContent: true);
    }
  }

  Widget _deletedCard(BuildContext context, Studyset studyset) {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<StudysetListBloc>();
    return DeletedStudysetCard(
      key: ValueKey(studyset.id),
      studyset: studyset,
      onRestore: () {
        bloc.add(StudysetListEventRestoreRequested(studyset.id));
        showUndoSnackBar(
          context,
          message: l10n.libraryStudysetRestored,
          onUndo: () => unawaited(
            PersonDependencies.of(this.context).deletions.delete(studyset.id),
          ),
        );
      },
      // The grid's context, not the card's: the card is about to go.
      onDeleteNow: () => deleteStudysetForGood(this.context, studyset),
    );
  }
}

/// What Recently deleted keeps, and for how long.
class const _DeletedNote() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.secondaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(
                LucideIcons.info,
                size: 18,
                color: colors.onSecondaryContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppLocalizations.of(context).libraryDeletedNote,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The subject the library is narrowed to, chosen among those in use (ADR
/// 0041, D8): all at first, the choice kept on the device.
class const _SubjectDropdown({
  required final List<Subject> subjects,
  required final Subject? selected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    void choose(Subject? subject) => context.read<DeviceSettingsBloc>().add(
      DeviceSettingsEventLibrarySubjectChosen(subject?.id),
    );
    return MenuAnchor(
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.layoutGrid, size: 20),
          trailingIcon: selected == null
              ? const Icon(LucideIcons.check, size: 18)
              : null,
          onPressed: () => choose(null),
          child: Text(l10n.libraryAllSubjects),
        ),
        for (final subject in subjects)
          MenuItemButton(
            leadingIcon: SubjectBadge(subject, size: 24),
            trailingIcon: subject == selected
                ? const Icon(LucideIcons.check, size: 18)
                : null,
            onPressed: () => choose(subject),
            child: Text(subject.nameIn(l10n)),
          ),
      ],
      builder: (context, menu, _) => Tooltip(
        message: l10n.librarySubjectTooltip,
        child: TextButton.icon(
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
          icon: switch (selected) {
            final subject? => SubjectBadge(subject, size: 22),
            null => const Icon(LucideIcons.layoutGrid),
          },
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                selected?.nameIn(l10n) ?? l10n.libraryAllSubjects,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(width: 4),
              DropdownArrow(open: menu.isOpen),
            ],
          ),
        ),
      ),
    );
  }
}

/// What the library lists (ADR 0079, A6; a dropdown as those beside it, the
/// developer's, 20 Dec 2026): everything, studysets or courses, the choice
/// kept on the device.
class const _KindDropdown({required final LibraryKind selected})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    String name(LibraryKind kind) => switch (kind) {
      LibraryKind.all => l10n.libraryKindAll,
      LibraryKind.studysets => l10n.libraryKindStudysets,
      LibraryKind.courses => l10n.libraryKindCourses,
    };
    IconData icon(LibraryKind kind) => switch (kind) {
      LibraryKind.all => LucideIcons.layers,
      LibraryKind.studysets => LucideIcons.libraryBig,
      LibraryKind.courses => LucideIcons.route,
    };
    return MenuAnchor(
      menuChildren: [
        for (final kind in LibraryKind.values)
          MenuItemButton(
            leadingIcon: Icon(icon(kind), size: 20),
            trailingIcon: kind == selected
                ? const Icon(LucideIcons.check, size: 18)
                : null,
            onPressed: () => context.read<DeviceSettingsBloc>().add(
              DeviceSettingsEventLibraryKindChosen(kind.name),
            ),
            child: Text(name(kind)),
          ),
      ],
      builder: (context, menu, _) => Tooltip(
        message: l10n.libraryKindTooltip,
        child: TextButton.icon(
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
          icon: Icon(icon(selected)),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(name(selected), style: theme.textTheme.titleSmall),
              const SizedBox(width: 4),
              DropdownArrow(open: menu.isOpen),
            ],
          ),
        ),
      ),
    );
  }
}

/// Whose studysets the library shows (the developer's, 17 Nov 2026, in
/// place of the tabs of 16 Nov): all, the person's own, or those saved,
/// the choice kept on the device.
class const _SetsDropdown({required final LibrarySets selected})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    String name(LibrarySets sets) => switch (sets) {
      LibrarySets.all => l10n.librarySetsAll,
      LibrarySets.yours => l10n.librarySetsYours,
      LibrarySets.saved => l10n.librarySetsSaved,
    };
    IconData icon(LibrarySets sets) => switch (sets) {
      LibrarySets.all => LucideIcons.libraryBig,
      LibrarySets.yours => LucideIcons.user,
      LibrarySets.saved => LucideIcons.bookmark,
    };
    return MenuAnchor(
      menuChildren: [
        for (final sets in LibrarySets.values)
          MenuItemButton(
            leadingIcon: Icon(icon(sets), size: 20),
            trailingIcon: sets == selected
                ? const Icon(LucideIcons.check, size: 18)
                : null,
            onPressed: () => context.read<DeviceSettingsBloc>().add(
              DeviceSettingsEventLibrarySetsChosen(sets.name),
            ),
            child: Text(name(sets)),
          ),
      ],
      builder: (context, menu, _) => Tooltip(
        message: l10n.librarySetsTooltip,
        child: TextButton.icon(
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
          icon: Icon(icon(selected)),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(name(selected), style: theme.textTheme.titleSmall),
              const SizedBox(width: 4),
              DropdownArrow(open: menu.isOpen),
            ],
          ),
        ),
      ),
    );
  }
}

/// A dropdown's arrow, turning up while its menu is open (the developer's,
/// 27 Nov 2026).
class const DropdownArrow({super.key, required final bool open})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnimatedRotation(
    turns: open ? 0.5 : 0,
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200),
    curve: Curves.easeOutCubic,
    child: const Icon(LucideIcons.chevronDown, size: 18),
  );
}

/// The heading over a shelf of the library (ADR 0041, D8), which folds as
/// the archive does (decided 17 Nov 2026).
String _shelfLabel(AppLocalizations l10n, LibraryShelf shelf) =>
    switch (shelf) {
      LibraryShelf.starred => l10n.favouritesTitle,
      LibraryShelf.lastWeek => l10n.libraryShelfLastWeek,
      LibraryShelf.lastMonth => l10n.libraryShelfLastMonth,
      LibraryShelf.older => l10n.libraryShelfOlder,
    };

/// A section's header (the archive, Recently deleted): it opens and closes
/// the section, and counts what rests there.
class const _SectionHeader({
  required final String label,
  required final int count,
  required final bool open,
  required final VoidCallback onToggle,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(
          children: [
            Icon(
              open ? LucideIcons.chevronDown : LucideIcons.chevronRight,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
            Text(label, style: theme.textTheme.titleSmall),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text('$count', style: theme.textTheme.labelSmall),
            ),
          ],
        ),
      ),
    );
  }
}

/// The library's options, behind its menu button.
enum _LibraryOption() {
  /// Selecting several studysets, to delete them together (the
  /// developer's, 20 Dec 2026).
  select,

  import,

  /// The whole library as one archive, as Settings' Backup exports it,
  /// beside the Import that takes it back (the developer's, 21 Nov 2026).
  export,

  join,
  refresh,

  /// What the Library is, last, as every material tab's menu ends
  /// (the developer's, 19 Dec 2026).
  about,
}

AboutSections _aboutLibrary(AppLocalizations l10n) => (
  title: l10n.libraryAbout,
  sections: [
    (LucideIcons.layers, l10n.libraryAbout1Title, l10n.libraryAbout1),
    (LucideIcons.libraryBig, l10n.libraryAbout2Title, l10n.libraryAbout2),
    (LucideIcons.lock, l10n.libraryAbout3Title, l10n.libraryAbout3),
  ],
);

/// What the library imports as new studysets.
enum _LibraryImport() {
  anki,
  archive,

  /// The files this device lacks, from an archive picked by their SHA-256
  /// (the developer's, 21 Nov 2026; here rather than in the library's menu
  /// since 27 Nov 2026).
  missingFiles,
}

/// The person's Jellyfin server, its libraries of every kind, shown once
/// the device has an account there (Halkyon's ADR 0048, D1; one screen for
/// all since 27 Nov 2026).
class const _JellyfinButton() extends StatefulWidget {
  @override
  State<_JellyfinButton> createState() => _JellyfinButtonState();
}

class _JellyfinButtonState() extends State<_JellyfinButton> {
  late final _jellyfin = Dependencies.of(context).jellyfin;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_jellyfin.open());
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _jellyfin.state,
    builder: (context, jellyfin, _) => jellyfin?.account == null
        ? const SizedBox.shrink()
        : IconButton(
            tooltip: AppLocalizations.of(context).jellyfinBrowseTitle,
            icon: const Icon(LucideIcons.hardDrive),
            onPressed: () =>
                unawaited(context.push(RoutePaths.jellyfinLibraries)),
          ),
  );
}

/// The Library's To study chip: shown while the list is narrowed to what
/// has something to study, or a pointer hovers the row of menus, unselected
/// then, a click narrowing the list as a pull does. Hidden, it keeps its
/// room, untouchable and unread.
class const _ToStudyChip({
  required final bool shown,
  required final bool selected,
  required final ValueChanged<bool> onChanged,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    return IgnorePointer(
      ignoring: !shown,
      child: ExcludeFocus(
        excluding: !shown,
        child: ExcludeSemantics(
          excluding: !shown,
          child: AnimatedOpacity(
            opacity: shown ? 1 : 0,
            duration: duration,
            child: AnimatedScale(
              scale: shown ? 1 : 0,
              duration: duration,
              curve: shown ? Curves.easeOutBack : Curves.easeInCubic,
              child: InputChip(
                avatar: const Icon(LucideIcons.listFilter),
                label: Text(l10n.libraryToStudy),
                selected: selected,
                showCheckmark: false,
                onPressed: () => onChanged(!selected),
                onDeleted: selected ? () => onChanged(false) : null,
                deleteButtonTooltipMessage: l10n.libraryToStudyClear,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
