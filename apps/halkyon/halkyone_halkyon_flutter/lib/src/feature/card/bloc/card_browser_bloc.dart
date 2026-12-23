import 'dart:async';
import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_deletions.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tagging.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/model/card_browser.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_queue.dart';

/// The card browser: the cards of the studysets [_studysetIds] (one, or a
/// studyset and everything inside it, in tree order) with their tags and
/// schedules, those a search, filters and a sort pick; a selection of them,
/// and what can be done to it all at once (move, tag, untag, start afresh;
/// deleting goes through [CardDeletions], whose Undo the screen offers).
/// Follows every change, local or synced. Cards moved show where they go at
/// once, gone from here where that is elsewhere (optimistic state), and
/// where they were again should the move fail ([CardBrowserState.moveFailures]).
class CardBrowserBloc(
  final CardRepository _cards,
  final TagRepository _tags,
  final ReviewRepository _reviews,
  final CardDeletions _deletions,
  final List<String> _studysetIds,
) extends Bloc<CardBrowserEvent, CardBrowserState> {
  this : super(const CardBrowserState()) {
    on<CardBrowserEventStarted>(_onStarted);
    on<CardBrowserEventRefreshed>(_onRefreshed);
    on<CardBrowserEventQueryChanged>(
      (event, emit) => emit(
        _shown(
          state.copyWith(filter: _withQuery(state.filter, event.query)),
        ),
      ),
    );
    on<CardBrowserEventFilterChanged>(
      (event, emit) => emit(
        _shown(
          state.copyWith(
            filter: (
              query: state.filter.query,
              kind: event.kind,
              tagId: event.tagId,
              states: event.states,
            ),
          ),
        ),
      ),
    );
    on<CardBrowserEventFiltersCleared>(
      (event, emit) => emit(_shown(state.copyWith(filter: noCardFilter))),
    );
    on<CardBrowserEventSortChanged>(
      (event, emit) => emit(_shown(state.copyWith(sort: event.sort))),
    );
    on<CardBrowserEventSelectingToggled>(
      (event, emit) => emit(
        state.copyWith(
          selecting: !state.selecting,
          selected: const {},
          anchor: null,
        ),
      ),
    );
    on<CardBrowserEventCardSelected>(_onCardSelected);
    on<CardBrowserEventAllSelected>(
      (event, emit) => emit(
        state.copyWith(
          selected: {for (final each in state.shown) each.card.id},
        ),
      ),
    );
    on<CardBrowserEventAllDeselected>(
      (event, emit) => emit(state.copyWith(selected: const {}, anchor: null)),
    );
    on<CardBrowserEventMoved>((event, emit) async {
      final ids = _selectedInOrder();
      for (final id in ids) {
        _moving[id] = event.studysetId;
      }
      emit(
        _shown(
          state.copyWith(
            cards: _withMoves(state.cards),
            selected: const {},
            anchor: null,
          ),
        ),
      );
      try {
        await _cards.moveTo(event.studysetId, ids);
      } on Object catch (error) {
        log('Moving cards failed', name: 'Browser', error: error);
        emit(state.copyWith(moveFailures: state.moveFailures + 1));
      } finally {
        ids.forEach(_moving.remove);
        if (!isClosed) {
          // Read anew: where they went, or where they were.
          add(const CardBrowserEventRefreshed());
        }
      }
    });
    on<CardBrowserEventTagsAdded>((event, emit) async {
      await _tags.addTags({
        for (final id in state.selected) id: event.tagIds,
      });
    });
    on<CardBrowserEventTagsRemoved>(
      (event, emit) => _tags.removeTags(state.selected, event.tagIds),
    );
    on<CardBrowserEventProgressReset>(
      (event, emit) => _reviews.reset(state.selected, clock.now()),
    );
  }

  final _cardsByStudyset = <String, List<Card>>{};
  var _tagging = Tagging.empty;
  var _schedules = <String, CardSchedule>{};
  var _pending = <String>{};

  /// The cards being moved, by id, with the studyset each goes into.
  final _moving = <String, String>{};

  /// [cards] with those being moved where they go: after the cards of the
  /// studyset they go into where the browser shows it, else left out.
  List<BrowsedCard> _withMoves(List<BrowsedCard> cards) {
    if (_moving.isEmpty) {
      return cards;
    }
    BrowsedCard moved(BrowsedCard each) => (
      card: each.card,
      studysetId: _moving[each.card.id] ?? each.studysetId,
      tags: each.tags,
      schedule: each.schedule,
    );
    return [
      for (final id in _studysetIds) ...[
        for (final each in cards)
          if (each.studysetId == id && !_moving.containsKey(each.card.id)) each,
        for (final each in cards)
          if (_moving[each.card.id] == id) moved(each),
      ],
    ];
  }

  /// What a search looks through in each card, kept while the card and
  /// its tags are the same: thousands of cards, a search at every letter.
  /// A card's content is the same while its heads are (ADR 0003), though a
  /// card read again is another object.
  final _searchTexts =
      <String, ({Set<String> heads, List<Tag> tags, String text})>{};

  /// The key A–Z orders each card by, kept while the card is the same.
  final _alphabeticKeys = <String, ({Set<String> heads, String key})>{};

  /// Whether the schedules are being worked out, and whether to again.
  var _working = false;
  var _workAgain = false;

  Future<void> _onStarted(
    CardBrowserEventStarted event,
    Emitter<CardBrowserState> emit,
  ) async {
    // A change can arrive while the browser closes, when no event may be
    // added any more.
    void refresh() {
      if (!isClosed) {
        add(const CardBrowserEventRefreshed());
      }
    }

    await Future.wait([
      for (final id in _studysetIds)
        emit.onEach(
          _cards.watch(id),
          onData: (cards) {
            _cardsByStudyset[id] = cards;
            refresh();
          },
          onError: (error, _) {
            log('Reading cards failed', name: 'Browser', error: error);
            if (!state.loaded) {
              emit(state.copyWith(failed: true));
            }
          },
        ),
      emit.onEach(
        _tags.watch(),
        onData: (tagging) {
          _tagging = tagging;
          refresh();
        },
        // Without tags the cards still show.
        onError: (_, _) {},
      ),
      emit.onEach(_reviews.changes, onData: (_) => refresh()),
      emit.onEach(
        _deletions.watchPending(),
        onData: (pending) {
          _pending = pending;
          refresh();
        },
      ),
    ]);
  }

  /// Works the cards' schedules out and lists them anew, one run at a time
  /// (a run asked for meanwhile follows once).
  Future<void> _onRefreshed(
    CardBrowserEventRefreshed event,
    Emitter<CardBrowserState> emit,
  ) async {
    if (_working) {
      _workAgain = true;
      return;
    }
    _working = true;
    try {
      do {
        _workAgain = false;
        if (_cardsByStudyset.length < _studysetIds.length) {
          // Not every studyset is read yet.
          continue;
        }
        try {
          _schedules = await _reviews.schedulesOf([
            for (final cards in _cardsByStudyset.values)
              for (final card in cards) card.id,
          ]);
        } on Object catch (error) {
          // Without schedules the cards still show; due sorts last.
          log('Working out schedules failed', name: 'Browser', error: error);
        }
        final cards = [
          for (final id in _studysetIds)
            for (final card in _cardsByStudyset[id] ?? const <Card>[])
              if (!_pending.contains(card.id))
                (
                  card: card,
                  studysetId: id,
                  tags: _tagging.of(card.id),
                  schedule: _schedules[card.id],
                ),
        ];
        final here = {for (final each in cards) each.card.id};
        emit(
          _shown(
            state.copyWith(
              loaded: true,
              failed: false,
              cards: _withMoves(cards),
              // A card gone (deleted, moved elsewhere) is no longer chosen.
              selected: state.selected.intersection(here),
            ),
          ),
        );
      } while (_workAgain && !isClosed);
    } finally {
      _working = false;
    }
  }

  void _onCardSelected(
    CardBrowserEventCardSelected event,
    Emitter<CardBrowserState> emit,
  ) {
    final id = event.cardId;
    final anchor = state.anchor;
    final order = [for (final each in state.shown) each.card.id];
    if (event.range && anchor != null && anchor != id) {
      // Everything from the card chosen before to this one.
      final (from, to) = (order.indexOf(anchor), order.indexOf(id));
      if (from >= 0 && to >= 0) {
        final (start, end) = from < to ? (from, to) : (to, from);
        emit(
          state.copyWith(
            selected: {...state.selected, ...order.sublist(start, end + 1)},
          ),
        );
        return;
      }
    }
    final selected = {...state.selected};
    final chosen = selected.add(id) || !selected.remove(id);
    emit(
      state.copyWith(
        selected: selected,
        anchor: chosen ? id : null,
      ),
    );
  }

  /// The chosen cards, in the order shown.
  List<String> _selectedInOrder() => [
    for (final each in state.shown)
      if (state.selected.contains(each.card.id)) each.card.id,
  ];

  /// [state] with the cards its filter picks, in its order.
  CardBrowserState _shown(CardBrowserState state) {
    final filter = state.filter;
    final matches = queryMatcher(filter.query);
    final now = clock.now();
    final startOfToday = startOfLocalDay(now);
    final picked = [
      for (final each in state.cards)
        if ((filter.kind == null ||
                CardBrowserKind.of(each.card.content) == filter.kind) &&
            (filter.tagId == null ||
                each.tags.any((tag) => tag.id == filter.tagId)) &&
            (filter.states.isEmpty ||
                filter.states.any(
                  (status) => isInState(
                    each,
                    status,
                    now: now,
                    startOfToday: startOfToday,
                  ),
                )) &&
            (matches == null || matches(_searchTextOf(each))))
          each,
    ];
    return state.copyWith(
      shown: sortedCards(
        picked,
        state.sort,
        alphabeticKey: _alphabeticKeyOf,
      ),
    );
  }

  String _searchTextOf(BrowsedCard each) {
    final known = _searchTexts[each.card.id];
    if (known != null &&
        _sameHeads(known.heads, each.card.heads) &&
        _sameTags(known.tags, each.tags)) {
      return known.text;
    }
    final text = searchTextOf(each.card, each.tags);
    _searchTexts[each.card.id] = (
      heads: each.card.heads,
      tags: each.tags,
      text: text,
    );
    return text;
  }

  String _alphabeticKeyOf(Card card) {
    final known = _alphabeticKeys[card.id];
    if (known != null && _sameHeads(known.heads, card.heads)) {
      return known.key;
    }
    final key = alphabeticKeyOf(card);
    _alphabeticKeys[card.id] = (heads: card.heads, key: key);
    return key;
  }

  static bool _sameHeads(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);

  static bool _sameTags(List<Tag> a, List<Tag> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }
}

