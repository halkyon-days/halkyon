import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart' show AssistantsCubit;
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_topic.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/answerers.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/asking.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/assistant_field.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/card_conversations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_info.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/report_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/model/discussion.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/widget/feedback_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/widget/pomodoro_chip.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/bloc/study_session_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/card_stack.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/rating_row.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/study_card_body.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/study_lock.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/study_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/study_quiet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/study_settings_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/swipe_to_rate.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/writing_body.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/bloc/jellyfin_tags_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/tag_picker_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Studies a studyset, a round at a time: a header (close, the title, the
/// Pomodoro timer, asking the back first, the session's settings), the
/// round's progress, the card as its type asks it, and the ratings; at the
/// end of a round, how the session went. Leaving in the middle of a round
/// asks first.
class const StudyScreen({
  /// The studyset studied.
  required final String studysetId,

  /// Its title.
  required final String title,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(
    BuildContext context,
  ) => QuietWhileStudying(
    child: BlocListener<StudySessionBloc, StudySessionState>(
      listenWhen: (previous, current) => current is StudySessionStateReviewsDue,
      listener: (context, state) => _askReviewFirst(
        context,
        state as StudySessionStateReviewsDue,
      ),
      child: BlocBuilder<StudySessionBloc, StudySessionState>(
        builder: (context, state) {
          final header = _Header(
            studysetId: studysetId,
            title: title,
            state: state,
          );
          return CardConversations(
            cardId: switch (state) {
              StudySessionStateShowing(:final card) => card.id,
              _ => null,
            },
            child: PopScope(
              canPop: state is! StudySessionStateShowing,
              onPopInvokedWithResult: (didPop, _) async {
                if (!didPop &&
                    await _confirmLeave(context) &&
                    context.mounted) {
                  Navigator.of(context).pop();
                }
              },
              child: switch (state) {
                final StudySessionStateShowing showing => _Showing(
                  showing,
                  header: header,
                  studysetId: studysetId,
                  title: title,
                ),
                _ => TopGradient(
                  background: Theme.of(context).colorScheme.surface,
                  child: Scaffold(
                    backgroundColor: Colors.transparent,
                    body: SafeArea(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          header,
                          Expanded(
                            child: switch (state) {
                              final StudySessionStateNothing nothing =>
                                _Nothing(
                                  nothing,
                                ),
                              final StudySessionStateRoundDone done =>
                                _RoundDone(
                                  done,
                                ),
                              StudySessionStateFailed() => const _Failed(),
                              // Behind the question about them.
                              StudySessionStateReviewsDue() =>
                                const SizedBox.shrink(),
                              _ => const Center(child: AppLoadingIndicator()),
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              },
            ),
          );
        },
      ),
    ),
  );
}

/// Asks, with reviews due beyond the tags chosen, whether to study those
/// first, to learn the new cards all the same, or to leave.
Future<void> _askReviewFirst(
  BuildContext context,
  StudySessionStateReviewsDue state,
) async {
  final l10n = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final bloc = context.read<StudySessionBloc>();
  final navigator = Navigator.of(context);
  final choice = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(l10n.studyReviewsDueTitle),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.studyReviewsDueBody(state.reviews, state.news)),
          const SizedBox(height: 12),
          Text(
            l10n.studyReviewsDueAllTagsNote,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.studyReviewFirst),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.studyLearnAnyway),
        ),
      ],
    ),
  );
  switch (choice) {
    case true:
      bloc.add(const StudySessionEventReviewFirstChosen());
    case false:
      bloc.add(const StudySessionEventLearnAnywayChosen());
    case null:
      await navigator.maybePop();
  }
}

/// Asks whether to leave the round under way, saying what is lost: true to
/// leave.
Future<bool> _confirmLeave(BuildContext context) async {
  final state = context.read<StudySessionBloc>().state;
  if (state is! StudySessionStateShowing) {
    return true;
  }
  final l10n = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final left = state.cram
      ? state.cramUnrated
      : state.pills.where((pill) => pill.state != PillState.done).length;
  final rated = state.pills.any((pill) => pill.rating != null);
  final leave = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.studyLeaveTitle),
      content: Text(
        rated ? l10n.studyLeaveRated(left) : l10n.studyLeaveUnrated(left),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
          child: Text(l10n.studyLeaveConfirm),
        ),
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.studyKeepStudying),
        ),
      ],
    ),
  );
  return leave ?? false;
}

