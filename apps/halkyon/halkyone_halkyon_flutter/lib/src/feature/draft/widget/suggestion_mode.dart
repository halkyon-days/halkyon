import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/draft_files.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/draft_reviews.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/suggested_gateways.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft_review.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/app/app_router.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/bloc/draft_review_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/draft_changes.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/suggestion_walks.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/widget/pdf_reader_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What the studyset's screens below know of the suggestion they show
/// (Halkyon's ADR 0065, D17): its [review] and where it stands ([state]),
/// how to show one of its items ([onOpen]) and to open a topic within the
/// mode ([onOpenTopic]) and to go through the items of a kind in one
/// studyset's list ([onWalk]), where they would otherwise leave for the
/// library's screens, on which the suggestion isn't.
class const SuggestionMode({
  required final DraftReview review,
  required final DraftReviewState state,
  required final ValueChanged<DraftKey> onOpen,
  required final ValueChanged<String> onOpenTopic,
  required final void Function(DraftItemKind kind, String studysetId) onWalk,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// The suggestion mode above [context], if any.
  static SuggestionMode? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SuggestionMode>();

  /// The suggestion's entry for the item [id] of [kind], if it has one.
  DraftEntry? entryOf(DraftItemKind kind, String id) =>
      review[DraftKey(kind, id)];

  @override
  bool updateShouldNotify(SuggestionMode oldWidget) =>
      state != oldWidget.state || review != oldWidget.review;
}

/// The colours of what a suggestion does, apart from the studyset's own,
/// each paired with a word and an icon where shown.
({Color added, Color changed, Color removed, Color glow}) suggestionColours(
  BuildContext context,
) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return (
    added: dark ? const Color(0xFF66BB6A) : const Color(0xFF2E7D32),
    changed: dark ? const Color(0xFFFFB74D) : const Color(0xFFB26A00),
    removed: Theme.of(context).colorScheme.error,
    glow: dark ? const Color(0xFFB39DDB) : const Color(0xFF7E57C2),
  );
}

