import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_tabs.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_colors.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_importer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/widget/anki_import_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_topic.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/assistant_field.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_list.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_text_import_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/widget/hint_readings_offer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/widget/studyset_dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/suggestion_mode.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/widget/copy_update_banner.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/bloc/path_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/path_import_texts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/path_list.dart';
import 'package:halkyone_halkyon_flutter/src/feature/note/bloc/note_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/bloc/pdf_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/bloc/practice_list_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/widget/practice_sheets.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/widget/start_practising.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/widget/share_button.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/start_studying.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/content_tab_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/exam_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/material_filters_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/material_progress_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/studyset_activity_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/studyset_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/license_footer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_breadcrumb.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_navigation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_parts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_rail.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_side_panel.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A studyset's screen: where it sits, what it is about, its topics and its
/// flashcards, and what can be done with it.
///
/// From expanded windows on, two columns: on the left a split of the
/// topics, the introduction and the bibliography ([StudysetSidePanel]), the
/// flashcards on the right, and Study and Add material in the app bar.
/// Below that, the split opens in a sheet from the end of the path's line,
/// and Study and
/// Add material float at the bottom where the navigation bar steps aside,
/// sliding away while reading onwards (decided 2026-10-11: no drawer, whose
/// swipe from the edge is iOS's way back). The licence, if any, is the last line. The studyset's
/// colour, its own or the nearest above it, washes down from the top
/// ([TopGradient]); cobalt where none has one.
class const StudysetScreen({
  /// The studyset.
  required final Studyset studyset,

  /// All the person's studysets, for where it sits and where it can move.
  required final List<Studyset> all,

  /// Whether it opens asking what to import into it, as Import content
  /// from a menu elsewhere asks for: its imports run here.
  final bool importOnOpen = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final person = PersonDependencies.of(context);
    return MultiBlocProvider(
      providers: [
        // Its topics, and the progress of the whole studyset.
        BlocProvider(
          create: (context) => StudysetListBloc(
            person.studysets,
            person.studysetProgress,
            person.cards,
            person.paths,
            person.pdfSources,
            person.reviews,
            person.pathProgress,
            parentId: studyset.id,
          )..add(const StudysetListEventStarted()),
        ),
        // Its learning paths, for their tab and for Add material.
        BlocProvider(
          create: (context) => PathListBloc(
            person.paths,
            person.pathProgress,
            person.pathDeletions,
            studyset.id,
          )..add(const PathListEventStarted()),
        ),
        // Its notes, for their tab and Reorder beside the tabs.
        BlocProvider(
          create: (context) =>
              NoteListBloc(person.notes, person.noteDeletions, studyset.id)
                ..add(const NoteListEventStarted()),
        ),
        // Its PDFs, for the Files tab and for Add material.
        BlocProvider(
          create: (context) => PdfListBloc(
            person.pdfSources,
            person.pdfDeletions,
            person.cards,
            person.notes,
            person.assets,
            studyset.id,
          )..add(const PdfListEventStarted()),
        ),
        // Its practice, for its tab and for Add material (ADR 0082, D3).
        BlocProvider(
          create: (context) => PracticeListCubit(
            person.practice,
            person.studysets,
            person.reviews,
            studyset.id,
          )..start(),
        ),
        // The content tab to show once material was added.
        BlocProvider(create: (context) => ContentTabCubit()),
        BlocProvider(
          create: (context) =>
              MaterialFiltersCubit(PersonDependencies.of(context).tags)
                ..start(),
        ),
        // The exams it plans for, read once the study plan shows.
        BlocProvider(
          create: (context) => ExamCubit(
            studysets: person.studysets,
            cards: person.cards,
            tags: person.tags,
            reviews: person.reviews,
            paths: person.paths,
            pathProgress: person.pathProgress,
            pdfs: person.pdfSources,
            studysetId: studyset.id,
          ),
        ),
      ],
      child: MultiBlocListener(
        listeners: [
          // A path created here opens to be written.
          BlocListener<PathListBloc, PathListState>(
            listenWhen: (before, now) =>
                now.created != null && before.created != now.created,
            listener: (context, state) =>
                context.push(RoutePaths.editPath(studyset.id, state.created!)),
          ),
          // An import says what came in, or why nothing did.
          BlocListener<PathListBloc, PathListState>(
            listenWhen: (before, now) =>
                now.importResult != null &&
                !identical(before.importResult, now.importResult),
            listener: (context, state) {
              final l10n = AppLocalizations.of(context);
              final result = state.importResult!;
              if (result.failure == null) {
                context.read<ContentTabCubit>().show(StudysetTab.paths);
              }
              final message = switch ((result.failure, result.file)) {
                (final failure?, final file?) => l10n.pathImportFileFailed(
                  file,
                  l10n.pathImportProblemText(failure),
                ),
                (final failure?, null) => l10n.pathImportFailed(
                  l10n.pathImportProblemText(failure),
                ),
                (null, _) => [
                  if (result.paths == 1)
                    l10n.pathImported(result.title, result.steps)
                  else
                    l10n.pathsImported(result.paths, result.steps),
                  if (result.skippedBlocks > 0)
                    l10n.pathImportSkipped(result.skippedBlocks),
                ].join(' '),
              };
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(message)));
            },
          ),
          // A PDF uploaded shows in Files; a file the studyset holds
          // already asks first; a refused one says why.
          BlocListener<PdfListBloc, PdfListState>(
            listenWhen: (before, now) =>
                now.importOutcome != null &&
                !identical(before.importOutcome, now.importOutcome),
            listener: (context, state) async {
              final l10n = AppLocalizations.of(context);
              final messenger = ScaffoldMessenger.of(context);
              final (:result, :title) = state.importOutcome!;
              void tell(String message) =>
                  messenger.showSnackBar(SnackBar(content: Text(message)));
              switch (result) {
                case PdfImported():
                  context.read<ContentTabCubit>().show(StudysetTab.files);
                  tell(l10n.pdfAdded(title));
                case PdfAlreadyThere(:final id):
                  final bloc = context.read<PdfListBloc>();
                  final existing = [
                    for (final row in state.rows)
                      if (row.source.id == id) row.source.content.title,
                  ].firstOrNull;
                  if (await _addCopy(context, existing ?? title)) {
                    bloc.add(const PdfListEventImportedAgain());
                  }
                case PdfRefused(reason: PdfRefusal.notPdf):
                  tell(l10n.pdfNotPdf);
                case PdfRefused(reason: PdfRefusal.tooLarge, :final maxBytes):
                  tell(
                    l10n.pdfTooLarge(
                      (maxBytes ?? AssetRepository.defaultMaxPdfBytes) ~/
                          (1024 * 1024),
                    ),
                  );
                case PdfRefused(reason: PdfRefusal.notText):
                  tell(l10n.markdownNotText);
                case PdfRefused(reason: PdfRefusal.textTooLarge):
                  tell(
                    l10n.markdownTooLarge(
                      AssetRepository.maxBytes ~/ (1024 * 1024),
                    ),
                  );
              }
            },
          ),
        ],
        child: CardListScope(
          studysetId: studyset.id,
          child: importOnOpen
              ? _ImportOnOpen(
                  studysetId: studyset.id,
                  child: _StudysetView(studyset: studyset, all: all),
                )
              : _StudysetView(studyset: studyset, all: all),
        ),
      ),
    );
  }

  /// Asks whether to add a file the studyset holds already, as [title], as
  /// a copy; a tap beside the dialog keeps the one there.
  Future<bool> _addCopy(BuildContext context, String title) async {
    final l10n = AppLocalizations.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.pdfDuplicateTitle),
            content: Text(l10n.pdfDuplicateMessage(title)),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.pdfDuplicateKeep),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.pdfDuplicateAdd),
              ),
            ],
          ),
        ) ??
        false;
  }
}

