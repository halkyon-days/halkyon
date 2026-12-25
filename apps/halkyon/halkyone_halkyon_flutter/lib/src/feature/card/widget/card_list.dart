import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft_review.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tagging.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/bloc/card_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/model/card_browser.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_filters_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_info.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_tile.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/report_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/suggestion_mode.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/suggestion_walks.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/widget/feedback_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/content_tab_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/material_menu.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/manage_tags_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
// Material's Card widget would clash with the domain's Card.
import 'package:material_ui/material_ui.dart' hide Card;

/// Provides [child] with the studyset [studysetId]'s cards ([CardListBloc]),
/// for [SliverCardList] and [CardListToolbar], which can sit apart: the toolbar
/// beside the tabs, the list in one.
class const CardListScope({
  required final String studysetId,
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final person = PersonDependencies.of(context);
    return BlocProvider(
      create: (context) => CardListBloc(
        person.cards,
        person.tags,
        person.cardDeletions,
        person.reviews,
        studysetId,
      )..add(const CardListEventStarted()),
      child: child,
    );
  }
}

/// A studyset's cards: in order, each with its tags and opening its editor,
/// all of them or those with one tag; from the [CardListScope] above. They
/// keep the order they were created or imported in, which new cards and
/// cramming follow: no one drags a card among a thousand (decided
/// 2026-10-08). Slivers, for a scrolling view to hold: the cards are built
/// as they scroll into view, so a studyset of thousands opens as fast as one
/// of ten. Adding and studying are the screen's.
class const SliverCardList({
  /// The person's cards.
  required final CardRepository cards,

  /// The studyset whose cards these are.
  required final String studysetId,

  /// The space around the cards in the scrolling view.
  final EdgeInsets padding = EdgeInsets.zero,

  /// How many cards show at most, the first ones; all for null.
  final int? limit,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<CardListBloc, CardListState>(
        builder: (context, state) => switch (state) {
          CardListStateLoading() => SliverCentered(
            padding: padding,
            child: const AppLoadingIndicator(),
          ),
          CardListStateFailed() => SliverPadding(
            padding: padding,
            sliver: SliverToBoxAdapter(
              child: Text(AppLocalizations.of(context).cardListFailed),
            ),
          ),
          CardListStateLoaded(cards: []) => SliverCentered(
            padding: padding,
            child: EmptyListMessage(
              icon: LucideIcons.layers,
              title: AppLocalizations.of(context).studysetFlashcardsEmpty,
              hint: AppLocalizations.of(context).studysetFlashcardsEmptyHint,
            ),
          ),
          final CardListStateLoaded loaded => SliverMainAxisGroup(
            slivers: [
              // In a suggestion, its flashcards one at a time (Halkyon's ADR
              // 0065, D17).
              SliverSuggestionWalkButton(
                kind: DraftItemKind.card,
                studysetId: studysetId,
                padding: padding,
              ),
              if (narrowingCount(loaded.narrowing) > 0)
                SliverPadding(
                  padding: padding.copyWith(bottom: 0),
                  sliver: SliverToBoxAdapter(
                    child: CardFiltersInUse(
                      chosen: loaded.narrowing,
                      tags: loaded.tagging.all,
                      onChanged: (choice) => context.read<CardListBloc>().add(
                        CardListEventFilterChanged(choice),
                      ),
                    ),
                  ),
                ),
              if (loaded.shown.isEmpty)
                SliverPadding(
                  padding: padding,
                  sliver: const SliverToBoxAdapter(child: _NothingPicked()),
                )
              else
                _SliverCards(
                  cards,
                  studysetId,
                  switch (limit) {
                    final limit? when loaded.shown.length > limit =>
                      loaded.shown.sublist(0, limit),
                    _ => loaded.shown,
                  },
                  loaded.tagging,
                  buried: loaded.buried,
                  padding: padding,
                ),
            ],
          ),
        },
      );
}

/// Beside the cards: Browse ([onBrowse]), the filters, counting what
/// narrows, and a menu managing the tags; from the
/// [CardListScope] above, once there are cards. While the studyset has none
/// of its own but its topics do ([inTopics]), Browse alone, opening theirs
/// (the developer's, 25 Dec 2026). Where room runs short they fold, as far
/// as [folded] says: 0 with Browse's label; 1 as icons; 2 Browse in the
/// menu; 3 the filter too.
class const CardListToolbar({
  required final VoidCallback onBrowse,
  final int folded = 0,

  /// Whether the studyset's topics hold cards.
  final bool inTopics = false,
  super.key,
}) extends StatelessWidget {
  /// How far the tools fold at most.
  static const mostFolded = 3;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CardListBloc>().state;
    final l10n = AppLocalizations.of(context);
    if (state is! CardListStateLoaded || state.cards.isEmpty) {
      final browses = state is CardListStateLoaded && inTopics;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (browses) ..._browse(l10n),
          // Its About, whatever the tab holds.
          MaterialMenu(
            tab: StudysetTab.flashcards,
            folded: [if (browses && folded >= 2) _browseItem(l10n)],
          ),
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ..._browse(l10n),
        if (folded < mostFolded)
          CardFilterButton(
            narrowing: narrowingCount(state.narrowing),
            onPressed: () => _filter(context, state),
          ),
        MaterialMenu(
          tab: StudysetTab.flashcards,
          folded: [
            if (folded >= 2) _browseItem(l10n),
            if (folded >= mostFolded)
              MenuItemButton(
                leadingIcon: const Icon(LucideIcons.listFilter),
                onPressed: () => _filter(context, state),
                child: Text(l10n.cardFilter),
              ),
          ],
          rare: [
            MenuItemButton(
              leadingIcon: const Icon(LucideIcons.tags),
              onPressed: () => showManageTagsSheet(
                context,
                within: context.read<CardListBloc>().studysetId,
              ),
              child: Text(l10n.cardListManageTags),
            ),
          ],
        ),
      ],
    );
  }

  /// Browse as the row shows it, folded as far as [folded] says: with its
  /// label, as an icon, or nothing, as it is in the menu then.
  List<Widget> _browse(AppLocalizations l10n) => [
    if (folded == 0)
      TextButton.icon(
        onPressed: onBrowse,
        icon: const Icon(LucideIcons.layoutGrid, size: 18),
        label: Text(l10n.cardBrowserBrowse),
      )
    else if (folded == 1)
      IconButton(
        onPressed: onBrowse,
        icon: const Icon(LucideIcons.layoutGrid),
        tooltip: l10n.cardBrowserBrowseTooltip,
      ),
  ];

  Widget _browseItem(AppLocalizations l10n) => MenuItemButton(
    leadingIcon: const Icon(LucideIcons.layoutGrid),
    onPressed: onBrowse,
    child: Text(l10n.cardBrowserBrowse),
  );
}

