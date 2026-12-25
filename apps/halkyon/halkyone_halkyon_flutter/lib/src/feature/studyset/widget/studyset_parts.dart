import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_tabs.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_plan.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_progress.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/study_time.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/pill_switch.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/bloc/card_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_list.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/suggestion_mode.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/book_suggestions_row.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/bloc/path_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/path_list.dart';
import 'package:halkyone_halkyon_flutter/src/feature/note/bloc/note_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/note/widget/note_list.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/bloc/pdf_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/widget/file_kind_icon.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/widget/pdf_list.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/bloc/practice_list_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/widget/practice_list.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/widget/start_practising.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_focus.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/start_studying.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/content_tab_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/exam_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/material_filters_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/material_progress_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/studyset_activity_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/studyset_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/exam_section.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/material_filters.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/material_menu.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_navigation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/manage_tags_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The name of [part] in the app's language.
String studysetPartName(AppLocalizations l10n, StudysetPart part) =>
    switch (part) {
      StudysetPart.material => l10n.studysetPartMaterial,
      StudysetPart.progress => l10n.studysetPartProgress,
      StudysetPart.plan => l10n.studysetPartPlan,
    };

/// The buttons between a studyset's [parts], one pill, the [current] one
/// raised in it. Choosing another ticks, as the navigation bar does; the
/// current one again is [onChosen] too (going back to its top).
class const StudysetPartSwitch({
  required final List<StudysetPart> parts,
  required final StudysetPart current,
  required final ValueChanged<StudysetPart> onChosen,
  super.key,
}) extends StatelessWidget {
  /// How high it is.
  static const height = PillSwitch.height;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PillSwitch<StudysetPart>(
      values: parts,
      current: current,
      label: (part) => studysetPartName(l10n, part),
      onChosen: onChosen,
    );
  }
}

/// Pulled down, a part syncs, however little it holds.
Widget _pullToSync(
  BuildContext context,
  ScrollController scroll,
  List<Widget> slivers,
) {
  final sync = context.read<SyncStatusBloc>();
  return AppRefreshIndicator(
    onRefresh: () => syncAndWait(sync),
    child: CustomScrollView(
      controller: scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: slivers,
    ),
  );
}

/// Room below a part for the bar floating over it, which stays where it is
/// while the part scrolls (the developer's, 19 Dec 2026), and for the
/// system's bar below.
class const _SliverFoot() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
    child: SizedBox(height: 96 + MediaQuery.paddingOf(context).bottom),
  );
}

/// A studyset's material in tabs (decided 2026-10-12, after a trial of
/// sections one below the other): Paths, Flashcards, Notes and Files
/// (paths first, as the way through the rest, decided 2026-10-13), each
/// with how many it holds, each list whole in its tab, its tools at the end
/// of the tabs' row (Browse and the filters for the flashcards, Reorder
/// for paths, notes and files). Lists of hundreds of cards show whole at
/// once, rather than their first few behind Show all. The tab shown is kept
/// as the studyset's, on this device; opened here for the first time, it
/// opens on the first tab with something in it, once the lists are read.
/// Material added shows in its tab.
class const MaterialPart({
  required final String studysetId,
  required final ScrollController scroll,

  /// Whether the toolbar's buttons say what they do.
  required final bool labelled,

  /// Whether it is the part shown: only then is its tab kept, as the part
  /// the studyset was left on.
  required final bool shown,

  /// The studyset's title, for the books on the person's Jellyfin it
  /// fits while it is wholly empty (the developer's list of 27 Nov 2026);
  /// none offered where null, as for a studyset viewed only.
  final String? booksFor,
  super.key,
}) extends StatefulWidget {
  /// How high the row of tabs is, the split's beside it too, so the lines
  /// under both run at one height (the developer's, 27 Nov 2026).
  static const tabsHeight = 48.0;

  @override
  State<MaterialPart> createState() => _MaterialPartState();
}