class const _StudysetView({
  required final Studyset studyset,
  required final List<Studyset> all,
}) extends StatefulWidget {
  @override
  State<_StudysetView> createState() => _StudysetViewState();
}

class _StudysetViewState() extends State<_StudysetView> {
  /// How far the floating bar rises above the licence line.
  static const _licenceClearance = 40.0;

  /// Add material's sheet, which "All topics" opens too.
  final _addMaterial = _AddMaterialOpener();

  /// Whether the pointer is over Study and the heart, which then shows.
  final _headerHovered = ValueNotifier(false);

  @override
  void dispose() {
    _headerHovered.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final studyset = widget.studyset;
    final all = widget.all;
    // The topics, the introduction and the bibliography, one at a time
    // (decided by the developer, 10 Nov 2026): in the side bar from
    // expanded windows on, below that in a sheet ([_showTopics]).
    final rail = StudysetSidePanel(
      studyset: studyset,
      topics: StudysetRail(
        parent: studyset,
        all: all,
        onAddMaterial: _addMaterial.open,
      ),
    );
    final color =
        PaletteColor.byName(colorNameOf(studyset.id, all))?.background ??
        Brand.primary;
    return HintReadingsOffer(
      studyset: studyset,
      all: all,
      child: _Parts(
        studysetId: studyset.id,
        all: all,
        builder: (context, parts) => _withFab(
          context,
          rail,
          _Content(
            studysetId: studyset.id,
            parts: parts,
            booksFor: studyset.viewOnly ? null : studyset.content.title,
          ),
          parts,
          color,
        ),
      ),
    );
  }

  /// The screen, with what floats over it, around [content] and the
  /// switch between its [parts].
  Widget _withFab(
    BuildContext context,
    Widget rail,
    Widget content,
    _PartsView parts,
    Color color,
  ) {
    final studyset = widget.studyset;
    final theme = Theme.of(context);
    final wide = context.windowSize.isAtLeastExpanded;
    final open = composerOpen(context);
    // Above the licence line, which it would cover otherwise; unfolded, the
    // field takes its usual place over it. Moved by padding rather than by
    // another location of the scaffold's, which the scaffold would animate
    // by scaling the button out and in (the flicker of 4 Nov 2026, D69).
    final raise = !wide && !open && LicenseFooter.shows(studyset.content)
        ? _licenceClearance
        : 0.0;
    // From expanded windows on, Study and Add material are in the app bar,
    // and the web search floats alone; they stay where they are while the
    // parts scroll, which end with room for them (the developer's, 19 Dec
    // 2026: steadier than their sliding away).
    final fab = wide
        ? (assistantOn(context)
              ? AssistantButton(
                  topic: AssistantTopicStudyset(
                    id: studyset.id,
                    title: studyset.content.title,
                    description: studyset.content.description,
                  ),
                )
              : null)
        // Asking stands at the left of the bar's row, smaller (decided
        // 2026-10-16, as Vaia has it; in the row since 2026-11-01);
        // unfolded, its field takes the bar's place.
        : Padding(
            padding: EdgeInsets.only(bottom: raise),
            child: AssistantButton(
              topic: AssistantTopicStudyset(
                id: studyset.id,
                title: studyset.content.title,
                description: studyset.content.description,
              ),
              small: true,
              beside: _StudyBar(
                studyset: studyset,
                addMaterial: _addMaterial,
              ),
            ),
          );
    return TopGradient(
      color: color,
      background: theme.colorScheme.surfaceContainerLow,
      extent: 180,
      // The space the screen gets, which beside the rail is less than the
      // window's.
      child: LayoutBuilder(
        builder: (context, constraints) => _scaffold(
          context,
          fab,
          rail,
          content,
          parts,
          width: constraints.maxWidth,
        ),
      ),
    );
  }

  /// How wide each part's button is in the path's line.
  static const _partWidth = 120.0;

  /// The room between the title's row and the rows below it.
  static const headerGap = 8.0;

  /// From expanded windows on: how wide the column of the description and
  /// the topics is, and the room around and between the two columns.
  static const _sideColumnWidth = 420.0;
  static const _gutter = 12.0;

  /// The room between the material and the licence's line below it, which
  /// adds its own 4 above its text: 8 in all (the developer's, 25 Dec 2026).
  static const _aboveLicense = 4.0;

  /// How wide the screen has to be for Add material to show its label in
  /// the app bar; below, it is an icon, so Study, Share and the options fit.
  static const _roomyWidth = 960.0;