CardBrowserFilter _withQuery(CardBrowserFilter filter, String query) => (
  query: query,
  kind: filter.kind,
  tagId: filter.tagId,
  states: filter.states,
);

const _keep = Object();

/// The browser: every card read and those shown, how they are picked and
/// ordered, and which are chosen.
final class const CardBrowserState({
  /// Whether the cards were read.
  final bool loaded = false,

  /// Whether reading them failed before they could show.
  final bool failed = false,

  /// Every card of the studysets, in their own order.
  final List<BrowsedCard> cards = const [],

  /// The cards the filter picks, in the sort's order.
  final List<BrowsedCard> shown = const [],
  final CardBrowserFilter filter = noCardFilter,
  final CardBrowserSort sort = CardBrowserSort.manual,

  /// Whether cards are being chosen, and which are.
  final bool selecting = false,
  final Set<String> selected = const {},

  /// The card chosen last on its own, from which a range is chosen.
  final String? anchor,

  /// How many moves failed, the cards shown where they were again: the
  /// screen says so for each.
  final int moveFailures = 0,
}) with Equatable {
  /// Whether a search or a filter narrows the cards.
  bool get isFiltered =>
      filter.query.trim().isNotEmpty ||
      filter.kind != null ||
      filter.tagId != null ||
      filter.states.isNotEmpty;

  /// This state with some fields replaced; [anchor] can be cleared by
  /// passing null on purpose.
  CardBrowserState copyWith({
    bool? loaded,
    bool? failed,
    List<BrowsedCard>? cards,
    List<BrowsedCard>? shown,
    CardBrowserFilter? filter,
    CardBrowserSort? sort,
    bool? selecting,
    Set<String>? selected,
    Object? anchor = _keep,
    int? moveFailures,
  }) => CardBrowserState(
    loaded: loaded ?? this.loaded,
    failed: failed ?? this.failed,
    cards: cards ?? this.cards,
    shown: shown ?? this.shown,
    filter: filter ?? this.filter,
    sort: sort ?? this.sort,
    selecting: selecting ?? this.selecting,
    selected: selected ?? this.selected,
    anchor: identical(anchor, _keep) ? this.anchor : anchor as String?,
    moveFailures: moveFailures ?? this.moveFailures,
  );

  @override
  List<Object?> get props => [
    loaded,
    failed,
    cards,
    shown,
    filter,
    sort,
    selecting,
    selected,
    anchor,
    moveFailures,
  ];
}

