import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/content_changes.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft_review.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/model/card_browser.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_browser_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/bloc/draft_review_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/content_changes_view.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/draft_changes.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/suggestion_mode.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/bloc/path_runner_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/path_runner_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Card;

/// The flashcards [review] adds, changes or removes, in the order of the
/// studyset's tree, wherever they are (Halkyon's ADR 0065, D17).
List<DraftEntry> suggestedCardsOf(DraftReview review, {String? within}) =>
    _suggested(review, DraftItemKind.card, within);

/// The items of [kind] the suggestion adds, changes or removes, in tree
/// order; with [within], only those of that studyset itself, as its list
/// shows them, not those of its topics.
List<DraftEntry> _suggested(
  DraftReview review,
  DraftItemKind kind,
  String? within,
) => [
  for (final entry in review.entries)
    if (entry.key.kind == kind &&
        entry.mark != DraftMark.existing &&
        (within == null || (entry.parent?.id ?? review.studysetId) == within))
      entry,
];

/// The titles of the topics [key] is in, from the shared studyset down.
List<String> suggestionPathOf(DraftReview review, DraftKey key) {
  final titles = <String>[];
  var at = review[key]?.parent;
  while (at != null) {
    final entry = review[at];
    if (entry == null) {
      break;
    }
    titles.insert(0, entry.title);
    at = entry.parent;
  }
  return titles;
}

/// The suggestion's flashcards one at a time, in the card browser's detail
/// view (Halkyon's ADR 0065, D17): every one it adds, changes or removes,
/// starting at [start] where given; above each, where it is in the tree,
/// what the suggestion does to it, a changed one's *Proposed / Now* and
/// its tick; a removed one faded. ← and → go through them.
class const SuggestedCardsWalk({
  final DraftKey? start,

  /// Only the cards of this studyset itself, where given.
  final String? within,
  super.key,
}) extends StatefulWidget {
  @override
  State<SuggestedCardsWalk> createState() => _SuggestedCardsWalkState();
}

class _SuggestedCardsWalkState() extends State<SuggestedCardsWalk> {
  late String? _current = widget.start?.id;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final mode = SuggestionMode.maybeOf(context)!;
    final review = mode.review;
    final entries = suggestedCardsOf(review, within: widget.within);
    final byId = {for (final entry in entries) entry.key.id: entry};
    final cards = <BrowsedCard>[
      for (final entry in entries)
        (
          card: Card(
            id: entry.key.id,
            position: '',
            content: _shownOf(entry)! as CardContent,
            heads: const {},
          ),
          studysetId: entry.parent?.id ?? review.studysetId,
          tags: const <Tag>[],
          schedule: null,
        ),
    ];
    final index = switch (entries.indexWhere(
      (entry) => entry.key.id == _current,
    )) {
      < 0 => 0,
      final found => found,
    };
    void go(int by) {
      final next = index + by;
      if (next >= 0 && next < entries.length) {
        setState(() => _current = entries[next].key.id);
      }
    }

    final colours = suggestionColours(context);
    Color colourOf(DraftMark mark) => switch (mark) {
      DraftMark.added => colours.added,
      DraftMark.changed => colours.changed,
      DraftMark.removed => colours.removed,
      DraftMark.existing => Colors.transparent,
    };
    return Scaffold(
      appBar: AppBar(
        // Back is the suggestion's bar's.
        automaticallyImplyLeading: false,
        title: Text(l10n.suggestionCardsTitle),
        actions: [
          if (entries.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 16),
              child: Center(
                child: Text(
                  l10n.suggestionPosition(index + 1, entries.length),
                ),
              ),
            ),
        ],
      ),
      body: entries.isEmpty
          ? const SizedBox.shrink()
          : CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                    go(-1),
                const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                    go(1),
              },
              child: Focus(
                autofocus: true,
                child: CardDetailView(
                  cards: cards,
                  current: entries[index].key.id,
                  onCurrent: (id) => setState(() => _current = id),
                  onOpen: (_) {},
                  above: (card) => _Above(
                    entry: byId[card.card.id],
                    at: byId[card.card.id]!.key,
                    review: review,
                    state: mode.state,
                  ),
                  tile: (card, tile) => _Edged(
                    colour: colourOf(byId[card.card.id]!.mark),
                    child: tile,
                  ),
                  preview: (card, preview) {
                    final entry = byId[card.card.id]!;
                    // A changed card with what it changes marked (D17).
                    if (_changesOf(entry) case (
                      :final CardContent now,
                      :final CardContent proposed,
                    )) {
                      return SuggestionMarksScope(
                        child: CardPreview(
                          card: Card(
                            id: card.card.id,
                            position: '',
                            content: markedCard(now: now, proposed: proposed),
                            heads: const {},
                          ),
                          halves: true,
                        ),
                      );
                    }
                    return Opacity(
                      opacity: entry.mark == DraftMark.removed ? 0.45 : 1,
                      child: preview,
                    );
                  },
                ),
              ),
            ),
    );
  }
}