  Widget _scaffold(
    BuildContext context,
    Widget? fab,
    Widget rail,
    Widget content,
    _PartsView parts, {
    required double width,
  }) {
    final roomy = width >= _roomyWidth;
    final studyset = widget.studyset;
    final all = widget.all;
    final theme = Theme.of(context);
    final wide = context.windowSize.isAtLeastExpanded;
    final licensed = LicenseFooter.shows(studyset.content);
    // Looked at as a suggestion: nothing to study, add, share or change,
    // and the ways back and out are the suggestion's bar (Halkyon's ADR
    // 0065, D17): its button leads back from a topic opened within it, and
    // closes the suggestion from the first.
    final suggestion = SuggestionMode.maybeOf(context) != null;
    final canGoBack = !suggestion && context.canPop();
    // Leaving would close the lists' blocs, and cut off what they import.
    final busy =
        context.select<PdfListBloc, bool>((bloc) => bloc.state.importing) ||
        context.select<PathListBloc, bool>((bloc) => bloc.state.importing);
    // In the header, as Vaia has it (decided 2026-10-12): below expanded
    // windows in a line of its own under the title, from there on in the
    // path's line, which the topics leave free there, centred above the
    // material it switches.
    final partSwitch = parts.settled && !suggestion
        ? StudysetPartSwitch(
            parts: parts.parts,
            current: parts.shown,
            onChosen: parts.show,
          )
        : null;
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          systemOverlayStyle: TopGradient.overlayStyle(context),
          leading: canGoBack
              ? StudysetBackButton(
                  ancestors: ancestorsOf(studyset.id, all),
                  all: all,
                  enabled: !busy,
                )
              : null,
          title: TitleWithKicker(
            title: studyset.content.title,
            kicker: studyset.content.secondaryTitle,
            titleMaxLines: 1,
            titleStyle:
                theme.appBarTheme.titleTextStyle ?? theme.textTheme.titleLarge,
          ),
          actions: [
            if (wide && !suggestion) ...[
              // The heart first, then Study (the developer's, 2 Dec 2026):
              // where the row begins, a heart that isn't there isn't
              // missed. It comes while the pointer is over it or Study.
              _Hovered(
                hovered: _headerHovered,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _FavouriteHeart(
                      studyset: studyset,
                      hovered: _headerHovered,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: SizedBox(
                        height: 48,
                        child: _StudyButton(
                          studyset: studyset,
                          inAppBar: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // A Viewer adds nothing (Halkyon's ADR 0044, D30), and
              // suggests material instead (D44, D48).
              if (studyset.viewOnly)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: _SuggestMaterial(
                    studysetId: studyset.id,
                    controller: _addMaterial.menu,
                    builder: (context, open) => roomy
                        ? FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 48),
                            ),
                            onPressed: ticked(
                              open,
                            ),
                            icon: const Icon(LucideIcons.pencilLine),
                            label: Text(
                              AppLocalizations.of(
                                context,
                              ).studysetSuggestMaterial,
                            ),
                          )
                        : IconButton.filledTonal(
                            tooltip: AppLocalizations.of(
                              context,
                            ).studysetSuggestMaterial,
                            onPressed: ticked(
                              open,
                            ),
                            icon: const Icon(LucideIcons.pencilLine),
                          ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: _AddMaterial(
                    studysetId: studyset.id,
                    opener: _addMaterial,
                    builder: (context, open) => roomy
                        ? FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 48),
                            ),
                            onPressed: ticked(
                              open,
                            ),
                            icon: const Icon(LucideIcons.plus),
                            label: Text(
                              AppLocalizations.of(context).studysetAddMaterial,
                            ),
                          )
                        : IconButton.filledTonal(
                            tooltip: AppLocalizations.of(context)
                                .studysetAddMaterial,
                            onPressed: ticked(
                              open,
                            ),
                            icon: const Icon(LucideIcons.plus),
                          ),
                  ),
                ),
            ],
            if (!suggestion) ...[
              if (!wide)
                _Hovered(
                  hovered: _headerHovered,
                  child: _FavouriteHeart(
                    studyset: studyset,
                    hovered: _headerHovered,
                  ),
                ),
              Padding(
                padding: wide
                    ? const EdgeInsets.symmetric(horizontal: 8)
                    : EdgeInsets.zero,
                child: ShareButton(studyset: studyset, all: all),
              ),
              // Below expanded windows the icons stand side by side, as
              // far apart from each other: room at the end alone.
              Padding(
                padding: wide
                    ? const EdgeInsets.symmetric(horizontal: 8)
                    : const EdgeInsets.only(right: 8),
                child: _Options(studyset: studyset, all: all),
              ),
            ],
          ],
        ),
        floatingActionButton: suggestion ? null : fab,
        // One location whatever the field does (D69).
        floatingActionButtonLocation: wide
            ? FloatingActionButtonLocation.startFloat
            : FloatingActionButtonLocation.centerFloat,
        // The keyboard covers the screen rather than shrinking it while the
        // field is open, which lifts itself above it (D69).
        resizeToAvoidBottomInset: !composerOpen(context),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Room between the title's row and what follows it, setting
            // them apart by space rather than a line (decided 2026-10-12).
            const SizedBox(height: headerGap),
            if (studyset.viewOnly && !suggestion)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: ViewOnlyNote(),
              ),
            if (!wide && !suggestion)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                // Its room kept while the part to show is settled.
                child:
                    partSwitch ??
                    const SizedBox(height: StudysetPartSwitch.height),
              ),
            StudysetBreadcrumb(
              ancestors: ancestorsOf(studyset.id, all),
              current: studyset,
              all: all,
              enabled: !busy && !suggestion,
              trailing: wide
                  ? switch (partSwitch) {
                      final partSwitch? => _aboveMaterial(
                        partSwitch,
                        switchWidth: _partWidth * parts.parts.length,
                        width: width,
                      ),
                      null => null,
                    }
                  : _TopicsButton(
                      count: context.select<StudysetListBloc, int>(
                        (bloc) => switch (bloc.state) {
                          StudysetListStateLoaded(:final studysets) =>
                            studysets.length,
                          _ => 0,
                        },
                      ),
                      onPressed: () => _showTopics(context),
                    ),
            ),
            CopyUpdateBanner(studyset: studyset),
            Expanded(
              child: wide
                  ? Padding(
                      padding: EdgeInsets.fromLTRB(
                        _gutter,
                        4,
                        _gutter,
                        licensed ? _aboveLicense : _gutter,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            width: _sideColumnWidth,
                            // Tab goes through one column, then the other.
                            child: FocusTraversalGroup(
                              child: SectionCard(
                                // Each part keeps its own room below: a
                                // foot's button as much as above it.
                                padding: EdgeInsets.zero,
                                scrolls: true,
                                child: rail,
                              ),
                            ),
                          ),
                          const SizedBox(width: _gutter),
                          Expanded(
                            child: FocusTraversalGroup(
                              child: SectionCard(
                                padding: EdgeInsets.zero,
                                scrolls: true,
                                child: content,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Padding(
                      padding: EdgeInsets.fromLTRB(
                        12,
                        4,
                        12,
                        licensed ? _aboveLicense : 12,
                      ),
                      child: SectionCard(
                        padding: EdgeInsets.zero,
                        scrolls: true,
                        child: content,
                      ),
                    ),
            ),
            LicenseFooter(content: studyset.content),
          ],
        ),
      ),
    );
  }

  /// [partSwitch], [switchWidth] wide, at the end of the path's line where
  /// it stands centred above the material's column, in a screen [width]
  /// wide; at the line's end where that column is narrower than the switch.
  static Widget _aboveMaterial(
    Widget partSwitch, {
    required double switchWidth,
    required double width,
  }) {
    const columnStart = _gutter + _sideColumnWidth + _gutter;
    final columnEnd = width - _gutter;
    final switchEnd = (columnStart + columnEnd + switchWidth) / 2;
    return Padding(
      // The line ends [StudysetBreadcrumb.trailingEndPadding] before the
      // screen does.
      padding: EdgeInsetsDirectional.only(
        end: math.max(
          0,
          width - StudysetBreadcrumb.trailingEndPadding - switchEnd,
        ),
      ),
      child: SizedBox(width: switchWidth, child: partSwitch),
    );
  }

  /// How much of the window's height the topics' sheet takes.
  static const _sheetHeight = 0.7;

  /// Shows the topics in a sheet, below expanded windows, and does what was
  /// chosen there once it has closed: from this screen, which stays, rather
  /// than from the sheet, which goes.
  Future<void> _showTopics(BuildContext context) async {
    final studyset = widget.studyset;
    final all = widget.all;
    final bloc = context.read<StudysetListBloc>();
    final choice = await showAdaptiveSheet<_TopicsChoice>(
      context,
      builder: (sheetContext) {
        void choose(_TopicsChoice choice) =>
            Navigator.of(sheetContext).pop(choice);
        return BlocProvider.value(
          value: bloc,
          child: SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * _sheetHeight,
            // Snack bars of its own, so a topic deleted offers its Undo on
            // the sheet rather than behind it.
            child: ScaffoldMessenger(
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: SafeArea(
                  top: false,
                  child: StudysetSidePanel(
                    studyset: studyset,
                    topics: StudysetRail(
                      parent: studyset,
                      all: all,
                      onAddMaterial: () => choose(const _AddMaterialChoice()),
                      onOpen: (topic) => choose(_OpenTopic(topic)),
                      onStudy: (chosen) => choose(_StudyTopic(chosen)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
    if (!context.mounted) {
      return;
    }
    switch (choice) {
      case _OpenTopic(:final topic):
        if (SuggestionMode.maybeOf(context) case final mode?) {
          mode.onOpenTopic(topic.id);
        } else {
          openStudysetWithin(
            context,
            from: studyset.id,
            id: topic.id,
            all: all,
          );
        }
      case _StudyTopic(studyset: final chosen):
        await studyOrPractise(
          context,
          chosen.id,
          bloc.state.progressOf(chosen.id),
        );
        bloc.add(const StudysetListEventProgressRefreshRequested());
      case _AddMaterialChoice():
        _addMaterial.open();
      case null:
        break;
    }
  }
}

/// Which part of the studyset shows, as the switch above it and the content
/// share it: whether that is settled yet, the parts there are, the one
/// shown, each part's scrolling, and how to show another.
typedef _PartsView = ({
  bool settled,
  List<StudysetPart> parts,
  StudysetPart shown,
  Map<StudysetPart, ScrollController> scrolls,
  ValueChanged<StudysetPart> show,
});

/// The studyset's content in three parts, chosen with the switch in the
/// header: Material (its learning paths, flashcards, notes and files, a tab
/// each), Progress (how much is learnt, what is due, the study time this
/// week; always, nothing yet where nothing was studied, decided 2026-10-12,
/// so the switch never changes as reviews are read) and Study plan (what to
/// do next, and how far each path has come). [builder] gets which shows.
///
/// It opens on the part it was left on, on this device ([StudysetTabs],
/// decided 2026-10-11). Opened here for the first time, it opens on the
/// study plan while a path is not completed yet, else on the material;
/// until it knows which, it shows that it is loading rather than one part
/// and then another. Material added or imported shows in its part
/// ([ContentTabCubit]). Once the person chose a part, or material was
/// added, opening no longer moves it.
class const _Parts({
  required final String studysetId,

  /// All the person's studysets, for what is inside this one.
  required final List<Studyset> all,
  required final Widget Function(BuildContext context, _PartsView parts)
  builder,
}) extends StatefulWidget {
  @override
  State<_Parts> createState() => _PartsState();
}

class _PartsState() extends State<_Parts> {
  /// The part each studyset was left on, on this device.
  late final StudysetTabs _kept = PersonDependencies.of(context).studysetTabs;

  /// Whether the part shown is settled: the one it was left on, chosen on
  /// opening, by the person, or for material added. Until then, no part
  /// shows.
  var _settled = false;

  /// The part shown, once settled.
  var _part = StudysetPart.material;

  /// Each part's scrolling, to go back to its top.
  final _scrolls = {
    for (final part in StudysetPart.values) part: ScrollController(),
  };

  @override
  void initState() {
    super.initState();
    final kept = _kept.of(widget.studysetId);
    // A part, or a tab kept before there were parts.
    if (StudysetPart.values.asNameMap()[kept] ??
            StudysetTab.values.asNameMap()[kept]?.part
        case final part?) {
      _part = part;
      _settled = true;
    }
  }

  @override
  void dispose() {
    for (final scroll in _scrolls.values) {
      scroll.dispose();
    }
    super.dispose();
  }

  /// Keeps [part] as the one the studyset was left on, unless what is kept
  /// says it already: the material's tab, which the material keeps, is in
  /// the material.
  void _keep(StudysetPart part) {
    // A suggestion shows its material alone and keeps nothing (Halkyon's
    // ADR 0065, D17).
    if (SuggestionMode.maybeOf(context) != null) {
      return;
    }
    final kept = _kept.of(widget.studysetId);
    if ((StudysetPart.values.asNameMap()[kept] ??
            StudysetTab.values.asNameMap()[kept]?.part) !=
        part) {
      unawaited(_kept.keep(widget.studysetId, part.name));
    }
  }

  /// Shows [part], kept for the next time; chosen again, it goes back to
  /// its top.
  void _show(StudysetPart part) {
    final scroll = _scrolls[part]!;
    if (_settled && part == _part && scroll.hasClients) {
      scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
    setState(() {
      _part = part;
      _settled = true;
    });
    _keep(part);
  }

  /// Chooses the part to open on, once the paths are known: the plan while
  /// one is in progress, else the material.
  void _chooseOnOpening(PathListState paths) {
    if (_settled || !mounted) {
      return;
    }
    final StudysetPart part;
    if (paths.completionKnown && paths.hasOpenPaths) {
      part = StudysetPart.plan;
    } else if (paths.completionKnown || paths.failed) {
      part = StudysetPart.material;
    } else {
      return;
    }
    setState(() {
      _part = part;
      _settled = true;
    });
    _keep(part);
  }

  @override
  Widget build(BuildContext context) {
    final person = PersonDependencies.of(context);
    final studysetIds = subtreeOf(widget.studysetId, widget.all);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => StudysetActivityCubit(
            person.cards,
            person.reviews,
            studysetIds,
          ),
        ),
        BlocProvider(
          create: (context) => MaterialProgressCubit(
            person.paths,
            person.pathProgress,
            person.pdfSources,
            studysetIds,
          ),
        ),
      ],
      child: MultiBlocListener(
        listeners: [
          BlocListener<ContentTabCubit, ContentTabState>(
            listener: (context, request) {
              if (request != null) {
                _show(request.tab.part);
              }
            },
          ),
          BlocListener<PathListBloc, PathListState>(
            listener: (context, state) => _chooseOnOpening(state),
          ),
        ],
        child: Builder(
          builder: (context) {
            // A suggestion changes the material alone: neither the
            // person's progress nor their plan is in it (Halkyon's ADR
            // 0065, D17).
            if (SuggestionMode.maybeOf(context) != null) {
              return widget.builder(context, (
                settled: true,
                parts: const [StudysetPart.material],
                shown: StudysetPart.material,
                scrolls: _scrolls,
                show: (_) {},
              ));
            }
            if (!_settled) {
              // The paths may be known already.
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => _chooseOnOpening(context.read<PathListBloc>().state),
              );
            }
            return widget.builder(context, (
              settled: _settled,
              parts: StudysetPart.values,
              shown: _part,
              scrolls: _scrolls,
              show: _show,
            ));
          },
        ),
      ),
    );
  }
}

/// The part of the studyset [parts] shows; a spinner until that is
/// settled.
class const _Content({
  required final String studysetId,
  required final _PartsView parts,

  /// Its title, for the books it fits ([MaterialPart.booksFor]).
  required final String? booksFor,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (!parts.settled) {
      return const Center(child: AppLoadingIndicator());
    }
    // Buttons say what they do where there is room.
    final labelled = MediaQuery.sizeOf(context).width >= 480;
    return IndexedStack(
      index: parts.shown.index,
      children: [
        MaterialPart(
          studysetId: studysetId,
          scroll: parts.scrolls[StudysetPart.material]!,
          labelled: labelled,
          shown: parts.shown == StudysetPart.material,
          booksFor: booksFor,
        ),
        ProgressPart(
          studysetId: studysetId,
          scroll: parts.scrolls[StudysetPart.progress]!,
        ),
        PlanPart(
          studysetId: studysetId,
          scroll: parts.scrolls[StudysetPart.plan]!,
        ),
      ],
    );
  }
}

/// [child], the header's Study and heart, telling [hovered] whether the
/// pointer is over it.
class const _Hovered({
  required final ValueNotifier<bool> hovered,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => hovered.value = true,
    onExit: (_) => hovered.value = false,
    child: child,
  );
}

/// The studyset's heart, first in the header's row (the developer's, 2 Dec
/// 2026; after Study from 27 Nov, which followed Add material from 1 Dec),
/// where one that isn't there isn't missed. With a mouse, a favourite's
/// filled heart takes it out of the favourites with Undo, and an outline
/// one comes while the pointer is over it or Study ([hovered]; the whole
/// header until 1 Dec 2026) to make it one in a click, its place kept
/// meanwhile; on touch, a favourite's heart only says so, made and unmade
/// in the options, as a tap there would come by mistake, and none takes no
/// room.
class const _FavouriteHeart({
  required final Studyset studyset,
  required final ValueListenable<bool> hovered,
}) extends StatelessWidget {
  /// The room it takes, whether a mouse is there or not: on Linux the mouse
  /// goes whenever the pointer leaves the window and comes back as it
  /// enters, and the heart's 48 without one against the button's 40 at the
  /// desktop's density moved what stood beside it (2 Dec 2026).
  static const _size = 48.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final favourite = Theme.of(context).halkyonColors.favourite;
    final starred = studyset.starredAt != null;
    final mice = RendererBinding.instance.mouseTracker;
    return ListenableBuilder(
      listenable: Listenable.merge([mice, hovered]),
      builder: (context, _) {
        if (!mice.mouseIsConnected) {
          return starred
              ? SizedBox.square(
                  dimension: _size,
                  child: Center(
                    child: Icon(
                      Icons.favorite,
                      color: favourite,
                      semanticLabel: l10n.favouritesTitle,
                    ),
                  ),
                )
              : const SizedBox.shrink();
        }
        final shown = starred || hovered.value;
        return SizedBox.square(
          dimension: _size,
          child: Center(
            child: IgnorePointer(
              ignoring: !shown,
              child: AnimatedOpacity(
                opacity: shown ? 1 : 0,
                duration: const Duration(milliseconds: 120),
                child: IconButton(
                  // Lucide has no filled heart, and its fill says it is on.
                  icon: Icon(starred ? Icons.favorite : Icons.favorite_border),
                  color: starred ? favourite : null,
                  tooltip: starred
                      ? l10n.studysetUnfavorite
                      : l10n.studysetFavorite,
                  onPressed: ticked(() => toggleFavourite(context, studyset)),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Studying the studyset, everything inside it, as a pill: "Learn 12
/// flashcards" ([inAppBar]) or "Learn 12" (floating) while cards are due,
/// "Study" otherwise; "Practise 2 scenarios" or "Practise (2)" where it
/// holds no card but practice is left today (ADR 0082, D6); off, saying why,
/// with nothing to study (an archived studyset rests). With a path not
/// finished, a chevron beside it offers that path too: in a menu in the app
/// bar, in a sheet when floating.
class const _StudyButton({
  required final Studyset studyset,
  required final bool inAppBar,
}) extends StatelessWidget {
  Future<void> _study(BuildContext context) async {
    final bloc = context.read<StudysetListBloc>();
    // with cards it goes on with those, past the day's limits too
    await (_practises(bloc.state.progressOf(studyset.id))
        ? practiseStudyset(context, studyset.id)
        : startStudying(context, studyset.id));
    bloc.add(const StudysetListEventProgressRefreshRequested());
  }

  /// Whether it practises: no card to study or go on with, but practice left
  /// today (the developer's, 20 Dec 2026).
  static bool _practises(StudyProgress? progress) =>
      progress != null && progress.cards == 0 && progress.invitesPractice;

  void _openPath(BuildContext context, LearningPath path) =>
      unawaited(context.push(RoutePaths.path(studyset.id, path.id)));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final progress = context.select<StudysetListBloc, StudyProgress?>(
      (bloc) => switch (bloc.state) {
        StudysetListStateLoaded(:final progress) => progress[studyset.id],
        _ => null,
      },
    );
    final paths = context.watch<PathListBloc>().state;
    final archived = studyset.isArchived;
    final path = archived ? null : paths.nextOpenPath;
    final due = archived ? 0 : progress?.due ?? 0;
    final practises = !archived && _practises(progress);
    final enabled =
        !archived &&
        (due > 0 || (progress?.cards ?? 0) > 0 || practises || path != null);
    // Nothing left within the day's limits, but cards to go on with: the
    // session offers going past them (the developer's, 18 Dec 2026).
    final pastLimits = !archived && due == 0 && (progress?.cards ?? 0) > 0;
    final icon = practises ? LucideIcons.terminal : LucideIcons.brain;
    final scenarios = progress?.practice ?? 0;
    final label = practises
        ? inAppBar
              ? l10n.planPractise(scenarios)
              : l10n.practiceStart(scenarios)
        : pastLimits
        ? l10n.studysetKeepGoing
        : due == 0
        ? l10n.studysetStudy
        : inAppBar
        ? l10n.studysetLearnFlashcards(due)
        : l10n.studysetLearnCount(due);
    final radius = inAppBar ? 20.0 : 28.0;
    if (path == null || !enabled) {
      return _StudyPill(
        label: label,
        icon: icon,
        enabled: enabled,
        quiet: pastLimits,
        radius: radius,
        onStudy: () => _study(context),
      );
    }
    final started = paths.started.contains(path.id);
    final pathLabel = started
        ? l10n.studysetContinuePath(path.content.title)
        : l10n.studysetStartPath(path.content.title);
    if (!inAppBar) {
      return _StudyPill(
        label: label,
        icon: icon,
        enabled: true,
        quiet: pastLimits,
        radius: radius,
        onStudy: () => _study(context),
        onChooseMode: () => _chooseMode(
          context,
          pathLabel: pathLabel,
          pathHint: started
              ? l10n.studysetContinuePathHint
              : l10n.studysetStartPathHint,
          onPath: () => _openPath(context, path),
          practiseLabel: practises ? label : null,
        ),
      );
    }
    return MenuAnchor(
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.play),
          onPressed: () => _openPath(context, path),
          child: Text(pathLabel),
        ),
        MenuItemButton(
          leadingIcon: Icon(icon),
          onPressed: () => _study(context),
          child: Text(label),
        ),
      ],
      builder: (context, menu, _) => _StudyPill(
        label: label,
        icon: icon,
        enabled: true,
        quiet: pastLimits,
        radius: radius,
        onStudy: () => _study(context),
        onChooseMode: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }

  /// Asks how to study: the path, or the cards by spaced repetition, or
  /// today's practice in their place ([practiseLabel]).
  Future<void> _chooseMode(
    BuildContext context, {
    required String pathLabel,
    required String pathHint,
    required VoidCallback onPath,
    String? practiseLabel,
  }) {
    final l10n = AppLocalizations.of(context);
    return showAdaptiveSheet<void>(
      context,
      builder: (sheetContext) {
        void then(VoidCallback action) {
          Navigator.of(sheetContext).pop();
          action();
        }

        return SheetScaffold(
          title: l10n.studysetStudyMode,
          body: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(LucideIcons.play),
                title: Text(pathLabel),
                subtitle: Text(pathHint),
                onTap: () => then(onPath),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  practiseLabel == null
                      ? LucideIcons.brain
                      : LucideIcons.terminal,
                ),
                title: Text(practiseLabel ?? l10n.studysetSpacedRepetition),
                subtitle: practiseLabel == null
                    ? Text(l10n.studysetSpacedRepetitionHint)
                    : null,
                onTap: () => then(() => _study(context)),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The Study pill: [icon] and [label] on the primary container, raised;
/// with [onChooseMode], a chevron after a thin line chooses how to study.
/// Off, it is flat and dim, and says that there is nothing to study yet.
class const _StudyPill({
  required final String label,
  required final IconData icon,
  required final bool enabled,
  required final double radius,

  /// Past the day's limits: in the secondary colour, lower, as studying is
  /// done for the day.
  final bool quiet = false,
  required final VoidCallback onStudy,
  final VoidCallback? onChooseMode,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final shape = BorderRadius.circular(radius);
    Widget content(Color color, {required double end}) => Padding(
      padding: EdgeInsets.fromLTRB(20, 14, end, 14),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Flexible(
            child: CutText(
              label,
              maxLines: 1,
              style: theme.textTheme.titleSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    if (!enabled) {
      return Tooltip(
        message: l10n.studysetNothingToStudy,
        child: Material(
          color: scheme.onSurface.withValues(alpha: 0.12),
          borderRadius: shape,
          clipBehavior: Clip.antiAlias,
          child: content(scheme.onSurface.withValues(alpha: 0.38), end: 20),
        ),
      );
    }
    final foreground = quiet
        ? scheme.onSecondaryContainer
        : scheme.onPrimaryContainer;
    final choose = onChooseMode;
    return Material(
      elevation: quiet ? 2 : 6,
      color: quiet ? scheme.secondaryContainer : scheme.primaryContainer,
      borderRadius: shape,
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: InkWell(
              onTap: ticked(onStudy),
              child: content(foreground, end: choose == null ? 20 : 14),
            ),
          ),
          if (choose != null) ...[
            Container(
              width: 1,
              height: 24,
              color: foreground.withValues(alpha: 0.3),
            ),
            Tooltip(
              message: l10n.studysetStudyMode,
              child: InkWell(
                onTap: ticked(choose),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  child: Icon(
                    LucideIcons.chevronDown,
                    size: 18,
                    color: foreground,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// What can be added to the studyset, behind [builder]'s trigger: a
/// learning path, flashcards, a note, a PDF, words from a video or song of
/// the person's Jellyfin server once this device is signed in to one (in
/// Settings, decided 2026-10-13: as the assistant shows only once switched
/// on) or the instance suggests one, and words from the dictionary of its
/// language where the instance has one. What is added shows in its own tab ([ContentTabCubit]): what is
/// written there once the person comes back, what is uploaded once it is
/// in. Imports are under the options.
/// What a Viewer suggests anew within a shared studyset (Halkyon's ADR
/// 0044, D48): a flashcard or a note, written in the composer or the note
/// editor as a suggestion from the start.
class const _SuggestMaterial({
  required final String studysetId,
  required final MenuController controller,

  /// The button, given what opens and closes the menu.
  required final Widget Function(BuildContext context, VoidCallback open)
  builder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MenuAnchor(
      controller: controller,
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.plus),
          onPressed: () => context.push(RoutePaths.newCard(studysetId)),
          child: Text(l10n.suggestNewFlashcard),
        ),
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.notebookPen),
          onPressed: () => context.push(RoutePaths.newNote(studysetId)),
          child: Text(l10n.suggestNewNote),
        ),
      ],
      builder: (context, menu, _) =>
          builder(context, () => menu.isOpen ? menu.close() : menu.open()),
    );
  }
}

/// Opens Add material's sheet from elsewhere on the screen ("All topics"),
/// or a Viewer's Suggest material menu ([menu]), which has none.
final class _AddMaterialOpener() {
  final menu = MenuController();
  VoidCallback? _sheet;

  void open() => (_sheet ?? menu.open)();
}

/// Add material: a sheet of tiles, as the assistant's + shows its sources
/// (the developer's, 27 Nov 2026, in place of a menu of seven): a path,
/// flashcards, a note, a file, Jellyfin (one tile, its screen listing every
/// kind of library) and the dictionary, the last two where there are.
class const _AddMaterial({
  required final String studysetId,
  required final _AddMaterialOpener opener,

  /// The button, given what opens the sheet.
  required final Widget Function(BuildContext context, VoidCallback open)
  builder,
}) extends StatefulWidget {
  @override
  State<_AddMaterial> createState() => _AddMaterialState();
}

class _AddMaterialState() extends State<_AddMaterial> {
  bool _jellyfin = false;
  Dictionary? _dictionary;

  @override
  void initState() {
    super.initState();
    final dependencies = Dependencies.of(context);
    // What the device keeps of Jellyfin, read once; no server is asked.
    unawaited(dependencies.jellyfin.open());
    // Whether the instance suggests a server (it asks the instance alone).
    unawaited(dependencies.jellyfinSuggestion.look());
    widget.opener._sheet = _open;
  }

  @override
  void didUpdateWidget(_AddMaterial oldWidget) {
    super.didUpdateWidget(oldWidget);
    widget.opener._sheet = _open;
  }

  @override
  void dispose() {
    if (widget.opener._sheet == _open) {
      widget.opener._sheet = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dependencies = Dependencies.of(context);
    return ValueListenableBuilder(
      valueListenable: dependencies.jellyfin.state,
      builder: (context, jellyfin, _) => ValueListenableBuilder(
        valueListenable: dependencies.jellyfinSuggestion.server,
        builder: (context, suggested, _) => StudysetDictionary(
          builder: (context, dictionary) {
            // Signed in, or a server the instance suggests to sign in to.
            _jellyfin = jellyfin?.account != null || suggested != null;
            // Only for a language the instance has a dictionary of.
            _dictionary = dictionary;
            return widget.builder(context, _open);
          },
        ),
      ),
    );
  }

  Future<void> _open() async {
    final l10n = AppLocalizations.of(context);
    final practice = context.read<PracticeListCubit>().state;
    final choices = [
      (_Material.path, LucideIcons.route, l10n.studysetCreatePath),
      (_Material.cards, LucideIcons.plus, l10n.studysetCreateFlashcards),
      (_Material.note, LucideIcons.notebookPen, l10n.studysetCreateNote),
      (_Material.file, LucideIcons.upload, l10n.pdfUploadMenu),
      // Only for coding's subjects (the developer's, 19 Dec 2026).
      if (practice.offered)
        (
          _Material.environment,
          LucideIcons.monitorCog,
          l10n.practiceAddEnvironment,
        ),
      if (practice.offered && practice.usable.isNotEmpty)
        (_Material.scenario, LucideIcons.terminal, l10n.practiceAddScenario),
      if (_jellyfin)
        (_Material.jellyfin, LucideIcons.hardDrive, l10n.studysetWatch),
      if (_dictionary case final dictionary?)
        (
          _Material.dictionary,
          LucideIcons.bookA,
          l10n.studysetFromDictionaryNamed(
            languageNameOf(l10n, dictionary.language),
            languageNameOf(l10n, dictionary.glossLanguage),
          ),
        ),
    ];
    final chosen = await showAdaptiveSheet<_Material>(
      context,
      builder: (sheetContext) => SheetScaffold(
        title: l10n.studysetAddMaterial,
        body: Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 16),
          child: SheetTiles(
            children: [
              for (final (choice, icon, label) in choices)
                SheetTile(
                  icon: icon,
                  label: label,
                  onTap: () => Navigator.of(sheetContext).pop(choice),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen == null || !mounted) {
      return;
    }
    final studysetId = widget.studysetId;
    final tabs = context.read<ContentTabCubit>();
    switch (chosen) {
      case _Material.path:
        final bloc = context.read<PathListBloc>();
        if (await askForNewPath(context) case final content?) {
          tabs.show(StudysetTab.paths);
          bloc.add(PathListEventCreateRequested(content));
        }
      case _Material.cards:
        tabs.show(StudysetTab.flashcards);
        unawaited(context.push(RoutePaths.newCard(studysetId)));
      case _Material.note:
        tabs.show(StudysetTab.notes);
        unawaited(context.push(RoutePaths.newNote(studysetId)));
      case _Material.file:
        await _uploadPdf(context);
      case _Material.environment:
        final practice = PersonDependencies.of(context).practice;
        if (await askForEnvironment(context) case final content?) {
          tabs.show(StudysetTab.practice);
          await practice.createEnvironment(studysetId, content);
        }
      case _Material.scenario:
        final practice = PersonDependencies.of(context).practice;
        if (await askForScenario(
              context,
              environments: context.read<PracticeListCubit>().state.usable,
              studysetId: studysetId,
            )
            case final choice?) {
          tabs.show(StudysetTab.practice);
          await practice.createScenario(
            studysetId,
            choice.environmentId,
            choice.content,
          );
        }
      case _Material.jellyfin:
        unawaited(context.push(RoutePaths.jellyfin(studysetId)));
      case _Material.dictionary:
        tabs.show(StudysetTab.flashcards);
        unawaited(context.push(RoutePaths.dictionary(studysetId)));
    }
  }

  /// Picks a file, a PDF or Markdown, and hands it to the files' bloc,
  /// which says how it went.
  Future<void> _uploadPdf(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<PdfListBloc>();
    final file = await Dependencies.of(context).files.pick(
      label: l10n.pdfFileType,
      extensions: const ['pdf', 'md', 'markdown'],
    );
    if (file != null) {
      bloc.add(
        PdfListEventImportRequested(bytes: file.bytes, fileName: file.name),
      );
    }
  }
}

/// What Add material's sheet adds.
enum _Material() {
  path,
  cards,
  note,
  file,
  environment,
  scenario,
  jellyfin,
  dictionary,
}

/// [child], asking once, as it first shows, what to import into the
/// studyset [studysetId].
class const _ImportOnOpen({
  required final String studysetId,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_ImportOnOpen> createState() => _ImportOnOpenState();
}

class _ImportOnOpenState() extends State<_ImportOnOpen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_importContent(context, widget.studysetId));
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Asks what to import into the studyset [studysetId], and imports it: a
/// learning path from a file in the paths' import format, an Anki deck, or
/// flashcards as text.
Future<void> _importContent(BuildContext context, String studysetId) async {
  final l10n = AppLocalizations.of(context);
  final chosen = await showAdaptiveSheet<_Import>(
    context,
    builder: (sheetContext) => SheetScaffold(
      title: l10n.studysetImportContent,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.route),
            title: Text(l10n.studysetImportPath),
            subtitle: Text(l10n.studysetImportPathHint),
            onTap: () => Navigator.of(sheetContext).pop(_Import.path),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.graduationCap),
            title: Text(l10n.studysetImportAnki),
            subtitle: Text(l10n.studysetImportAnkiHint),
            onTap: () => Navigator.of(sheetContext).pop(_Import.anki),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.fileSpreadsheet),
            title: Text(l10n.studysetImportCards),
            subtitle: Text(l10n.studysetImportCardsHint),
            onTap: () => Navigator.of(sheetContext).pop(_Import.cards),
          ),
        ],
      ),
    ),
  );
  if (!context.mounted) {
    return;
  }
  switch (chosen) {
    case _Import.path:
      await _importPath(context);
    case _Import.anki:
      final tabs = context.read<ContentTabCubit>();
      // Cards that came into this studyset show in its flashcards;
      // subdecks become topics instead.
      switch (await importFromAnki(context, studysetId: studysetId)) {
        case AnkiImportMode.flatten || AnkiImportMode.tagBySubdeck:
          tabs.show(StudysetTab.flashcards);
        case AnkiImportMode.subStudysets || null:
          break;
      }
    case _Import.cards:
      final tabs = context.read<ContentTabCubit>();
      final messenger = ScaffoldMessenger.of(context);
      final count = await importCardsFromText(context, studysetId: studysetId);
      if (count != null) {
        tabs.show(StudysetTab.flashcards);
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.cardTextImported(count))),
        );
      }
    case null:
      break;
  }
}

/// What can be imported into a studyset.
enum _Import() {
  path,
  anki,
  cards,
}

/// Picks files in the paths' import format, one path each, and hands them
/// to the paths' bloc in the order of their names (a chapter's lessons
/// numbered so), which says how it went.
Future<void> _importPath(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final bloc = context.read<PathListBloc>();
  final tabs = context.read<ContentTabCubit>();
  final messenger = ScaffoldMessenger.of(context);
  final picked = await Dependencies.of(context).files
      .pickMany(label: l10n.pathImportFileType, extensions: const ['json']);
  final files = <PathFile>[];
  for (final file in picked..sort((a, b) => a.name.compareTo(b.name))) {
    try {
      files.add((name: file.name, source: utf8.decode(file.bytes)));
    } on FormatException {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            picked.length == 1
                ? l10n.pathImportFailed(l10n.pathImportUnreadable)
                : l10n.pathImportFileFailed(
                    file.name,
                    l10n.pathImportUnreadable,
                  ),
          ),
        ),
      );
      return;
    }
  }
  if (files.isNotEmpty) {
    // The paths show as they come in, below how far the import has come.
    tabs.show(StudysetTab.paths);
    bloc.add(PathListEventImportRequested(files));
  }
}

/// Below expanded windows, at the bottom: Add material and Study, centred.
/// It is as wide as the window less its margins, so that asking, above it,
/// stands at the window's end.
class const _StudyBar({
  required final Studyset studyset,
  required final _AddMaterialOpener addMaterial,
}) extends StatelessWidget {
  static const _margin = 16.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        width: math.max<double>(0, constraints.maxWidth - 2 * _margin),
        child: Center(
          heightFactor: 1,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // A Viewer adds nothing (Halkyon's ADR 0044, D30), and
              // suggests material instead (D44, D48).
              if (studyset.viewOnly) ...[
                _SuggestMaterial(
                  studysetId: studyset.id,
                  controller: addMaterial.menu,
                  builder: (context, open) => Tooltip(
                    message: l10n.studysetSuggestMaterial,
                    child: Material(
                      elevation: 6,
                      color: scheme.secondaryContainer,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: ticked(
                          open,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Icon(
                            LucideIcons.pencilLine,
                            color: scheme.onSecondaryContainer,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ] else ...[
                _AddMaterial(
                  studysetId: studyset.id,
                  opener: addMaterial,
                  builder: (context, open) => Tooltip(
                    message: l10n.studysetAddMaterial,
                    child: Material(
                      elevation: 6,
                      color: scheme.secondaryContainer,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: ticked(
                          open,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Icon(
                            LucideIcons.plus,
                            color: scheme.onSecondaryContainer,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Flexible(
                child: _StudyButton(studyset: studyset, inAppBar: false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Below expanded windows, at the end of the path's line: how many topics
/// the studyset has, opening them in a sheet (where Vaia puts "All
/// topics"); "Topics" without any, to make the first there.
class const _TopicsButton({
  required final int count,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Tooltip(
      message: l10n.studysetOpenTopics,
      child: FilledButton.tonal(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.fromLTRB(12, 0, 8, 0),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.layers, size: 18),
            const SizedBox(width: 8),
            Text(
              count == 0 ? l10n.studysetTopics : l10n.studysetTopicCount(count),
            ),
            const SizedBox(width: 4),
            const Icon(LucideIcons.chevronDown, size: 18),
          ],
        ),
      ),
    );
  }
}

/// What was chosen in the topics' sheet, done once it has closed.
sealed class const _TopicsChoice();

/// Opening a topic, at any depth.
final class const _OpenTopic(final Studyset topic) extends _TopicsChoice;

/// Studying the whole studyset or a topic.
final class const _StudyTopic(final Studyset studyset) extends _TopicsChoice;

/// Adding material to the studyset.
final class const _AddMaterialChoice() extends _TopicsChoice;

/// The studyset's options, as every menu of a studyset has them
/// (`studysetOptions`); deleting it leaves its screen, up to the studyset
/// it sat in.
class const _Options({
  required final Studyset studyset,
  required final List<Studyset> all,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => StudysetOptionsButton(
    studyset: studyset,
    onSelected: (option) => unawaited(
      doStudysetOption(
        context,
        option,
        studyset,
        all: all,
        onImport: () => unawaited(_importContent(context, studyset.id)),
        onDeleted: () => goUpTo(context, studyset.parentId, all),
      ),
    ),
  );
}