/// Opens the list's filters, the card browser's (ADR 0061; the developer's
/// feedback of 18 Dec 2026): a kind, a tag the cards of [state] have, states.
void _filter(BuildContext context, CardListStateLoaded state) => unawaited(
  showCardFiltersSheet(
    context,
    chosen: state.narrowing,
    tags: [
      // One narrowed to that the last card lost stays, to be taken off.
      if (state.filter case final filter?
          when !state.tagsInUse.contains(filter))
        filter,
      ...state.tagsInUse,
    ],
    onChanged: (choice) =>
        context.read<CardListBloc>().add(CardListEventFilterChanged(choice)),
  ),
);

/// No card is what the filters pick.
class const _NothingPicked() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Text(
        AppLocalizations.of(context).cardFilterNothing,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class const _SliverCards(
  final CardRepository repository,
  final String studysetId,
  final List<Card> cards,
  final Tagging tagging, {

  /// The ids of the cards buried for the day.
  required final Set<String> buried,

  /// The space around the cards.
  required final EdgeInsets padding,
}) extends StatelessWidget {
  /// Marks [card] with [report] (null resolving it), saying so with a way
  /// back to how it was.
  void _report(BuildContext context, Card card, CardReport? report) {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<CardListBloc>()
      ..add(CardListEventReported(card, report));
    final before = card.content.report;
    showUndoSnackBar(
      context,
      message: report == null ? l10n.cardReportResolved : l10n.cardReported,
      onUndo: () async {
        // The card as reported, for the undo to build on.
        final now = await bloc.stream
            .map(
              (state) => switch (state) {
                CardListStateLoaded(:final cards) =>
                  cards.where((each) => each.id == card.id).firstOrNull,
                _ => null,
              },
            )
            .firstWhere((each) => each?.content.report == report);
        if (now != null && !bloc.isClosed) {
          bloc.add(CardListEventReported(now, before));
        }
      },
    );
  }

  /// Buries [card] until tomorrow, or brings it back, saying so with a way
  /// back.
  void _bury(BuildContext context, Card card, {required bool buried}) {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<CardListBloc>()
      ..add(CardListEventBuryToggled(card));
    showUndoSnackBar(
      context,
      message: buried ? l10n.cardTileUnburied : l10n.cardTileBuried,
      onUndo: () {
        if (!bloc.isClosed) {
          bloc.add(CardListEventBuryToggled(card));
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final indexOf = {for (final (index, card) in cards.indexed) card.id: index};
    Widget tile(int index) {
      final card = cards[index];
      final mode = SuggestionMode.maybeOf(context);
      // Within a suggestion, marked as it adds or changes it (Halkyon's ADR
      // 0065, D17).
      return SuggestionMarked(
        key: ValueKey(card.id),
        kind: DraftItemKind.card,
        inset: true,
        id: card.id,
        child: CardTile(
          card: card,
          tags: tagging.of(card.id),
          buried: buried.contains(card.id),
          onReport: () async {
            final origin = card.content.published;
            if (await showReportSheet(
                  context,
                  offerAuthor: fromRelease(origin),
                )
                case (:final report, :final toAuthor) when context.mounted) {
              _report(context, card, report);
              if (toAuthor && origin != null) {
                await sendReportToAuthor(
                  context,
                  origin,
                  FeedbackTargetKind.card,
                  report,
                );
              }
            }
          },
          onResolve: () => _report(context, card, null),
          onInfo: () => showCardInfo(context, card, studysetId: studysetId),
          onBuryToggle: () =>
              _bury(context, card, buried: buried.contains(card.id)),
          onOpen: () => mode == null
              ? context.push(RoutePaths.card(studysetId, card.id))
              : mode.onOpen(DraftKey(DraftItemKind.card, card.id)),
          onDelete: () async {
            final l10n = AppLocalizations.of(context);
            final deletions = PersonDependencies.of(context).cardDeletions;
            if (!await confirmDestructiveAction(
                  context,
                  title: l10n.cardDeleteTitle,
                  message: l10n.cardDeleteMessage,
                  confirmLabel: l10n.cardTileDelete,
                ) ||
                !context.mounted) {
              return;
            }
            // The deletion outlives the tile.
            deletions.delete(card.id);
            showUndoSnackBar(
              context,
              message: l10n.cardDeleted,
              onUndo: () => deletions.undo(card.id),
            );
          },
        ),
      );
    }

    return SliverPadding(
      padding: padding,
      sliver: SliverList.builder(
        itemCount: cards.length,
        // A card keeps its place in the tree when others come or go before
        // it, an open menu with it.
        findChildIndexCallback: (key) => switch (key) {
          ValueKey<String>(:final value) => indexOf[value],
          _ => null,
        },
        itemBuilder: (context, index) => tile(index),
      ),
    );
  }
}
