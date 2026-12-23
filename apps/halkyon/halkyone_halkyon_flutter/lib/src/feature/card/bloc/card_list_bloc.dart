import 'dart:async';
import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_deletions.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tagging.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/model/card_browser.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_queue.dart';

/// Shows a studyset's cards in order with their tags and which are buried
/// for the day, all of them or those the filters pick (a kind, a tag,
/// states, as the card browser's: the developer's feedback of 18 Dec
/// 2026); reports and buries them. The list follows every change, local or
/// synced. The cards' schedules are read only while a state narrows.
class CardListBloc(
  final CardRepository _cards,
  final TagRepository _tags,
  final CardDeletions _deletions,
  final ReviewRepository _reviews,
  final String _studysetId,
) extends Bloc<CardListEvent, CardListState> {
  this : super(const CardListStateLoading()) {
    on<CardListEventStarted>(_onStarted);
    on<CardListEventReported>(
      (event, emit) => _cards.saveEdit(
        event.card.id,
        event.card.content.withField(CardField.report, event.report),
        basedOn: event.card.heads,
      ),
    );
    on<CardListEventBuryToggled>((event, emit) async {
      final now = clock.now();
      // As the list holds the card now: the event's may be from before.
      final card =
          _cardsNow?.where((each) => each.id == event.card.id).firstOrNull ??
          event.card;
      if (card.isBuried(startOfLocalDay(now))) {
        await _cards.unbury(event.card.id);
      } else {
        await _cards.bury(event.card.id, now);
      }
    });
    on<CardListEventFilterChanged>((event, emit) async {
      _choice = event.choice;
      if (_loaded() case final loaded?) {
        emit(loaded);
      }
      await _readSchedules(emit);
    });
  }

  /// The studyset whose cards these are.
  String get studysetId => _studysetId;

  List<Card>? _cardsNow;
  var _tagging = Tagging.empty;

  /// The cards whose deletion can still be undone: they don't show.
  var _deleted = <String>{};
  CardFilterChoice _choice = noCardFilterChoice;

  /// The cards' schedules, while a state narrows the list.
  Map<String, CardSchedule> _schedules = const {};

  /// Reads the cards' schedules anew while a state narrows the list; a
  /// read begun before another change gives way to the later one.
  Future<void> _readSchedules(Emitter<CardListState> emit) async {
    final cards = _cardsNow;
    if (_choice.states.isEmpty || cards == null) {
      _schedules = const {};
      return;
    }
    final asked = ++_scheduleReads;
    try {
      final schedules = await _reviews.schedulesOf([
        for (final card in cards) card.id,
      ]);
      if (asked != _scheduleReads || emit.isDone) {
        return;
      }
      _schedules = schedules;
      if (_loaded() case final loaded?) {
        emit(loaded);
      }
    } on Object catch (error) {
      // Without schedules every card counts as new.
      log('Reading schedules failed', name: 'Flashcards', error: error);
    }
  }

  var _scheduleReads = 0;

  Future<void> _onStarted(
    CardListEventStarted event,
    Emitter<CardListState> emit,
  ) async {
    await Future.wait([
      emit.onEach(
        _cards.watch(_studysetId),
        onData: (cards) {
          _cardsNow = cards;
          emit(_loaded()!);
          unawaited(_readSchedules(emit));
        },
        onError: (_, _) => emit(const CardListStateFailed()),
      ),
      emit.onEach(
        _reviews.changes,
        onData: (_) => unawaited(_readSchedules(emit)),
      ),
      emit.onEach(
        _deletions.watchPending(),
        onData: (pending) {
          _deleted = pending;
          if (_loaded() case final loaded?) {
            emit(loaded);
          }
        },
      ),
      emit.forEach(
        _tags.watch(),
        onData: (tagging) {
          _tagging = tagging;
          return _loaded() ?? state;
        },
        // Without tags the cards still show.
        onError: (_, _) => state,
      ),
    ]);
  }

  /// The list as it stands, or null while the cards are being read.
  CardListStateLoaded? _loaded() {
    final cards = _cardsNow;
    if (cards == null) {
      return null;
    }
    final startOfToday = startOfLocalDay(clock.now());
    return CardListStateLoaded(
      [
        for (final card in cards)
          if (!_deleted.contains(card.id)) card,
      ],
      tagging: _tagging,
      choice: _choice,
      schedules: _schedules,
      buried: {
        for (final card in cards)
          if (card.isBuried(startOfToday)) card.id,
      },
    );
  }
}