/// Close and the title on the left; the Pomodoro timer if one is set, undo,
/// asking the back first, the lock and the settings on the right, the
/// settings with how many tags narrow the session.
class const _Header({
  required final String studysetId,
  required final String title,
  required final StudySessionState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final backFirst = switch (state) {
      StudySessionStateFailed() => false,
      StudySessionStateReviewsDue(:final backFirst) ||
      StudySessionStateLoading(:final backFirst) ||
      StudySessionStateNothing(:final backFirst) ||
      StudySessionStateShowing(:final backFirst) ||
      StudySessionStateRoundDone(:final backFirst) => backFirst,
    };
    final tagFilterCount = switch (state) {
      StudySessionStateShowing(:final tagFilterCount) => tagFilterCount,
      _ => 0,
    };
    // Whether undo is offered, and can undo something.
    final canUndo = switch (state) {
      StudySessionStateShowing(:final canUndo) ||
      StudySessionStateRoundDone(:final canUndo) ||
      StudySessionStateNothing(:final canUndo) => canUndo,
      _ => null,
    };
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            IconButton(
              tooltip: l10n.studyClose,
              icon: const Icon(LucideIcons.x),
              onPressed: ticked(() => Navigator.of(context).maybePop()),
            ),
            const SizedBox(width: 4),
            Expanded(
              // Often cut short: whole under the pointer, or on a long
              // press, as all text cut short.
              child: CutText(
                title,
                maxLines: 1,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const PomodoroChip(),
            if (canUndo != null)
              IconButton(
                tooltip: l10n.studyUndo,
                icon: const Icon(LucideIcons.undo2),
                onPressed: canUndo
                    ? ticked(
                        () => _send(context, const StudySessionEventUndone()),
                      )
                    : null,
              ),
            // Only while a card shows: the round's end has none to turn
            // (the developer's, 27 Nov 2026).
            if (state is StudySessionStateShowing)
              IconButton(
                tooltip: backFirst
                    ? l10n.studyBackFirstOn
                    : l10n.studyBackFirstOff,
                // A question on the cards while their fronts come first, a
                // check once their backs do, turning between, and no
                // highlight: the icon says which (the developer's, 17 Nov
                // 2026, as Vaia's).
                icon: FlashcardSidesIcon(backFirst: backFirst),
                onPressed: ticked(
                  () => context.read<StudySessionBloc>().add(
                    const StudySessionEventBackFirstToggled(),
                  ),
                ),
              ),
            if (state is StudySessionStateShowing)
              IconButton(
                tooltip: l10n.studyLockScreen,
                icon: const Icon(LucideIcons.lock),
                onPressed: ticked(
                  () => _send(context, const StudySessionEventLockToggled()),
                ),
              ),
            IconButton(
              tooltip: l10n.studySettingsTitle,
              icon: Badge(
                isLabelVisible: tagFilterCount > 0,
                label: Text('$tagFilterCount'),
                child: const Icon(LucideIcons.settings),
              ),
              onPressed: () async {
                tick();
                final bloc = context.read<StudySessionBloc>();
                if (await showStudySettingsSheet(
                  context,
                  studysetId: studysetId,
                  inProgress: state is StudySessionStateShowing,
                  clearingBacklog: switch (state) {
                    StudySessionStateShowing(:final clearingBacklog) =>
                      clearingBacklog,
                    _ => false,
                  },
                )) {
                  bloc.add(const StudySessionEventSettingsChanged());
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// A card on screen: the header and the round's progress on a band of
/// their own, the card below on the lighter background, and the ratings
/// beneath it; cramming, going back and skipping beside them.
class const _Showing(
  final StudySessionStateShowing state, {
  required final Widget header,

  /// The studyset studied, which an assistant's scope may reach from.
  required final String studysetId,

  /// The studyset's title, for searches about the card.
  required final String title,
}) extends StatelessWidget {
  /// How far inside the card's edges the web search's button floats, and
  /// its field unfolds.
  static const _fieldInset = 8.0;

  /// How high the web search's button stands over a card whose ratings or
  /// Check are part of it: above the ratings, the taller of the two, with
  /// their times below them.
  static const _aboveAnswering = 120.0;

  /// The room a card's text leaves below it for the web search's button,
  /// which floats over its lower left: the small button's 40 and the gap
  /// to where it stands, less the card's own padding.
  static const _buttonRoom = 56.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final card = state.card;
    final key = ValueKey((card.id, state.shownAt));
    void show() => _send(context, const StudySessionEventAnswerShown());
    void toggle() => _send(context, const StudySessionEventAnswerToggled());
    // The tags made for Jellyfin stay out while the settings hide them;
    // choosing tags still shows them all.
    final hidesJellyfin = context.select<JellyfinTagsBloc, bool>(
      (bloc) => bloc.state ?? false,
    );
    final cardHeader = StudyCardHeader(
      card: card,
      tags: [
        for (final tag in state.tags)
          if (!(hidesJellyfin && tag.fromJellyfin)) tag,
      ],
      onTags: () => showTagPicker(
        context,
        within: state.studysetId,
        selected: {for (final tag in state.tags) tag.id},
        onChanged: (tagIds) =>
            _send(context, StudySessionEventTagsChanged(tagIds)),
      ),
      onEdit: () async {
        final bloc = context.read<StudySessionBloc>();
        await context.push(RoutePaths.card(state.studysetId, card.id));
        if (!bloc.isClosed) {
          bloc.add(const StudySessionEventCardEdited());
        }
      },
      onReport: () async {
        final bloc = context.read<StudySessionBloc>();
        final messenger = ScaffoldMessenger.of(context);
        final origin = card.content.published;
        if (await showReportSheet(
              context,
              current: card.content.report,
              offerAuthor: fromRelease(origin),
            )
            case (:final report, :final toAuthor)) {
          bloc.add(StudySessionEventReported(report));
          if (toAuthor && origin != null && context.mounted) {
            await sendReportToAuthor(
              context,
              origin,
              FeedbackTargetKind.card,
              report,
            );
          } else {
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(l10n.cardReported)));
          }
        }
      },
      onAsk: switch (card.content.published) {
        final origin? when fromRelease(origin) => () => unawaited(
          context.push(
            RoutePaths.discussions(
              origin.publication,
              ask: targetQuery(
                DiscussionTarget(
                  kind: DiscussionTargetKind.card,
                  item: origin.item,
                  version: origin.version,
                ),
              ),
            ),
          ),
        ),
        _ => null,
      },
      onBury: () {
        final bloc = context.read<StudySessionBloc>()
          ..add(const StudySessionEventBuried());
        showUndoSnackBar(
          context,
          message: l10n.studyCardBuried,
          onUndo: () {
            if (!bloc.isClosed) {
              bloc.add(StudySessionEventUnburied(card.id));
            }
          },
        );
      },
      onInfo: () => showCardInfo(context, card, studysetId: state.studysetId),
      onDelete: () async {
        final bloc = context.read<StudySessionBloc>();
        final deletions = PersonDependencies.of(context).cardDeletions;
        if (await confirmDestructiveAction(
              context,
              title: l10n.cardDeleteTitle,
              message: l10n.cardDeleteMessage,
              confirmLabel: l10n.cardTileDelete,
            ) &&
            context.mounted) {
          bloc.add(const StudySessionEventCardDeleted());
          showUndoSnackBar(
            context,
            message: l10n.cardDeleted,
            onUndo: () {
              if (bloc.isClosed) {
                // The session ended, and the deletion took its time to undo.
                deletions.undo(card.id);
              } else {
                bloc.add(StudySessionEventDeleteUndone(card.id));
              }
            },
          );
        }
      },
    );
    final topic = AssistantTopicCard(
      studysetId: studysetId,
      studysetTitle: title,
      cardStudysetId: state.studysetId,
      card: card.content,
    );
    // Whether an assistant may be asked about the card (ADR 0021, D54).
    final explains = context.select<AssistantsCubit, bool>(
      (cubit) => assistantChoicesOf(cubit.state).isNotEmpty,
    );
    void rate(Rating rating) => _send(context, StudySessionEventRated(rating));

    final ratings = RatingRow(
      nextDue: state.nextDue,
      comesBack: state.comesBack,
      shownAt: state.shownAt,
      onRated: rate,
    );
    final body = switch (card.content.type) {
      // A character, or a word, written by hand.
      CardType.character ||
      CardType.vocabulary when state.writes => WritingBody(
        key: key,
        card: card,
        header: cardHeader,
        checked: state.answerShown,
        onCheck: show,
        ratings: (suggested) => RatingRow(
          nextDue: state.nextDue,
          comesBack: state.comesBack,
          shownAt: state.shownAt,
          onRated: rate,
          suggested: suggested,
        ),
        ratingFailed: state.ratingFailed,
      ),
      // A word whose reading is typed.
      CardType.vocabulary when state.typesReading => TypedReadingBody(
        key: key,
        card: card,
        header: cardHeader,
        checked: state.answerShown,
        onCheck: show,
        ratings: ratings,
        ratingFailed: state.ratingFailed,
        onWhy: explains
            ? (typed) => _explain(context, topic, typed: typed)
            : null,
      ),
      // A word quizzed as multiple choice.
      CardType.vocabulary when state.quiz != null => MultipleChoiceBody(
        key: key,
        card: card,
        header: cardHeader,
        asked: state.quiz,
        checked: state.answerShown,
        onCheck: show,
        ratings: ratings,
        ratingFailed: state.ratingFailed,
      ),
      CardType.multipleChoice when card.content.map != null => MapBody(
        key: key,
        card: card,
        around: state.mapRegions,
        header: cardHeader,
        checked: state.answerShown,
        onCheck: show,
        ratings: ratings,
        ratingFailed: state.ratingFailed,
      ),
      CardType.multipleChoice => MultipleChoiceBody(
        key: key,
        card: card,
        header: cardHeader,
        checked: state.answerShown,
        onCheck: show,
        ratings: ratings,
        ratingFailed: state.ratingFailed,
      ),
      CardType.matching => MatchingBody(
        key: key,
        card: card,
        checked: state.answerShown,
        onCheck: show,
        ratings: ratings,
        ratingFailed: state.ratingFailed,
      ),
      CardType.vocabulary => SwipeToRate(
        key: key,
        onRated: rate,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: VocabularyBody(
                key: key,
                card: card,
                header: cardHeader,
                asksBack: state.asksBack,
                answerShown: state.answerShown,
                onToggle: toggle,
                onShow: show,
              ),
            ),
            if (state.ratingFailed) ...[
              const SizedBox(height: 16),
              const RatingFailedBanner(),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
      CardType.character => SwipeToRate(
        key: key,
        onRated: rate,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: CharacterBody(
                key: key,
                card: card,
                header: cardHeader,
                asksBack: state.asksBack,
                answerShown: state.answerShown,
                onToggle: toggle,
                onShow: show,
                examples: state.examples,
                onOpenExample: (word) => context.push(
                  RoutePaths.card(word.studysetId, word.cardId),
                ),
              ),
            ),
            if (state.ratingFailed) ...[
              const SizedBox(height: 16),
              const RatingFailedBanner(),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
      CardType.frontBack => SwipeToRate(
        key: key,
        onRated: rate,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: FrontBackBody(
                key: key,
                card: card,
                header: cardHeader,
                asksBack: state.asksBack,
                answerShown: state.answerShown,
                onToggle: toggle,
                onShow: show,
              ),
            ),
            if (state.ratingFailed) ...[
              const SizedBox(height: 16),
              const RatingFailedBanner(),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    };
    // Cards answered by picking or sorting have the ratings in their own
    // bodies, once checked; the others always below.
    final ratedBelow = switch (card.content.type) {
      _ when state.writes => false,
      CardType.vocabulary when state.quiz != null || state.typesReading =>
        false,
      CardType.frontBack || CardType.vocabulary || CardType.character => true,
      CardType.multipleChoice || CardType.matching => false,
    };
    return _SessionKeys(
      // 1 to 4 rate where the ratings show: always beneath a card turned
      // by a tap, once checked where it is answered in it.
      onRate: ratedBelow || state.answerShown ? rate : null,
      // Space turns a card turned by a tap; one answered in it is
      // checked by what is chosen or written, never by a key.
      onTurn: ratedBelow ? toggle : null,
      child: _WhileAsking(
        builder: (context, asking, onAsking) => _layout(
          context,
          ratedBelow: ratedBelow,
          asking: asking,
          onAsking: onAsking,
          header: header,
          body: body,
          ratings: ratings,
          topic: topic,
        ),
      ),
    );
  }

  /// The card on the stack (the developer's list of 17 Dec 2026): who it
  /// is, the card and how far the round is, so that a card turned to its
  /// other side stays while one rated again leaves; how many are to come;
  /// and how the card that left was rated.
  ({
    Object shown,
    int behind,
    Rating? Function(Object left) leftWith,
  })
  _stacked() {
    final pills = state.pills;
    return (
      shown: (
        card: state.card.id,
        rated: pills.where((pill) => pill.rating != null).length,
        done: pills.where((pill) => pill.state == PillState.done).length,
      ),
      behind: pills
          .skipWhile((pill) => pill.state != PillState.active)
          .skip(1)
          .length,
      leftWith: (left) => switch (left) {
        (card: final String id, rated: _, done: _) =>
          pills.where((pill) => pill.id == id).firstOrNull?.rating,
        _ => null,
      },
    );
  }

  Widget _layout(
    BuildContext context, {
    required bool ratedBelow,
    required bool asking,
    required ValueChanged<bool> onAsking,
    required Widget header,
    required Widget body,
    required Widget ratings,
    required AssistantTopic topic,
  }) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final stacked = _stacked();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TopGradient.overlayStyle(context),
      child: TopGradient(
        background: theme.colorScheme.surfaceContainerLow,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          // The keyboard covers the screen rather than shrinking it while the
          // assistant's field is open, which lifts itself above it (D69).
          resizeToAvoidBottomInset: !composerOpen(context),
          body: Stack(
            children: [
              SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // On the studyset's colour, with an edge below, as Vaia's.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          header,
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: state.cram
                                ? CramProgress(
                                    tally: state.cramTally,
                                    unrated: state.cramUnrated,
                                  )
                                : PillProgress(pills: state.pills),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1100),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                            child: LayoutBuilder(
                              // The button stays where it is, the card's
                              // text scrolling clear of it (the
                              // developer's, 19 Dec 2026; it slid away
                              // while the card scrolled down from 1 Dec).
                              builder: (context, constraints) {
                                final fab = AssistantButton(
                                  topic: topic,
                                  // Marked once the card went, never a
                                  // copy's, published anyway.
                                  sent:
                                      !fromRelease(
                                        state.card.content.published,
                                      ) &&
                                      CardConversations.askedAbout(
                                        context,
                                        state.card.id,
                                      ),
                                  small: true,
                                  onUnfolded: onAsking,
                                  expandedWidth: constraints.maxWidth,
                                );
                                return StudyButtonRoom(
                                  room: _buttonRoom,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      CardStack(
                                        shown: stacked.shown,
                                        behind: stacked.behind,
                                        leftWith: stacked.leftWith,
                                        peeking: ratedBelow,
                                        child: body,
                                      ),
                                      // Asking about the card, at its lower left
                                      // (decided 2026-10-16): above the ratings
                                      // or Check where the card has them, so it
                                      // covers nothing that answers the card.
                                      // Unfolded, the field spans the card, its
                                      // edges along the card's, as wide as on
                                      // every other screen (the developer's
                                      // review, 20 Nov 2026), the keyboard
                                      // pushing it up.
                                      Positioned(
                                        left: asking ? 0 : _fieldInset,
                                        bottom: ratedBelow
                                            ? _fieldInset + 16
                                            : _aboveAnswering,
                                        child: fab,
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Out of the way while the field is open, rather than
                    // under it (decided 2026-11-01).
                    if (ratedBelow && !asking)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: Center(
                          child: state.cram
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton.filledTonal(
                                      tooltip: l10n.studyPrevious,
                                      onPressed: state.canGoBack
                                          ? () => _send(
                                              context,
                                              const StudySessionEventMoved(-1),
                                            )
                                          : null,
                                      icon: const Icon(LucideIcons.chevronLeft),
                                    ),
                                    const SizedBox(width: 12),
                                    Flexible(
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 540,
                                        ),
                                        child: ratings,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    IconButton.filledTonal(
                                      tooltip: l10n.studySkipCard,
                                      onPressed: () => _send(
                                        context,
                                        const StudySessionEventMoved(1),
                                      ),
                                      icon: const Icon(
                                        LucideIcons.chevronRight,
                                      ),
                                    ),
                                  ],
                                )
                              : ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 540,
                                  ),
                                  child: ratings,
                                ),
                        ),
                      ),
                  ],
                ),
              ),
              if (state.locked)
                Positioned.fill(
                  child: StudyLock(
                    onUnlock: () =>
                        _send(context, const StudySessionEventLockToggled()),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Builds with whether the assistant's field is open over the card, and
/// how to say it opened or folded.
/// The session's keys on a keyboard while a card shows (the developer's,
/// 27 Nov 2026, as Anki's): 1 Bad, 2 OK, 3 Good, 4 Perfect, on the number
/// row or the keypad, and Space turning the card. Heard whatever has the
/// focus, but never while a field is written in (a reading typed, a
/// search) or something lies over the session (a sheet, a dialog).
class const _SessionKeys({
  required final ValueChanged<Rating>? onRate,
  required final VoidCallback? onTurn,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_SessionKeys> createState() => _SessionKeysState();
}

class _SessionKeysState() extends State<_SessionKeys> {
  static final _ratings = {
    LogicalKeyboardKey.digit1: Rating.again,
    LogicalKeyboardKey.numpad1: Rating.again,
    LogicalKeyboardKey.digit2: Rating.hard,
    LogicalKeyboardKey.numpad2: Rating.hard,
    LogicalKeyboardKey.digit3: Rating.good,
    LogicalKeyboardKey.numpad3: Rating.good,
    LogicalKeyboardKey.digit4: Rating.easy,
    LogicalKeyboardKey.numpad4: Rating.easy,
  };

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent ||
        !mounted ||
        !(ModalRoute.of(context)?.isCurrent ?? true) ||
        _writing() ||
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isAltPressed) {
      return false;
    }
    if (_ratings[event.logicalKey] case final rating?
        when widget.onRate != null) {
      widget.onRate!(rating);
      return true;
    }
    if (event.logicalKey == LogicalKeyboardKey.space && widget.onTurn != null) {
      widget.onTurn!();
      return true;
    }
    return false;
  }

  /// Whether a field has the focus, whose keys are its own.
  static bool _writing() {
    final focused = FocusManager.instance.primaryFocus?.context;
    return focused != null &&
        (focused.widget is EditableText ||
            focused.findAncestorWidgetOfExactType<EditableText>() != null);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class const _WhileAsking({
  required final Widget Function(
    BuildContext context,
    bool asking,
    ValueChanged<bool> onAsking,
  )
  builder,
}) extends StatefulWidget {
  @override
  State<_WhileAsking> createState() => _WhileAskingState();
}

class _WhileAskingState() extends State<_WhileAsking> {
  var _asking = false;

  @override
  Widget build(BuildContext context) => widget.builder(
    context,
    _asking,
    (asking) => setState(() => _asking = asking),
  );
}

/// The session couldn't be read, and a way to try again.
class const _Failed() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.circleAlert, size: 48),
            const SizedBox(height: 8),
            Text(l10n.studyLoadFailed, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => _send(context, const StudySessionEventRetried()),
              child: Text(l10n.studyRetry),
            ),
          ],
        ),
      ),
    );
  }
}

/// Nothing to study now, and when the next card is due.
class const _Nothing(final StudySessionStateNothing state)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final next = state.next;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.studyNothingTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              l10n.studyNothingBody,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            if (next != null) ...[
              const SizedBox(height: 4),
              Text(
                l10n.studyNextDue(
                  waitLabel(l10n, next.difference(clock.now().toUtc())),
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 16),
            _PastLimits(moreNew: state.moreNew, ahead: state.ahead),
            FilledButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: Text(l10n.studyDone),
            ),
          ],
        ),
      ),
    );
  }
}