/// What happens in the browser.
sealed class const CardBrowserEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The browser opens: follow the cards, tags, reviews and deletions.
final class const CardBrowserEventStarted() extends CardBrowserEvent;

/// Something the cards depend on changed.
final class const CardBrowserEventRefreshed() extends CardBrowserEvent;

/// The person searches for [query].
final class const CardBrowserEventQueryChanged(final String query)
    extends CardBrowserEvent {
  @override
  List<Object?> get props => [query];
}

/// The person filters by [kind], [tagId] and [states] (none: any).
final class const CardBrowserEventFilterChanged({
  final CardBrowserKind? kind,
  final String? tagId,
  final Set<CardStatus> states = const {},
}) extends CardBrowserEvent {
  @override
  List<Object?> get props => [kind, tagId, states];
}

/// The person clears the search and every filter.
final class const CardBrowserEventFiltersCleared() extends CardBrowserEvent;

/// The person orders the cards by [sort].
final class const CardBrowserEventSortChanged(final CardBrowserSort sort)
    extends CardBrowserEvent {
  @override
  List<Object?> get props => [sort];
}

/// The person starts or stops choosing cards.
final class const CardBrowserEventSelectingToggled() extends CardBrowserEvent;

/// The person chooses the card [cardId], or lets it go; with [range],
/// every card from the one chosen before to it.
final class const CardBrowserEventCardSelected(
  final String cardId, {
  final bool range = false,
}) extends CardBrowserEvent {
  @override
  List<Object?> get props => [cardId, range];
}

/// The person chooses every card shown.
final class const CardBrowserEventAllSelected() extends CardBrowserEvent;

/// The person lets every card go.
final class const CardBrowserEventAllDeselected() extends CardBrowserEvent;

/// The person moves the chosen cards into [studysetId].
final class const CardBrowserEventMoved(final String studysetId)
    extends CardBrowserEvent {
  @override
  List<Object?> get props => [studysetId];
}

/// The person gives the chosen cards the tags [tagIds].
final class const CardBrowserEventTagsAdded(final Set<String> tagIds)
    extends CardBrowserEvent {
  @override
  List<Object?> get props => [tagIds];
}

/// The person takes the tags [tagIds] from the chosen cards.
final class const CardBrowserEventTagsRemoved(final Set<String> tagIds)
    extends CardBrowserEvent {
  @override
  List<Object?> get props => [tagIds];
}

/// The person starts the chosen cards afresh, as new.
final class const CardBrowserEventProgressReset() extends CardBrowserEvent;