class _MaterialPartState()
    extends State<MaterialPart>
    with TickerProviderStateMixin {
  /// The material's tabs, in order; practice only where the studyset, or
  /// one above it, has an environment, so that the four others keep their
  /// room with their tools (the developer's, 19 Dec 2026).
  static List<StudysetTab> _tabsWith({required bool practice}) => [
    StudysetTab.paths,
    StudysetTab.flashcards,
    StudysetTab.notes,
    StudysetTab.files,
    if (practice) StudysetTab.practice,
  ];

  /// The tabs shown, until the practice is read without it.
  var _tabs = _tabsWith(practice: false);

  /// The tab each studyset was left on, on this device.
  late final StudysetTabs _kept = PersonDependencies.of(context).studysetTabs;

  /// The tab it was left on, if any.
  late final StudysetTab? _keptTab = switch (StudysetTab.values
      .asNameMap()[_kept.of(widget.studysetId)]) {
    final tab? => tab,
    _ => null,
  };

  /// Whether the tab it was left on is practice, which shows once the
  /// practice is read, until it is.
  late var _keptWaits = _keptTab == StudysetTab.practice;

  /// A tab asked for that isn't there yet: practice, its first environment
  /// on its way.
  StudysetTab? _wanted;

  late var _controller = _controllerAt(
    _tabs.indexOf(
      _tabs.contains(_keptTab) ? _keptTab! : StudysetTab.flashcards,
    ),
  );

  TabController _controllerAt(int index) => TabController(
    length: _tabs.length,
    vsync: this,
    initialIndex: index,
  )..addListener(_onTabChanged);

  void _onTabChanged() {
    if (!_controller.indexIsChanging) {
      setState(() => _settled = true);
      _keepTab();
    }
  }

  /// Takes the practice's tab in or out, staying on the tab shown where it
  /// can, or moving to one asked for that has come.
  void _retab({required bool practice}) {
    final shown = _shown;
    _tabs = _tabsWith(practice: practice);
    final wanted = _wanted ?? (_keptWaits ? StudysetTab.practice : null);
    final next = wanted != null && _tabs.contains(wanted)
        ? wanted
        : _tabs.contains(shown)
        ? shown
        : StudysetTab.flashcards;
    if (_tabs.contains(wanted)) {
      _wanted = null;
    }
    final old = _controller..removeListener(_onTabChanged);
    _controller = _controllerAt(_tabs.indexOf(next));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      old.dispose();
      if (mounted && next != shown) {
        _keepTab();
      }
    });
  }

  /// Whether the tab to show is settled: the one it was left on, one
  /// chosen, or the one with content, once the lists are read.
  late var _settled = _keptTab != null;

  /// Whether the paths show handles to drag them.
  var _reorderingPaths = false;

  /// Whether the notes show handles to drag them.
  var _reorderingNotes = false;

  /// Whether the files show handles to drag them, in their own order.
  var _reorderingFiles = false;

  /// The tab chosen for the content, until the tabs move to it.
  StudysetTab? _moving;

  StudysetTab get _shown => _moving ?? _tabs[_controller.index];

  @override
  void didUpdateWidget(MaterialPart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shown && !oldWidget.shown) {
      _keepTab();
    }
  }

  /// Keeps the tab shown as the one the studyset was left on, while the
  /// material is the part shown; it says the part too.
  void _keepTab() {
    if (widget.shown && _settled && !_keptWaits) {
      unawaited(_kept.keep(widget.studysetId, _shown.name));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Opens the card browser on the flashcards, with those of the studysets
  /// inside it where it has any, as the rail lists them.
  void _browse(BuildContext context) => context.push(
    RoutePaths.cardBrowser(
      widget.studysetId,
      subtree: switch (context.read<StudysetListBloc>().state) {
        StudysetListStateLoaded(:final studysets) => studysets.isNotEmpty,
        _ => false,
      },
    ),
  );

  /// The tab shown tapped again goes back to its top.
  void _tapped(int index) {
    if (index == _controller.index && widget.scroll.hasClients) {
      widget.scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  /// Opened here for the first time, the first tab with something in it,
  /// once the lists are read; with nothing of its own, the first whose
  /// topics hold something ([inTopics], as far as known), as that tab says
  /// where it is; with nothing anywhere, the flashcards, which most
  /// studysets begin with.
  void _settleOnContent({
    required int? paths,
    required int? cards,
    required int? notes,
    required int? files,
    ({int paths, int cards, int notes, int files}) inTopics = (
      paths: 0,
      cards: 0,
      notes: 0,
      files: 0,
    ),
  }) {
    if (_settled ||
        paths == null ||
        cards == null ||
        notes == null ||
        files == null) {
      return;
    }
    _settled = true;
    final own = paths + cards + notes + files > 0;
    final tab = switch (own
        ? (paths, cards, notes, files)
        : (inTopics.paths, inTopics.cards, inTopics.notes, inTopics.files)) {
      (> 0, _, _, _) => StudysetTab.paths,
      (0, 0, > 0, _) => StudysetTab.notes,
      (0, 0, 0, > 0) => StudysetTab.files,
      _ => StudysetTab.flashcards,
    };
    if (tab == _shown) {
      _keepTab();
      return;
    }
    // Shown at once; the tabs follow once this frame is built.
    _moving = tab;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _moving = null;
        _controller.index = _tabs.indexOf(tab);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final suggestion = SuggestionMode.maybeOf(context) != null;
    final l10n = AppLocalizations.of(context);
    final paths = context.watch<PathListBloc>().state;
    final cards = context.watch<CardListBloc>().state;
    final notes = context.watch<NoteListBloc>().state;
    final files = context.watch<PdfListBloc>().state;
    final practice = context.watch<PracticeListCubit>().state;
    final withPractice =
        practice.environments.isNotEmpty || practice.above.isNotEmpty;
    if (withPractice != _tabs.contains(StudysetTab.practice)) {
      _retab(practice: withPractice);
    }
    if (practice.loaded) {
      _keptWaits = false;
    }
    final pathCount = paths.loaded ? paths.paths.length : null;
    final cardCount = switch (cards) {
      CardListStateLoaded(:final cards) => cards.length,
      _ => null,
    };
    final noteCount = notes.loaded ? notes.notes.length : null;
    final fileCount = files.loaded ? files.rows.length : null;
    // The topics holding each kind of material, with how much, everything
    // inside each counted: where an empty tab's material is instead.
    final topics = context.watch<StudysetListBloc>().state;
    List<({Studyset topic, int count})> holding(
      int Function(StudyProgress) count,
    ) => switch (topics) {
      StudysetListStateLoaded(:final studysets, :final progress) => [
        for (final topic in studysets)
          if (progress[topic.id] case final held? when count(held) > 0)
            (topic: topic, count: count(held)),
      ],
      _ => const [],
    };
    Widget inTopics(
      List<({Studyset topic, int count})> held, {
      required IconData icon,
      required String title,
      required String hint,
      bool browse = false,
    }) => _SliverInTopics(
      parentId: widget.studysetId,
      topics: held,
      icon: icon,
      title: title,
      hint: hint,
      // The card browser is the person's own, not the suggestion's (D17).
      onBrowse: browse && !suggestion ? () => _browse(context) : null,
    );
    final pathsInTopics = holding((held) => held.paths);
    final cardsInTopics = holding((held) => held.cards);
    final notesInTopics = holding((held) => held.notes);
    final filesInTopics = holding((held) => held.files);
    // Books fitting its title, while nothing is in it nor in its topics: a
    // studyset just made (27 Nov 2026), on the tab it opens on and in Files.
    final wholly = [pathCount, cardCount, noteCount, fileCount].every(
      (count) => count == 0,
    );
    final Widget? books =
        widget.booksFor != null &&
            !suggestion &&
            wholly &&
            pathsInTopics.isEmpty &&
            cardsInTopics.isEmpty &&
            notesInTopics.isEmpty &&
            filesInTopics.isEmpty
        ? BookSuggestionsRow(
            studysetId: widget.studysetId,
            title: widget.booksFor!,
          )
        : null;
    _settleOnContent(
      paths: pathCount,
      cards: cardCount,
      notes: noteCount,
      files: fileCount,
      inTopics: (
        paths: pathsInTopics.fold(0, (sum, held) => sum + held.count),
        cards: cardsInTopics.fold(0, (sum, held) => sum + held.count),
        notes: notesInTopics.fold(0, (sum, held) => sum + held.count),
        files: filesInTopics.fold(0, (sum, held) => sum + held.count),
      ),
    );
    const sidePadding = EdgeInsets.fromLTRB(12, 8, 12, 0);
    void reorderFiles() {
      if (!_reorderingFiles) {
        // What is dragged is the person's own order, whatever the files
        // were sorted by.
        context.read<PdfListBloc>().add(
          const PdfListEventSorted(PdfSort.custom),
        );
      }
      setState(() => _reorderingFiles = !_reorderingFiles);
    }

    final filters = context.watch<MaterialFiltersCubit>().state;
    final noteTags = filters.tagsOfNotes([
      for (final note in notes.notes) note.id,
    ]);
    // The tab's tools from the widest to the narrowest, the first leaving
    // the tabs their whole width shown (CollapsingRow).
    final tools = switch (_shown) {
      StudysetTab.paths => _reorderLevels(
        context,
        tab: StudysetTab.paths,
        studysetId: widget.studysetId,
        // What is dragged is the whole list, never a part of it.
        canReorder: paths.paths.length >= 2 && filters.pathsNarrowing == 0,
        reordering: _reorderingPaths,
        tooltip: l10n.studysetReorderPaths,
        onToggle: () => setState(() => _reorderingPaths = !_reorderingPaths),
        filter: paths.paths.isEmpty && filters.pathsNarrowing == 0
            ? null
            : (
                list: FilteredList.paths,
                tags: filters.tagsOfPaths([
                  for (final path in paths.paths) path.id,
                ]),
              ),
      ),
      StudysetTab.flashcards when !suggestion => [
        for (var folded = 0; folded <= CardListToolbar.mostFolded; folded++)
          CardListToolbar(
            onBrowse: () => _browse(context),
            folded: folded,
            inTopics: cardsInTopics.isNotEmpty,
          ),
      ],
      StudysetTab.notes => _reorderLevels(
        context,
        tab: StudysetTab.notes,
        studysetId: widget.studysetId,
        canReorder: notes.notes.length >= 2 && filters.notesNarrowing == 0,
        reordering: _reorderingNotes,
        tooltip: l10n.studysetReorderNotes,
        onToggle: () => setState(() => _reorderingNotes = !_reorderingNotes),
        // Only where a note has a tag to narrow to.
        filter: noteTags.isEmpty && filters.notesNarrowing == 0
            ? null
            : (list: FilteredList.notes, tags: noteTags),
      ),
      StudysetTab.files => [
        for (var folded = 0; folded <= PdfListToolbar.mostFolded; folded++)
          PdfListToolbar(
            reordering: _reorderingFiles,
            onReorder: reorderFiles,
            folded: folded,
          ),
      ],
      StudysetTab.practice when !suggestion => [
        for (final labelled in [true, false])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PractiseTodayButton(labelled: labelled),
              const MaterialMenu(tab: StudysetTab.practice),
            ],
          ),
      ],
      _ => const [SizedBox.shrink()],
    };
    final body = !_settled
        ? const _SliverSectionLoading()
        : switch (_shown) {
            // The list says itself when it is loading or empty.
            StudysetTab.paths
                when paths.loaded &&
                    paths.paths.isEmpty &&
                    pathsInTopics.isNotEmpty =>
              inTopics(
                pathsInTopics,
                icon: LucideIcons.route,
                title: l10n.studysetPathsInTopics,
                hint: l10n.studysetPathsInTopicsHint,
              ),
            StudysetTab.paths => _filtered(
              FilteredList.paths,
              narrowing: filters.pathsNarrowing,
              padding: sidePadding,
              list: SliverPathList(
                studysetId: widget.studysetId,
                reordering: _reorderingPaths,
                shows: (id, state) => filters.showsPath(id, (
                  started: state.started,
                  completed: state.completed,
                )),
              ),
            ),
            StudysetTab.flashcards => switch (cards) {
              CardListStateLoading() => const _SliverSectionLoading(),
              CardListStateLoaded(cards: []) when cardsInTopics.isNotEmpty =>
                inTopics(
                  cardsInTopics,
                  icon: LucideIcons.layers,
                  title: l10n.studysetFlashcardsInTopics,
                  hint: l10n.studysetFlashcardsInTopicsHint,
                  browse: true,
                ),
              CardListStateLoaded(cards: []) => _SliverEmptySection(
                icon: LucideIcons.layers,
                title: l10n.studysetFlashcardsEmpty,
                hint: l10n.studysetFlashcardsEmptyHint,
                below: books,
              ),
              _ => SliverCardList(
                cards: PersonDependencies.of(context).cards,
                studysetId: widget.studysetId,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              ),
            },
            StudysetTab.notes => switch (notes) {
              NoteListState(loaded: false) => const _SliverSectionLoading(),
              NoteListState(notes: [], failed: false)
                  when notesInTopics.isNotEmpty =>
                inTopics(
                  notesInTopics,
                  icon: LucideIcons.notebookPen,
                  title: l10n.studysetNotesInTopics,
                  hint: l10n.studysetNotesInTopicsHint,
                ),
              NoteListState(notes: [], failed: false) => _SliverEmptySection(
                icon: LucideIcons.notebookPen,
                title: l10n.notesEmpty,
                hint: l10n.notesEmptyHint,
              ),
              _ => _filtered(
                FilteredList.notes,
                narrowing: filters.notesNarrowing,
                padding: sidePadding,
                list: SliverNoteList(
                  studysetId: widget.studysetId,
                  reordering: _reorderingNotes,
                  padding: sidePadding,
                  shows: filters.showsNote,
                ),
              ),
            },
            StudysetTab.practice => SliverPracticeList(
              studysetId: widget.studysetId,
              padding: sidePadding,
            ),
            _ => switch (files) {
              PdfListState(loaded: false) => const _SliverSectionLoading(),
              PdfListState(rows: [], failed: false)
                  when filesInTopics.isNotEmpty =>
                inTopics(
                  filesInTopics,
                  icon: LucideIcons.folder,
                  title: l10n.studysetFilesInTopics,
                  hint: l10n.studysetFilesInTopicsHint,
                ),
              PdfListState(rows: [], failed: false) => _SliverEmptySection(
                icon: LucideIcons.folder,
                title: l10n.filesEmpty,
                hint: l10n.filesEmptyHint,
                below: books,
              ),
              _ => SliverPdfList(
                studysetId: widget.studysetId,
                reordering: _reorderingFiles,
                padding: sidePadding,
              ),
            },
          };
    return MultiBlocListener(
      listeners: [
        // Material added or imported shows in its tab.
        BlocListener<ContentTabCubit, ContentTabState>(
          listener: (context, request) {
            if (request case (:final tab, serial: _) when _tabs.contains(tab)) {
              _controller.animateTo(_tabs.indexOf(tab));
            } else {
              // shown once it comes: practice, its first environment made
              _wanted = request?.tab;
            }
          },
        ),
        BlocListener<PathListBloc, PathListState>(
          listener: (context, state) {
            // Nothing left to reorder.
            if (_reorderingPaths && state.paths.length < 2) {
              setState(() => _reorderingPaths = false);
            }
          },
        ),
        BlocListener<NoteListBloc, NoteListState>(
          listener: (context, state) {
            if (_reorderingNotes && state.notes.length < 2) {
              setState(() => _reorderingNotes = false);
            }
          },
        ),
        BlocListener<PdfListBloc, PdfListState>(
          listener: (context, state) {
            if (_reorderingFiles && state.rows.length < 2) {
              setState(() => _reorderingFiles = false);
            }
          },
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: MaterialPart.tabsHeight,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              // The tabs keep their whole width; the tools fold where room
              // runs short.
              child: CollapsingRow(
                leading: TabBar(
                  controller: _controller,
                  onTap: _tapped,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  indicatorSize: TabBarIndicatorSize.label,
                  // Closer than Material's 16 a side, so the tabs with their
                  // counts fit a narrow phone beside the menu as far as they
                  // can; the rest scrolls into view.
                  labelPadding: const EdgeInsets.symmetric(horizontal: 12),
                  // The line below runs the whole width instead.
                  dividerColor: Colors.transparent,
                  tabs: [
                    _TabLabel(l10n.studysetTabPaths, pathCount),
                    _TabLabel(l10n.studysetTabFlashcards, cardCount),
                    _TabLabel(l10n.studysetTabNotes, noteCount),
                    _TabLabel(l10n.studysetTabFiles, fileCount),
                    if (withPractice)
                      _TabLabel(
                        l10n.studysetTabPractice,
                        practice.scenarios.length,
                      ),
                  ],
                ),
                levels: tools,
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            // A list of its own for each tab, from its top.
            child: KeyedSubtree(
              key: ValueKey(_shown),
              child: _pullToSync(context, widget.scroll, [
                body,
                const _SliverFoot(),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

/// A list narrowed by its filters ([narrowing] of them), what narrows it
/// above it as chips that a tap takes off.
Widget _filtered(
  FilteredList which, {
  required int narrowing,
  required EdgeInsets padding,
  required Widget list,
}) => narrowing == 0
    ? list
    : SliverMainAxisGroup(
        slivers: [
          SliverPadding(
            padding: padding.copyWith(bottom: 0),
            sliver: SliverToBoxAdapter(
              child: MaterialFiltersInUse(list: which),
            ),
          ),
          list,
        ],
      );

/// A list's Reorder and its filter ([filter], where it has one) beside its
/// ⋮ menu, from the widest to the narrowest: Reorder with its word, as an
/// icon, in the menu, then the filter in the menu too; Done alone while
/// reordering. The menu offers Manage tags, for these lists' tags (the
/// developer's, 19 Dec 2026).
List<Widget> _reorderLevels(
  /// Where the sheets open from: the tabs' row, which outlives its menus.
  BuildContext context, {
  required StudysetTab tab,
  required String studysetId,
  required bool canReorder,
  required bool reordering,
  required String tooltip,
  required VoidCallback onToggle,
  ({FilteredList list, List<Tag> tags})? filter,
}) {
  ReorderToggle toggle({required bool labelled}) => ReorderToggle(
    reordering: reordering,
    labelled: labelled,
    tooltip: tooltip,
    onToggle: onToggle,
  );
  if (reordering) {
    return [toggle(labelled: true), toggle(labelled: false)];
  }
  final l10n = AppLocalizations.of(context);
  final rare = [
    MenuItemButton(
      leadingIcon: const Icon(LucideIcons.tags),
      onPressed: () => showManageTagsSheet(context, within: studysetId),
      child: Text(l10n.cardListManageTags),
    ),
  ];
  Widget menu({bool reorderFolded = false, bool filterFolded = false}) =>
      MaterialMenu(
        tab: tab,
        folded: [
          if (reorderFolded)
            MenuItemButton(
              leadingIcon: const Icon(LucideIcons.arrowUpDown),
              onPressed: onToggle,
              child: Text(l10n.studysetReorder),
            ),
          if (filterFolded && filter != null)
            MenuItemButton(
              leadingIcon: const Icon(LucideIcons.listFilter),
              onPressed: () => showMaterialFiltersSheet(
                context,
                filter.list,
                tags: filter.tags,
              ),
              child: Text(l10n.cardFilter),
            ),
        ],
        rare: rare,
      );
  Widget row(List<Widget> children) =>
      Row(mainAxisSize: MainAxisSize.min, children: children);
  final button = filter == null
      ? null
      : MaterialFilterButton(list: filter.list, tags: filter.tags);
  return [
    if (canReorder) ...[
      for (final labelled in [true, false])
        row([toggle(labelled: labelled), ?button, menu()]),
      row([?button, menu(reorderFolded: true)]),
    ] else
      row([?button, menu()]),
    if (button != null) menu(reorderFolded: canReorder, filterFolded: true),
  ];
}

/// A material's tab: its [title] and how many it holds ([count], once
/// known); nothing beside an empty one, whose tab says so itself, so the
/// four tabs fit a phone more often.
class const _TabLabel(final String title, final int? count)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Tab(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title),
        if (count case final count? when count > 0) ...[
          const SizedBox(width: 6),
          CountBadge(count: count),
        ],
      ],
    ),
  );
}

/// A section while its list is read.
class const _SliverSectionLoading() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const SliverToBoxAdapter(
    child: Padding(
      padding: EdgeInsets.all(16),
      child: Center(child: AppLoadingIndicator()),
    ),
  );
}

/// A tab of a studyset with none of that material of its own while its
/// [topics] hold some (decided 2026-10-14: people testing the app looked
/// for the material of a studyset that groups topics in its own empty
/// tabs): that it is in them, each topic holding some with how much,
/// everything inside it counted, opening it; with [onBrowse] (flashcards)
/// all of them in one list; and, quieter, how to add some here after all.
/// At the top of the room left, where an empty tab says it too, so both
/// start alike whatever the list takes (the developer's, 27 Nov 2026; both
/// stood in its middle from 9 Nov).
class const _SliverInTopics({
  required final String parentId,
  required final List<({Studyset topic, int count})> topics,
  required final IconData icon,
  required final String title,
  required final String hint,
  final VoidCallback? onBrowse,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    Future<void> open(Studyset topic) async {
      final all = await PersonDependencies.of(context).studysets.all();
      if (context.mounted) {
        openStudysetWithin(context, from: parentId, id: topic.id, all: all);
      }
    }

    return SliverCentered(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(icon, size: 40, color: muted),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              for (final (index, (:topic, :count)) in topics.indexed) ...[
                if (index > 0) const Divider(height: 1),
                ListTile(
                  title: CutText(
                    topic.content.title,
                    maxLines: 1,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$count',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: muted,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(LucideIcons.chevronRight, size: 18, color: muted),
                    ],
                  ),
                  onTap: () => unawaited(open(topic)),
                ),
              ],
              if (onBrowse case final browse?) ...[
                const SizedBox(height: 16),
                Center(
                  child: FilledButton.tonalIcon(
                    onPressed: ticked(browse),
                    icon: const Icon(LucideIcons.layoutGrid, size: 18),
                    label: Text(
                      l10n.studysetBrowseAllFlashcards(
                        topics.fold(0, (sum, held) => sum + held.count),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Text(
                hint,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A tab with nothing in it yet: what it would hold, and how to add it,
/// at the top of what is left, as an empty list of paths says it.
class const _SliverEmptySection({
  required final IconData icon,
  required final String title,
  required final String hint,

  /// What it offers below its message.
  final Widget? below,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final message = EmptyListMessage(icon: icon, title: title, hint: hint);
    final below = this.below;
    return SliverCentered(
      alignment: Alignment.topCenter,
      child: below == null
          ? message
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [message, below],
            ),
    );
  }
}

/// The studyset [studysetId]'s progress, with everything inside it: how much
/// is learnt, what is due today, and how long it was studied this week;
/// nothing yet where nothing was studied.
class const ProgressPart({
  required final String studysetId,
  required final ScrollController scroll,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final progress = context.select<StudysetListBloc, StudyProgress?>(
      (bloc) => switch (bloc.state) {
        StudysetListStateLoaded(:final progress) => progress[studysetId],
        _ => null,
      },
    );
    final activity = context.watch<StudysetActivityCubit>().state;
    final material = context.watch<MaterialProgressCubit>().state;
    if (progress == null || activity == null) {
      return const Center(child: AppLoadingIndicator());
    }
    final learned = progress.mastery ?? 0;
    final studied = activity.week.fold(Duration.zero, (a, b) => a + b);
    final big = theme.textTheme.headlineMedium?.copyWith(
      fontWeight: FontWeight.w700,
    );
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final toReview = _Tile(
      title: l10n.progressToReview,
      info: l10n.progressToReviewInfo,
      trailing: Icon(
        LucideIcons.history,
        size: 20,
        color: progress.reviewsDue > 0
            ? theme.extras.warning
            : colors.onSurfaceVariant,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${progress.reviewsDue}', style: big),
          Text(l10n.progressDueToday(progress.reviewsDue), style: muted),
        ],
      ),
    );
    final studyTime = _Tile(
      title: l10n.progressStudyTime,
      info: l10n.progressStudyTimeInfo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(studyTimeText(l10n, studied), style: big, maxLines: 1),
          Row(
            children: [
              Expanded(child: Text(l10n.progressThisWeek, style: muted)),
              CustomPaint(
                size: const Size(56, 24),
                painter: _Sparkline(
                  values: [
                    for (final day in activity.week) day.inSeconds.toDouble(),
                  ],
                  color: theme.extras.success,
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return _pullToSync(context, scroll, [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        sliver: SliverList.list(
          children: [
            _Tile(
              title: l10n.progressLearned,
              info: l10n.progressLearnedInfo,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text('${(learned * 100).round()} %', style: big),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(l10n.progressOfStudyset, style: muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: learned,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(5),
                    // A plain track: the theme's tinted one reads as full
                    // at 0 % in dark mode.
                    backgroundColor: colors.surfaceContainerHighest,
                    stopIndicatorRadius: 0,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        LucideIcons.layers,
                        size: 16,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        l10n.progressCardsLearned(
                          progress.mature,
                          progress.cards,
                        ),
                        style: muted,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Side by side where both fit, as on most phones.
            LayoutBuilder(
              builder: (context, constraints) => constraints.maxWidth >= 340
                  ? IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: toReview),
                          const SizedBox(width: 12),
                          Expanded(child: studyTime),
                        ],
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        toReview,
                        const SizedBox(height: 12),
                        studyTime,
                      ],
                    ),
            ),
            // The exam, as Vaia asks for its date below the figures: how
            // ready the person is for one chosen, else an invitation.
            ProgressExam(studysetId: studysetId),
            if (material != null && material.steps > 0) ...[
              const SizedBox(height: 12),
              _PathsTile(progress: material),
            ],
            if (material != null && material.pdfs > 0) ...[
              const SizedBox(height: 12),
              _ReadingTile(progress: material),
            ],
          ],
        ),
      ),
      const _SliverFoot(),
    ]);
  }
}

/// How many steps of the learning paths are done, and how many paths are
/// finished.
class const _PathsTile({required final MaterialProgressState progress})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );
    return _Tile(
      title: l10n.planLearningPaths,
      info: l10n.progressPathsInfo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${progress.stepsDone}',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  l10n.progressStepsDone(progress.steps),
                  style: muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: progress.stepsDone / progress.steps,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
            backgroundColor: colors.surfaceContainerHighest,
            stopIndicatorRadius: 0,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(LucideIcons.route, size: 16, color: colors.onSurfaceVariant),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  l10n.planPathsDone(progress.pathsDone, progress.paths),
                  style: muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The PDFs not read to their end, each opening where it is read; the
/// first few, then all of them on asking.
class const _ReadingTile({required final MaterialProgressState progress})
    extends StatefulWidget {
  @override
  State<_ReadingTile> createState() => _ReadingTileState();
}

class _ReadingTileState() extends State<_ReadingTile> {
  /// How many show until all are asked for.
  static const _first = 5;

  var _all = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final unfinished = widget.progress.unfinished;
    return _Tile(
      title: l10n.progressReading,
      info: l10n.progressReadingInfo,
      child: unfinished.isEmpty
          ? Text(
              l10n.progressPdfsAllRead(widget.progress.pdfs),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final pdf in _all ? unfinished : unfinished.take(_first))
                  _UnfinishedPdfRow(pdf: pdf),
                if (unfinished.length > _first)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: () => setState(() => _all = !_all),
                      child: Text(
                        _all
                            ? l10n.progressShowFewerPdfs
                            : l10n.progressShowAllPdfs(unfinished.length),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// A PDF not read to its end: its title, how far it is read, opening it.
class const _UnfinishedPdfRow({required final UnfinishedPdf pdf})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (pdf: source, :furthestPage) = pdf;
    final pages = source.content.pageCount;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => context.push(RoutePaths.pdf(source.id)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Icon(fileKindIcon(source.content.kind), color: colors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CutText(
                      source.content.title,
                      maxLines: 1,
                      style: theme.textTheme.bodyLarge,
                    ),
                    Text(
                      furthestPage == 0 || pages == null
                          ? l10n.progressPdfNotBegun
                          : source.content.kind == FileKind.markdown
                          ? l10n.progressMarkdownShare(
                              markdownShareOf(furthestPage),
                            )
                          : l10n.progressPdfPage(furthestPage, pages),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    if (furthestPage > 0 && pages != null) ...[
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: (furthestPage / pages).clamp(0, 1).toDouble(),
                        minHeight: 4,
                        borderRadius: BorderRadius.circular(2),
                        backgroundColor: colors.surfaceContainerHighest,
                        stopIndicatorRadius: 0,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(LucideIcons.chevronRight, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// A box of the progress: its [title] with what it means ([info]) behind
/// the ⓘ, then [child].
class const _Tile({
  required final String title,
  required final String info,
  required final Widget child,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Filled, without an outline, as Vaia's (decided 2026-11-02).
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // The title takes what the icon at the end leaves.
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(title, style: theme.textTheme.titleMedium),
                      ),
                      const SizedBox(width: 6),
                      Tooltip(
                        message: info,
                        triggerMode: TooltipTriggerMode.tap,
                        child: Icon(
                          LucideIcons.info,
                          size: 16,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

/// [values] as a line, the largest at the top; flat along the foot for
/// none.
class const _Sparkline({
  required final List<double> values,
  required final Color color,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final top = values.fold<double>(0, math.max);
    final path = Path();
    for (final (index, value) in values.indexed) {
      final point = Offset(
        size.width * index / (values.length - 1),
        size.height - 2 - (top == 0 ? 0 : (size.height - 4) * value / top),
      );
      index == 0
          ? path.moveTo(point.dx, point.dy)
          : path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_Sparkline oldDelegate) =>
      oldDelegate.color != color || !listEquals(oldDelegate.values, values);
}

/// The studyset [studysetId]'s plan (decided 2026-10-13): the exam the
/// person prepares for in it ([ExamSection]), how many of its
/// learning paths are finished, what to do next (while an exam is ahead,
/// study for it first; then study the cards due, today's practice (ADR
/// 0082, D6), the next step of each path under way, or of the first path not finished when none is), and
/// how far each path has come, each opening the path.
/// The paths themselves, to add, reorder and manage, are material; the
/// plan only refers to them.
class const PlanPart({
  required final String studysetId,
  required final ScrollController scroll,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final paths = context.watch<PathListBloc>().state;
    final (due, practice) = context.select<StudysetListBloc, (int, int)>(
      (bloc) => switch (bloc.state.progressOf(studysetId)) {
        final progress? => (progress.due, progress.practice),
        null => (0, 0),
      },
    );
    final total = paths.paths.length;
    final done = paths.paths
        .where((path) => paths.completed.contains(path.id))
        .length;
    final open = paths.completionKnown
        ? [
            for (final path in paths.paths)
              if (!paths.completed.contains(path.id)) path,
          ]
        : const <LearningPath>[];
    final underWay = [
      for (final path in open)
        if (paths.started.contains(path.id)) path,
    ];
    void openPath(LearningPath path) =>
        context.push(RoutePaths.path(studysetId, path.id));
    String? nextStep(LearningPath path) => switch (paths.stepsDone[path.id]) {
      (done: _, :final total, next: (:final step, :final number)?) =>
        step.content.title.trim().isEmpty
            ? l10n.planStepOf(number, total)
            : l10n.planStepOfTitled(number, total, step.content.title),
      _ => null,
    };
    final exam = _examTask(
      context,
      studysetId,
      context.watch<ExamCubit>().state,
    );
    final tasks = [
      ?exam,
      if (due > 0)
        _Task(
          icon: LucideIcons.layers,
          title: l10n.planReview(due),
          onTap: () => startStudying(context, studysetId),
        ),
      if (practice > 0)
        _Task(
          icon: LucideIcons.terminal,
          title: l10n.planPractise(practice),
          onTap: () => unawaited(practiseStudyset(context, studysetId)),
        ),
      for (final path in underWay.isEmpty ? open.take(1) : underWay)
        _Task(
          icon: LucideIcons.route,
          title: paths.started.contains(path.id)
              ? l10n.planContinue(path.content.title)
              : l10n.planStart(path.content.title),
          subtitle: nextStep(path),
          onTap: () => openPath(path),
        ),
    ];
    return _pullToSync(context, scroll, [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        sliver: SliverToBoxAdapter(child: ExamSection(studysetId: studysetId)),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 56,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: total == 0 ? 0 : done / total,
                      strokeWidth: 6,
                      backgroundColor: colors.surfaceContainerHighest,
                    ),
                    Center(
                      child: Text(
                        '${total == 0 ? 0 : (done * 100 / total).round()}%',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  total == 0
                      ? l10n.planNoPaths
                      : l10n.planPathsDone(done, total),
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(l10n.planNextUp, style: theme.textTheme.titleMedium),
        ),
      ),
      if (tasks.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Text(
              l10n.planNothing,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          sliver: SliverList.list(children: tasks),
        ),
      if (total > 0) ...[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              l10n.planLearningPaths,
              style: theme.textTheme.titleMedium,
            ),
          ),
        ),
        SliverList.separated(
          itemCount: total,
          itemBuilder: (context, index) {
            final path = paths.paths[index];
            return _PathProgress(
              key: ValueKey(path.id),
              path: path,
              steps: paths.stepsDone[path.id],
              completed: paths.completed.contains(path.id),
              onTap: () => openPath(path),
            );
          },
          separatorBuilder: (context, _) => const Divider(height: 1),
        ),
      ],
      const _SliverFoot(),
    ]);
  }
}

/// Studying for the exam [state] holds in the studyset [studysetId], while
/// it is ahead and there are cards to study for it today; null otherwise.
_Task? _examTask(BuildContext context, String studysetId, ExamState state) {
  final ExamState(:choice, :plan, :progress) = state;
  final today = clock.now();
  if (choice == null ||
      plan == null ||
      progress == null ||
      choice.isPastAt(today)) {
    return null;
  }
  final count = examCardsToStudy(
    progress,
    examPace(
      today: today,
      examDate: choice.date,
      // As the day began, as the exam's session counts it.
      newCards: progress.newCards + progress.startedToday,
      stepsLeft: progress.steps - progress.stepsDone,
      pagesLeft: progress.pages - progress.pagesRead,
    ),
  );
  if (count == 0) {
    return null;
  }
  final l10n = AppLocalizations.of(context);
  return _Task(
    icon: LucideIcons.graduationCap,
    title: l10n.planStudyForExam(count, plan.name),
    onTap: () => context.push(
      RoutePaths.study(
        studysetId,
        query: const StudyFocus(exam: true).toQuery(),
      ),
    ),
  );
}

/// How far a path has come, in the plan: its title, a bar of its steps
/// done and how many of how many; a check once completed. A tap opens it.
class const _PathProgress({
  required final LearningPath path,

  /// Its steps done; null until worked out.
  required final PathStepsDone? steps,
  required final bool completed,
  required final VoidCallback onTap,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ListTile(
      leading: Icon(
        completed ? LucideIcons.circleCheck : LucideIcons.route,
        color: completed ? colors.primary : null,
      ),
      title: TitleWithKicker(
        title: path.content.title,
        kicker: path.content.secondaryTitle,
        titleMaxLines: 1,
      ),
      subtitle: switch (steps) {
        (:final done, :final total, next: _) when total > 0 => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: done / total,
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(2),
                  backgroundColor: colors.surfaceContainerHighest,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                l10n.planStepsDone(done, total),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        _ => null,
      },
      trailing: const Icon(LucideIcons.chevronRight),
      onTap: onTap,
    );
  }
}

/// Something to do next: a row that does it on a tap.
class const _Task({
  required final IconData icon,
  required final String title,
  required final VoidCallback onTap,

  /// What it is, more closely; null without.
  final String? subtitle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        tileColor: colors.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colors.outlineVariant),
        ),
        leading: Icon(icon, color: colors.primary),
        title: CutText(title, maxLines: 2),
        subtitle: switch (subtitle) {
          final subtitle? => CutText(
            subtitle,
            maxLines: 1,
          ),
          null => null,
        },
        trailing: const Icon(LucideIcons.chevronRight),
        onTap: onTap,
      ),
    );
  }
}