/// A round done: a check, how many cards of those due the session is done
/// with, its cards, accuracy and time, then going on when more are due, and
/// done.
class const _RoundDone(final StudySessionStateRoundDone state)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    void done() => Navigator.of(context).maybePop();
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  LucideIcons.check,
                  size: 32,
                  color: colors.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.studySessionComplete,
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    LucideIcons.layers,
                    size: 16,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    state.total > 0
                        ? l10n.studyProgressReviewed(
                            state.reviewed,
                            state.total,
                          )
                        : l10n.studyReviewedCount(state.reviewed),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: _Stat(
                      icon: LucideIcons.layers,
                      label: l10n.studyStatCards,
                      value: '${state.reviewed}',
                    ),
                  ),
                  Expanded(
                    child: _Stat(
                      icon: LucideIcons.target,
                      label: l10n.studyStatAccuracy,
                      value: '${(state.accuracy * 100).round()}%',
                    ),
                  ),
                  Expanded(
                    child: _Stat(
                      icon: LucideIcons.clock,
                      label: l10n.studyStatTime,
                      value: _duration(l10n, state.duration),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              if (state.more) ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => _send(
                      context,
                      const StudySessionEventContinued(),
                    ),
                    child: Text(l10n.studyContinue),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: done,
                    child: Text(l10n.studyDone),
                  ),
                ),
              ] else ...[
                _PastLimits(moreNew: state.moreNew, ahead: state.ahead),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: done,
                    child: Text(l10n.studyDone),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Once nothing is left within the day's limits, going on past them, for
/// this session alone, the options as they are (the developer's list of 17
/// Dec 2026, as Anki's custom study): more new cards, and the cards due by
/// the end of tomorrow, now; nothing where neither has cards.
class const _PastLimits({required final int moreNew, required final int ahead})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (moreNew == 0 && ahead == 0) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(
            l10n.studyPastLimits,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          if (moreNew > 0)
            OutlinedButton.icon(
              onPressed: () =>
                  _send(context, const StudySessionEventMoreNewChosen()),
              icon: const Icon(LucideIcons.plus),
              label: Text(l10n.studyMoreNew(moreNew)),
            ),
          if (ahead > 0)
            OutlinedButton.icon(
              onPressed: () =>
                  _send(context, const StudySessionEventReviewAheadChosen()),
              icon: const Icon(LucideIcons.fastForward),
              label: Text(l10n.studyReviewAhead(ahead)),
            ),
        ],
      ),
    );
  }
}

/// [duration] the short way: seconds below a minute, else minutes and
/// seconds.
String _duration(AppLocalizations l10n, Duration duration) {
  if (duration.inSeconds < 60) {
    return l10n.studyDurationSec(duration.inSeconds);
  }
  final seconds = duration.inSeconds % 60;
  return seconds == 0
      ? l10n.studyDurationMin(duration.inMinutes)
      : l10n.studyDurationMinSec(duration.inMinutes, seconds);
}

/// One figure of the session: its name, an icon and the value.
class const _Stat({
  required final IconData icon,
  required final String label,
  required final String value,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(height: 4),
          CutText(
            value,
            maxLines: 1,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Has the assistant answering next explain the card [topic] is about, or
/// why the reading [typed] isn't its own.
void _explain(BuildContext context, AssistantTopicCard topic, {String? typed}) {
  if (nextAssistant(context) case final choice?) {
    unawaited(explainCard(context, choice: choice, topic: topic, typed: typed));
  }
}

/// Sends [event] to the session.
void _send(BuildContext context, StudySessionEvent event) =>
    context.read<StudySessionBloc>().add(event);