/// What shows above an item of a walk ([at]): the topics it is in, what
/// the suggestion does to it ([entry]; none for a step it leaves, said
/// *Unchanged*), [kind] where given (a step's), and its tick.
class const _Above({
  required final DraftEntry? entry,
  required final DraftKey at,
  required final DraftReview review,
  required final DraftReviewState state,
  final Widget? kind,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final entry = this.entry;
    final tick = review.tickOf(state.ticked, at);
    final muted = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CutText(
            suggestionPathOf(review, at).join(' › '),
            maxLines: 1,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ?kind,
              if (entry == null || entry.mark == DraftMark.existing)
                Text(l10n.draftUnchanged, style: muted)
              else
                SuggestionMarkPill(mark: entry.mark),
              if (entry != null && entry.changedSince)
                Text(
                  l10n.draftChangedSince,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              if (state.decidable && entry != null && entry.takeable)
                Checkbox(
                  tristate: true,
                  value: tick,
                  onChanged: (_) => context.read<DraftReviewCubit>().tick([
                    at,
                  ], on: tick != true),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// [child] with an edge at its start in [colour], what the suggestion does
/// to it.
class const _Edged({required final Color colour, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: 4,
          margin: const EdgeInsetsDirectional.only(end: 6),
          decoration: BoxDecoration(
            color: colour,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Expanded(child: child),
      ],
    ),
  );
}

/// The content [entry] shows: as it is now for an item the suggestion
/// removes, else as proposed.
Object? _shownOf(DraftEntry entry) =>
    (entry.mark == DraftMark.removed ? entry.current : entry.proposed) ??
    entry.current ??
    entry.proposed;

/// What [entry] changes, as it is now and as proposed; none for an item
/// the suggestion adds, removes or leaves.
({Object now, Object proposed})? _changesOf(DraftEntry? entry) =>
    switch (entry) {
      DraftEntry(
        mark: DraftMark.changed,
        current: final Object now,
        :final Object proposed,
      ) =>
        (now: now, proposed: proposed),
      _ => null,
    };

/// [proposed], a card, with what it changes in [now] on its sides and
/// hints marked.
CardContent markedCard({
  required CardContent now,
  required CardContent proposed,
}) {
  RichContent marked(RichContent now, RichContent proposed) =>
      markChanges(now: now, proposed: proposed);
  return proposed.copyWith(
    front: marked(now.front, proposed.front),
    back: marked(now.back, proposed.back),
    hints: [
      for (var i = 0; i < proposed.hints.length; i++)
        marked(
          i < now.hints.length ? now.hints[i] : RichContent.empty(),
          proposed.hints[i],
        ),
    ],
  );
}

/// The notes [review] adds, changes or removes, in the order of the tree.
List<DraftEntry> suggestedNotesOf(DraftReview review, {String? within}) =>
    _suggested(review, DraftItemKind.note, within);

/// The suggestion's notes one at a time, as they read (Halkyon's ADR 0065,
/// D17): every one it adds, changes or removes, from [start] where given,
/// each with where it is, what the suggestion does to it, a changed one's
/// *Proposed / Now* and its tick; a removed one faded.
class const SuggestedNotesWalk({
  final DraftKey? start,

  /// Only the notes of this studyset itself, where given.
  final String? within,
  super.key,
}) extends StatefulWidget {
  @override
  State<SuggestedNotesWalk> createState() => _SuggestedNotesWalkState();
}

class _SuggestedNotesWalkState() extends State<SuggestedNotesWalk> {
  late String? _current = widget.start?.id;

  @override
  Widget build(BuildContext context) {
    final mode = SuggestionMode.maybeOf(context)!;
    final review = mode.review;
    final entries = suggestedNotesOf(review, within: widget.within);
    final index = switch (entries.indexWhere(
      (entry) => entry.key.id == _current,
    )) {
      < 0 => 0,
      final found => found,
    };
    return _OneByOne(
      title: AppLocalizations.of(context).suggestionNotesTitle,
      count: entries.length,
      index: index,
      onIndex: (to) => setState(() => _current = entries[to].key.id),
      marks: [for (final entry in entries) entry.mark],
      page: (i) {
        final entry = entries[i];
        return (
          above: _Above(
            entry: entry,
            at: entry.key,
            review: review,
            state: mode.state,
          ),
          content: _shownOf(entry),
          changes: _changesOf(entry),
          removed: entry.mark == DraftMark.removed,
        );
      },
    );
  }
}

/// A learning path as the suggestion would leave it, worked through as a
/// learner works through it (Halkyon's ADR 0065, D17): Halkyon's own path
/// view, Steps or Scroll as the person's settings have it, its answers
/// kept in memory alone; above it what the suggestion does to the path
/// itself, its title and description marked where it changes them, and
/// its tick; each step says what it does to that step
/// ([SuggestedStepMark]), a removed one in its place, faded.
class const SuggestedPathRun({
  required final String studysetId,
  required final String pathId,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final mode = SuggestionMode.maybeOf(context)!;
    final review = mode.review;
    final key = DraftKey(DraftItemKind.path, pathId);
    final entry = review[key];
    final person = PersonDependencies.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Above(
                  entry: entry,
                  at: key,
                  review: review,
                  state: mode.state,
                  kind: Text(l10n.suggestionPathItself),
                ),
                if (_changesOf(entry) case (:final now, :final proposed))
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 200),
                    child: SingleChildScrollView(
                      child: ChangesView(now: now, proposed: proposed),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: BlocProvider(
            create: (context) => PathRunnerBloc(
              person.paths,
              person.pathProgress,
              person.settings,
              studysetId,
              pathId,
            )..add(const PathRunnerEventStarted()),
            child: PathRunnerScreen(studysetId: studysetId, pathId: pathId),
          ),
        ),
      ],
    );
  }
}

/// Above an item shown in a suggestion ([at]), what the suggestion does to
/// it and its tick (Halkyon's ADR 0065, D17); nothing outside suggestion
/// mode.
class const SuggestedItemMark({required final DraftKey at, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final mode = SuggestionMode.maybeOf(context);
    if (mode == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _Above(
        entry: mode.review[at],
        at: at,
        review: mode.review,
        state: mode.state,
      ),
    );
  }
}

/// Above a step of a path worked through in a suggestion, what the
/// suggestion does to it and its tick; nothing outside suggestion mode.
class const SuggestedStepMark({required final String stepId, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      SuggestedItemMark(at: DraftKey(DraftItemKind.step, stepId));
}

/// What a suggestion changes in the step [stepId], as it is now and as
/// proposed; none outside suggestion mode, or where it doesn't change it.
({StepContent now, StepContent proposed})? suggestedStepChangesOf(
  BuildContext context,
  String stepId,
) => switch (_changesOf(
  SuggestionMode.maybeOf(
    context,
  )?.review[DraftKey(DraftItemKind.step, stepId)],
)) {
  (:final StepContent now, :final StepContent proposed) => (
    now: now,
    proposed: proposed,
  ),
  _ => null,
};

/// Whether a suggestion removes the step [stepId]: shown faded in its
/// place.
bool suggestionRemovesStep(BuildContext context, String stepId) =>
    SuggestionMode.maybeOf(
      context,
    )?.review[DraftKey(DraftItemKind.step, stepId)]?.mark ==
    DraftMark.removed;

/// One item at a time, [index] of [count], titled [title]: above it a row
/// of marks, one an item, each in the colour of what the suggestion does
/// to it ([marks]), tapped to go there; the item's [page] in the middle,
/// read as its screen reads it; ‹ and › below, and ← and →.
class const _OneByOne({
  required final String title,
  required final int count,
  required final int index,
  required final ValueChanged<int> onIndex,
  required final List<DraftMark> marks,
  required final ({
    Widget above,
    Object? content,
    ({Object now, Object proposed})? changes,
    bool removed,
  })
  Function(int index)
  page,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colours = suggestionColours(context);
    void go(int by) {
      final next = index + by;
      if (next >= 0 && next < count) {
        onIndex(next);
      }
    }

    final shown = count == 0 ? null : page(index);
    return Scaffold(
      appBar: AppBar(
        // Back is the suggestion's bar's.
        automaticallyImplyLeading: false,
        title: Text(title),
        actions: [
          if (count > 0)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 16),
              child: Center(
                child: Text(l10n.suggestionPosition(index + 1, count)),
              ),
            ),
        ],
      ),
      body: shown == null
          ? const SizedBox.shrink()
          : CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                    go(-1),
                const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                    go(1),
              },
              child: Focus(
                autofocus: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (count > 1)
                      SizedBox(
                        height: 28,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: count,
                          separatorBuilder: (context, _) =>
                              const SizedBox(width: 4),
                          itemBuilder: (context, i) => Semantics(
                            button: true,
                            selected: i == index,
                            label: l10n.suggestionPosition(i + 1, count),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(4),
                              onTap: () => onIndex(i),
                              child: Center(
                                child: Container(
                                  width: 20,
                                  height: i == index ? 14 : 8,
                                  decoration: BoxDecoration(
                                    color: switch (marks[i]) {
                                      DraftMark.added => colours.added,
                                      DraftMark.changed => colours.changed,
                                      DraftMark.removed => colours.removed,
                                      DraftMark.existing =>
                                        theme.colorScheme.outlineVariant,
                                    },
                                    borderRadius: BorderRadius.circular(4),
                                    border: i == index
                                        ? Border.all(
                                            color: theme.colorScheme.onSurface,
                                            width: 1.5,
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    Expanded(
                      child: SingleChildScrollView(
                        key: ValueKey(index),
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: readableContentMaxWidth,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                shown.above,
                                if (shown.changes case (
                                  :final now,
                                  :final proposed,
                                ))
                                  ChangesView(now: now, proposed: proposed)
                                else if (shown.content case final content?)
                                  Opacity(
                                    opacity: shown.removed ? 0.45 : 1,
                                    child: DraftContentView(content),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            FilledButton.tonalIcon(
                              icon: const Icon(LucideIcons.chevronLeft),
                              label: Text(l10n.suggestionPreviousItem),
                              onPressed: index > 0 ? () => go(-1) : null,
                            ),
                            const SizedBox(width: 16),
                            FilledButton.tonalIcon(
                              icon: const Icon(LucideIcons.chevronRight),
                              label: Text(l10n.suggestionNextItem),
                              iconAlignment: IconAlignment.end,
                              onPressed: index < count - 1 ? () => go(1) : null,
                            ),
                          ],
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

/// In a suggestion, a list's way into the walk through its kind of item
/// ([kind], flashcards or notes; Halkyon's ADR 0065, D17), as a sliver
/// above the list; nothing outside one, or where the suggestion changes
/// none of them.
class const SliverSuggestionWalkButton({
  required final DraftItemKind kind,

  /// The studyset whose list it heads: it goes through that list's items
  /// alone, as many as the list marks.
  required final String studysetId,
  final EdgeInsets padding = EdgeInsets.zero,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final mode = SuggestionMode.maybeOf(context);
    final changed = mode == null
        ? const <DraftEntry>[]
        : switch (kind) {
            DraftItemKind.card => suggestedCardsOf(
              mode.review,
              within: studysetId,
            ),
            DraftItemKind.note => suggestedNotesOf(
              mode.review,
              within: studysetId,
            ),
            _ => const <DraftEntry>[],
          };
    if (mode == null || changed.isEmpty) {
      return const SliverToBoxAdapter();
    }
    final l10n = AppLocalizations.of(context);
    return SliverPadding(
      padding: padding.copyWith(bottom: 8),
      sliver: SliverToBoxAdapter(
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton.tonalIcon(
            icon: Icon(
              kind == DraftItemKind.note
                  ? LucideIcons.notebookPen
                  : LucideIcons.layers,
              size: 18,
            ),
            label: Text(
              kind == DraftItemKind.note
                  ? l10n.suggestionGoThroughNotes(changed.length)
                  : l10n.suggestionGoThroughCards(changed.length),
            ),
            onPressed: () => mode.onWalk(kind, studysetId),
          ),
        ),
      ),
    );
  }
}