/// [child], the item [id] of [kind] in a studyset's lists, marked as the
/// suggestion above it adds, changes or removes it: tinted, an edge at its
/// start, and a line below it with the word, what is inside it that changes
/// (a topic's) and its tick, so the item itself keeps its whole width.
/// Unmarked outside suggestion mode, and where the suggestion leaves it and
/// what it holds as they are. What shows inside it ([below]: an unfolded
/// topic's topics) is framed with it.
class const SuggestionMarked({
  required final DraftItemKind kind,
  required final String id,
  required final Widget child,

  /// Whether [child] has no room of its own around it, as a list's tile
  /// has: the frame then stands where the tile would, the tile inset in it.
  final bool inset = false,
  final List<Widget> below = const [],
  super.key,
}) extends StatelessWidget {
  Widget get _unmarked => below.isEmpty
      ? child
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [child, ...below],
        );

  @override
  Widget build(BuildContext context) {
    final mode = SuggestionMode.maybeOf(context);
    final entry = mode?.entryOf(kind, id);
    if (mode == null || entry == null) {
      return _unmarked;
    }
    final l10n = AppLocalizations.of(context);
    final colours = suggestionColours(context);
    final review = mode.review;
    final inside = review.descendantsOf(entry.key);
    int count(DraftMark mark) =>
        inside.where((item) => item.mark == mark).length;
    final counts = [
      (count(DraftMark.added), colours.added, LucideIcons.plus),
      (count(DraftMark.changed), colours.changed, LucideIcons.pencil),
      (count(DraftMark.removed), colours.removed, LucideIcons.minus),
    ].where((count) => count.$1 > 0).toList();
    final (Color? colour, IconData? icon, String? word) = switch (entry.mark) {
      DraftMark.added => (colours.added, LucideIcons.plus, l10n.draftNew),
      DraftMark.changed => (
        colours.changed,
        LucideIcons.pencil,
        l10n.draftChanged,
      ),
      DraftMark.removed => (
        colours.removed,
        LucideIcons.minus,
        l10n.draftRemoved,
      ),
      DraftMark.existing => (null, null, null),
    };
    if (colour == null && counts.isEmpty) {
      return _unmarked;
    }
    final takeable = entry.takeable || inside.any((item) => item.takeable);
    final tick = review.tickOf(mode.state.ticked, entry.key);
    final theme = Theme.of(context);
    final small = theme.textTheme.labelMedium;
    final edge = colour ?? theme.colorScheme.outline;
    final radius = BorderRadius.circular(16);
    final within = [
      if (counts.isNotEmpty) ...[
        if (count(DraftMark.added) case final added when added > 0)
          l10n.suggestionNewCount(added),
        if (count(DraftMark.changed) case final changed when changed > 0)
          l10n.suggestionChangedCount(changed),
        if (count(DraftMark.removed) case final removed when removed > 0)
          l10n.suggestionRemovedCount(removed),
      ],
    ].join(' · ');
    // A rounded frame in the change's colour around the item and its line,
    // as a share new to the person stands out in the library; a Material,
    // so the tiles inside paint their ink on it.
    return Padding(
      padding: inset
          ? const EdgeInsets.symmetric(vertical: 2)
          : const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      child: Material(
        color: (colour ?? edge).withValues(alpha: 0.07),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: edge.withValues(alpha: colour == null ? 0.5 : 0.9),
            width: 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: inset
                  ? const EdgeInsets.fromLTRB(6, 6, 6, 2)
                  : EdgeInsets.zero,
              child: Opacity(
                opacity: entry.mark == DraftMark.removed ? 0.45 : 1,
                child: child,
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 6, 4),
              child: Row(
                children: [
                  if (word != null) SuggestionMarkPill(mark: entry.mark),
                  if (entry.changedSince) ...[
                    const SizedBox(width: 8),
                    Flexible(
                      child: CutText(
                        l10n.draftChangedSince,
                        maxLines: 1,
                        style: small?.copyWith(color: colours.removed),
                      ),
                    ),
                  ],
                  if (counts.isNotEmpty) ...[
                    if (word != null) const SizedBox(width: 12),
                    Tooltip(
                      message: within,
                      child: Semantics(
                        label: within,
                        excludeSemantics: true,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final (number, tone, sign) in counts)
                              _Count(number: number, colour: tone, icon: sign),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (mode.state.decidable && takeable)
                    Checkbox(
                      tristate: true,
                      value: tick,
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onChanged: (_) => context.read<DraftReviewCubit>().tick([
                        entry.key,
                      ], on: tick != true),
                    )
                  else
                    const SizedBox(height: 32),
                ],
              ),
            ),
            if (below.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: below,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// What reads on [colour]: black or white, whichever stands out more.
Color _onColour(Color colour) =>
    colour.computeLuminance() > 0.4 ? Colors.black : Colors.white;

/// How many of a kind of change a topic holds: its sign and number in its
/// colour, on a faint pill of it.
class const _Count({
  required final int number,
  required final Color colour,
  required final IconData icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsetsDirectional.only(end: 4),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(
      color: colour.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: colour),
        const SizedBox(width: 2),
        Text(
          '$number',
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: colour),
        ),
      ],
    ),
  );
}

/// The draft [threadId] within the shared studyset [studysetId] shown in the
/// studyset's own screen, as accepting it would leave it (D17): over the
/// tabs, glowing at the window's edges, with the suggestion's bar in place
/// of the navigation; Close is the way out.
class const SuggestionScreen({
  required final String studysetId,
  required final String threadId,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final person = PersonDependencies.of(context);
    final feedback = person.feedback;
    return BlocProvider(
      create: (context) => DraftReviewCubit(
        feedback,
        DraftReviews(
          feedback: feedback,
          studysets: person.studysets,
          cards: person.cards,
          notes: person.notes,
          paths: person.paths,
          pdfs: person.pdfSources,
          assets: person.assets,
        ),
        studysetId: studysetId,
        threadId: threadId,
      )..load(),
      child: const _Suggestion(),
    );
  }
}

class const _Suggestion() extends StatefulWidget {
  @override
  State<_Suggestion> createState() => _SuggestionState();
}

class _SuggestionState() extends State<_Suggestion> {
  final _pages = GlobalKey<NavigatorState>();

  /// Whether a page lies over the studyset within the mode, which the bar's
  /// back button then leads back from; Close otherwise.
  late final _depth = _PageDepth();

  /// The person's dependencies as the suggestion would leave them, made for
  /// [_madeFor].
  PersonDependencies? _suggested;
  DraftReview? _madeFor;

  /// The topic shown on top, the studyset itself at first.
  String? _topic;

  PersonDependencies _dependenciesFor(DraftReview review) {
    if (_madeFor != review) {
      final old = _suggested;
      unawaited(old?.dispose());
      final person = PersonDependencies.of(context);
      final thread = _cubit.state.thread;
      _suggested = person.suggesting(
        SuggestedLayer.of(review.pack),
        files: thread == null
            ? null
            : DraftFiles.of(
                review.pack,
                // there, as the screen shows nothing without it
                (id) => person.feedback.draftFileOf(thread, id),
              ),
      );
      _madeFor = review;
    }
    return _suggested!;
  }

  @override
  void dispose() {
    _depth.dispose();
    unawaited(_suggested?.dispose());
    super.dispose();
  }

  DraftReviewCubit get _cubit => context.read<DraftReviewCubit>();

  void _close() => Navigator.of(context).maybePop();

  /// Opens the topic [id] within the mode, over the one shown.
  void _openTopic(String id) {
    _topic = id;
    _pages.currentState?.push(_topicPage(id));
  }

  /// The topic page of [id], within the mode.
  Route<void> _topicPage(String id) => MaterialPageRoute(
    builder: (context) => inStudyset(
      context,
      id,
      (studyset, all) => StudysetScreen(studyset: studyset, all: all),
    ),
  );

  /// Shows the item [key]: a topic opens; anything else shows as it would
  /// be, beside what is there now where it changes.
  void _open(DraftKey key) {
    final review = _cubit.state.review;
    final entry = review?[key];
    if (review == null || entry == null) {
      return;
    }
    _cubit.select(key);
    if (key.kind == DraftItemKind.studyset) {
      if (key.id != _topic) {
        _openTopic(key.id);
      }
      return;
    }
    if (_walk(review, key)) {
      return;
    }
    unawaited(
      showAdaptiveSheet<void>(
        context,
        builder: (sheetContext) => SheetScaffold(
          title: entry.title,
          body: DraftItemPreview(entry: entry, review: review),
        ),
      ),
    );
  }

  /// The topic [key] sits in, the studyset itself at the top.
  static String? _topicOf(DraftReview review, DraftKey key) {
    var at = review[key]?.parent;
    while (at != null && at.kind != DraftItemKind.studyset) {
      at = review[at]?.parent;
    }
    return at?.id;
  }

  /// Goes through the suggestion's flashcards one at a time, from [start]
  /// where given.
  void _walkCards([DraftKey? start]) =>
      _push((context) => SuggestedCardsWalk(start: start));

  /// Goes through the suggestion's notes one at a time, from [start] where
  /// given.
  void _walkNotes([DraftKey? start]) =>
      _push((context) => SuggestedNotesWalk(start: start));

  /// Opens the path [pathId] to be worked through as a learner would.
  void _runPath(DraftReview review, String pathId) {
    final entry = review[DraftKey(DraftItemKind.path, pathId)];
    final studysetId = entry?.parent?.id ?? review.studysetId;
    _push(
      (context) => SuggestedPathRun(studysetId: studysetId, pathId: pathId),
    );
  }

  /// Opens the file [pdfId] in the reader, read-only, under what the
  /// suggestion does to it and its tick.
  void _readFile(String pdfId) => _push(
    (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: SuggestedItemMark(
              at: DraftKey(DraftItemKind.pdf, pdfId),
            ),
          ),
        ),
        Expanded(child: PdfReaderScreen(pdfId: pdfId)),
      ],
    ),
  );

  void _push(WidgetBuilder builder) =>
      _pages.currentState?.push(MaterialPageRoute<void>(builder: builder));

  /// Shows [key] in its walk, where its kind has one (D17): a card or a
  /// note the suggestion changes in theirs, a path, or a step in its path;
  /// whether it did.
  bool _walk(DraftReview review, DraftKey key) {
    final entry = review[key];
    switch (key.kind) {
      case DraftItemKind.card when entry?.mark != DraftMark.existing:
        _walkCards(key);
      case DraftItemKind.note when entry?.mark != DraftMark.existing:
        _walkNotes(key);
      case DraftItemKind.path:
        _runPath(review, key.id);
      case DraftItemKind.step:
        if (entry?.parent case final path?) {
          _runPath(review, path.id);
        } else {
          return false;
        }
      case DraftItemKind.pdf when entry?.mark != DraftMark.removed:
        _readFile(key.id);
      case _:
        return false;
    }
    return true;
  }

  /// The changes as a tree, each picked shown where it is.
  void _showChanges(DraftReviewState state) {
    final cubit = _cubit;
    unawaited(
      showAdaptiveSheet<void>(
        context,
        builder: (sheetContext) => BlocProvider.value(
          value: cubit,
          child: SheetScaffold(
            title: AppLocalizations.of(context).suggestionChanges,
            body: SizedBox(
              height: MediaQuery.sizeOf(sheetContext).height * 0.6,
              child: BlocBuilder<DraftReviewCubit, DraftReviewState>(
                builder: (context, state) {
                  final cards = suggestedCardsOf(state.review!).length;
                  final notes = suggestedNotesOf(state.review!).length;
                  void walk(void Function() start) {
                    Navigator.of(sheetContext).pop();
                    _pages.currentState?.popUntil((route) => route.isFirst);
                    start();
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (cards > 0 || notes > 0)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (cards > 0)
                                FilledButton.tonalIcon(
                                  icon: const Icon(
                                    LucideIcons.layers,
                                    size: 18,
                                  ),
                                  label: Text(
                                    AppLocalizations.of(
                                      context,
                                    ).suggestionGoThroughCards(cards),
                                  ),
                                  onPressed: () => walk(_walkCards),
                                ),
                              if (notes > 0)
                                FilledButton.tonalIcon(
                                  icon: const Icon(
                                    LucideIcons.notebookPen,
                                    size: 18,
                                  ),
                                  label: Text(
                                    AppLocalizations.of(
                                      context,
                                    ).suggestionGoThroughNotes(notes),
                                  ),
                                  onPressed: () => walk(_walkNotes),
                                ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: DraftChangesTree(
                          review: state.review!,
                          state: state,
                          onPick: (key) {
                            Navigator.of(sheetContext).pop();
                            _jumpTo(key);
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _jumpTo(DraftKey key) {
    final review = _cubit.state.review;
    if (review == null) {
      return;
    }
    _pages.currentState?.popUntil((route) => route.isFirst);
    _topic = review.studysetId;
    if (_walk(review, key)) {
      return;
    }
    final topic = key.kind == DraftItemKind.studyset
        ? key.id
        : _topicOf(review, key);
    _topic = review.studysetId;
    if (topic != null && topic != review.studysetId) {
      _openTopic(topic);
    }
    if (key.kind != DraftItemKind.studyset) {
      _open(key);
    } else {
      _cubit.select(key);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<DraftReviewCubit, DraftReviewState>(
      listenWhen: (before, now) =>
          before.sequence != now.sequence || before.status != now.status,
      listener: (context, state) {
        final messenger = ScaffoldMessenger.of(context);
        switch (state.status) {
          case DraftReviewStatus.accepted:
            messenger.showSnackBar(
              SnackBar(content: Text(l10n.draftAccepted(state.taken))),
            );
            _close();
            return;
          case DraftReviewStatus.declined:
            messenger.showSnackBar(
              SnackBar(content: Text(l10n.draftDeclined)),
            );
            _close();
            return;
          case _:
            break;
        }
        if (state.outcome case final outcome?) {
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(switch (outcome) {
                  DraftReviewOutcome.cancelled => l10n.draftCancelled,
                  DraftReviewOutcome.notTaken => l10n.draftNotTaken,
                  DraftReviewOutcome.failed => l10n.draftFailed,
                }),
              ),
            );
        }
      },
      builder: (context, state) {
        final review = state.review;
        final accepting = state.status == DraftReviewStatus.accepting;
        final body = switch (state.status) {
          DraftReviewStatus.loading => const Center(
            child: AppLoadingIndicator(),
          ),
          DraftReviewStatus.gone => Center(child: Text(l10n.draftGoneThread)),
          DraftReviewStatus.unreadable => Center(
            child: Text(l10n.draftUnreadable),
          ),
          _ when review == null => const SizedBox.shrink(),
          _ => PersonScopeOverride(
            dependencies: _dependenciesFor(review),
            child: SuggestionMode(
              review: review,
              state: state,
              onOpen: _open,
              onOpenTopic: _openTopic,
              onWalk: (kind, studysetId) => switch (kind) {
                DraftItemKind.card => _push(
                  (context) => SuggestedCardsWalk(within: studysetId),
                ),
                DraftItemKind.note => _push(
                  (context) => SuggestedNotesWalk(within: studysetId),
                ),
                _ => null,
              },
              child: NavigatorPopHandler(
                onPopWithResult: (_) => _pages.currentState?.maybePop(),
                child: Navigator(
                  key: _pages,
                  observers: [_depth],
                  onGenerateInitialRoutes: (navigator, _) {
                    _topic = review.studysetId;
                    return [_topicPage(review.studysetId)];
                  },
                ),
              ),
            ),
          ),
        };
        return PopScope(
          canPop: !accepting,
          child: Scaffold(
            body: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ValueListenableBuilder(
                      valueListenable: _depth.over,
                      builder: (context, over, _) => _Bar(
                        state: state,
                        onClose: _close,
                        onBack: over
                            ? () => _pages.currentState?.maybePop()
                            : null,
                        onChanges: review == null
                            ? null
                            : () => _showChanges(state),
                        onDecline: _cubit.decline,
                        onAccept: () =>
                            _cubit.accept(body: l10n.draftAcceptedReply),
                      ),
                    ),
                    Expanded(child: body),
                  ],
                ),
                const Positioned.fill(child: IgnorePointer(child: _Glow())),
                if (accepting)
                  DraftAccepting(
                    progress: state.progress,
                    onCancel: _cubit.cancel,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// What a suggestion does to an item, as a filled pill in its colour: an
/// icon and a word, never the colour alone; nothing for an item it leaves.
class const SuggestionMarkPill({required final DraftMark mark, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colours = suggestionColours(context);
    final (Color colour, IconData icon, String word) = switch (mark) {
      DraftMark.added => (colours.added, LucideIcons.plus, l10n.draftNew),
      DraftMark.changed => (
        colours.changed,
        LucideIcons.pencil,
        l10n.draftChanged,
      ),
      DraftMark.removed => (
        colours.removed,
        LucideIcons.minus,
        l10n.draftRemoved,
      ),
      DraftMark.existing => (Colors.transparent, LucideIcons.dot, ''),
    };
    if (mark == DraftMark.existing) {
      return const SizedBox.shrink();
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: ShapeDecoration(color: colour, shape: const StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: _onColour(colour)),
          const SizedBox(width: 4),
          Text(
            word,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: _onColour(colour),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// The suggestion's bar, in place of the navigation: Close, who suggested
/// it and how many changes, Changes, Decline and Accept.
class const _Bar({
  required final DraftReviewState state,
  required final VoidCallback onClose,

  /// Back from a page over the studyset, where one is: the button leads
  /// back then, as it does, rather than look like Close.
  required final VoidCallback? onBack,
  required final VoidCallback? onChanges,
  required final VoidCallback onDecline,
  required final VoidCallback onAccept,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final review = state.review;
    final changes =
        review?.entries
            .where((entry) => entry.mark != DraftMark.existing)
            .length ??
        0;
    final wide = context.windowSize.isAtLeastMedium;
    final title = [
      if (state.thread case final thread?)
        l10n.suggestionBy(thread.writer.name),
      if (review != null) l10n.suggestionCount(changes),
    ];
    return Material(
      color: theme.colorScheme.surfaceContainer,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              IconButton(
                tooltip: onBack == null
                    ? l10n.suggestionClose
                    : MaterialLocalizations.of(context).backButtonTooltip,
                icon: Icon(
                  onBack == null ? LucideIcons.x : LucideIcons.arrowLeft,
                ),
                onPressed: state.status == DraftReviewStatus.accepting
                    ? null
                    : onBack ?? onClose,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (title.isNotEmpty)
                      CutText(
                        title.first,
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                      ),
                    if (title.length > 1)
                      Text(
                        title.last,
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                      ),
                  ],
                ),
              ),
              if (onChanges != null && wide)
                TextButton.icon(
                  icon: const Icon(LucideIcons.listTree, size: 18),
                  label: Text(l10n.suggestionChanges),
                  onPressed: onChanges,
                )
              else if (onChanges != null)
                IconButton(
                  tooltip: l10n.suggestionChanges,
                  icon: const Icon(LucideIcons.listTree),
                  onPressed: onChanges,
                ),
              if (state.decidable) ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: onDecline,
                  child: Text(l10n.feedbackDecline),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  icon: const Icon(LucideIcons.check, size: 18),
                  label: Text(l10n.draftAcceptCount(state.ticked.length)),
                  onPressed: state.ticked.isEmpty ? null : onAccept,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A glow at the window's edges while a suggestion is shown, breathing
/// slowly; still where animations are off.
class const _Glow() extends StatefulWidget {
  @override
  State<_Glow> createState() => _GlowState();
}

class _GlowState() extends State<_Glow> with SingleTickerProviderStateMixin {
  late final _breath = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _breath
        ..stop()
        ..value = 1;
    } else if (!_breath.isAnimating) {
      _breath.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colour = suggestionColours(context).glow;
    return AnimatedBuilder(
      animation: _breath,
      builder: (context, _) => CustomPaint(
        painter: _GlowPainter(colour, 0.45 + 0.35 * _breath.value),
      ),
    );
  }
}

class _GlowPainter(final Color _colour, final double _strength)
    extends CustomPainter {
  static const _depth = 28.0;

  @override
  void paint(Canvas canvas, Size size) {
    final depth = math.min(_depth, size.shortestSide / 4);
    final strong = _colour.withValues(alpha: _strength);
    final none = _colour.withValues(alpha: 0);
    void edge(Rect rect, Alignment from, Alignment to) => canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: from,
          end: to,
          colors: [strong, none],
        ).createShader(rect),
    );
    edge(
      Rect.fromLTWH(0, 0, size.width, depth),
      Alignment.topCenter,
      Alignment.bottomCenter,
    );
    edge(
      Rect.fromLTWH(0, size.height - depth, size.width, depth),
      Alignment.bottomCenter,
      Alignment.topCenter,
    );
    edge(
      Rect.fromLTWH(0, 0, depth, size.height),
      Alignment.centerLeft,
      Alignment.centerRight,
    );
    edge(
      Rect.fromLTWH(size.width - depth, 0, depth, size.height),
      Alignment.centerRight,
      Alignment.centerLeft,
    );
  }

  @override
  bool shouldRepaint(_GlowPainter oldDelegate) =>
      oldDelegate._colour != _colour || oldDelegate._strength != _strength;
}

/// How many pages the mode's navigator holds, told as whether one lies over
/// the first ([over]).
class _PageDepth() extends NavigatorObserver {
  final over = ValueNotifier(false);
  var _pages = 0;
  var _disposed = false;

  void _count(int by) {
    _pages += by;
    // Told while the navigator builds: the bar follows after it.
    scheduleMicrotask(() {
      if (!_disposed) {
        over.value = _pages > 1;
      }
    });
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _count(1);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _count(-1);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _count(-1);

  void dispose() {
    _disposed = true;
    over.dispose();
  }
}