/// What happens to the list of cards.
sealed class const CardListEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The list opens: follow the studyset's cards and the tags.
final class const CardListEventStarted() extends CardListEvent;

/// Show only the cards [choice] picks: of its kind, with its tag, in any
/// of its states.
final class const CardListEventFilterChanged(final CardFilterChoice choice)
    extends CardListEvent {
  @override
  List<Object?> get props => [choice];
}

/// Mark [card] as having something wrong with [report]; null resolves its
/// report.
final class const CardListEventReported(
  final Card card,
  final CardReport? report,
) extends CardListEvent {
  @override
  List<Object?> get props => [card, report];
}

/// Bury [card] until tomorrow, or bring it back when it is.
final class const CardListEventBuryToggled(final Card card)
    extends CardListEvent {
  @override
  List<Object?> get props => [card];
}

/// A studyset's cards, as the list shows them.
sealed class const CardListState() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Reading the cards.
final class const CardListStateLoading() extends CardListState;

/// The cards couldn't be read; the next change tries again.
final class const CardListStateFailed() extends CardListState;

/// The cards, in order, with their tags.
final class const CardListStateLoaded(
  /// The cards of the studyset on this device.
  final List<Card> cards, {

  /// The person's tags and which cards have them.
  final Tagging tagging = Tagging.empty,

  /// What the list is narrowed to: a kind, a tag, states.
  final CardFilterChoice choice = noCardFilterChoice,

  /// The cards' schedules, while a state narrows the list.
  final Map<String, CardSchedule> schedules = const {},

  /// The ids of the cards buried for the day.
  final Set<String> buried = const {},
}) extends CardListState {
  /// The tag the list is narrowed to, while it exists.
  Tag? get filter => switch (choice.tagId) {
    final id? => tagging.byId(id),
    null => null,
  };

  /// What narrows the list, a tag gone taken off.
  CardFilterChoice get narrowing => (
    kind: choice.kind,
    tagId: filter?.id,
    states: choice.states,
  );

  /// The cards shown: those [choice] picks, or all.
  List<Card> get shown {
    final (:kind, :tagId, :states) = narrowing;
    if (kind == null && tagId == null && states.isEmpty) {
      return cards;
    }
    final tagged = tagId == null ? null : tagging.cardsWith(tagId);
    final now = clock.now();
    final startOfToday = startOfLocalDay(now);
    return [
      for (final card in cards)
        if ((kind == null || CardBrowserKind.of(card.content) == kind) &&
            (tagged == null || tagged.contains(card.id)) &&
            (states.isEmpty ||
                states.any(
                  (status) => isInState(
                    (
                      card: card,
                      studysetId: '',
                      tags: const [],
                      schedule: schedules[card.id],
                    ),
                    status,
                    now: now,
                    startOfToday: startOfToday,
                  ),
                )))
          card,
    ];
  }

  /// The tags any of the cards has, by name: those to filter by.
  List<Tag> get tagsInUse {
    final ids = {
      for (final card in cards)
        for (final tag in tagging.of(card.id)) tag.id,
    };
    return [
      for (final tag in tagging.all)
        if (ids.contains(tag.id)) tag,
    ];
  }

  @override
  List<Object?> get props => [cards, tagging, choice, schedules, buried];
}
