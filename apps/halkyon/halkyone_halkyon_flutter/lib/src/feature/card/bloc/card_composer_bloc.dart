import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/content/pdf_page_ref.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tagging.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/data/card_drafts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/model/kept_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';

/// Writes a studyset's cards, many in one sitting: new cards on top, the
/// stored ones below, each edited in place. A card is saved when the person
/// leaves it, once it has changed and has everything its type asks for; a
/// card devices changed differently first needs a version chosen for every
/// field in conflict. What isn't saved is kept in the [CardDrafts], where
/// given, and there again as the composer next opens (ADR 0064).
class CardComposerBloc(
  final CardRepository _cards,
  final TagRepository _tags,
  final String _studysetId, {
  final CardDrafts? _drafts,
}) extends Bloc<CardComposerEvent, CardComposerState> {
  this : super(const CardComposerState()) {
    on<CardComposerEventStarted>(_onStarted);
    on<CardComposerEventDraftAdded>(_onDraftAdded);
    on<CardComposerEventChanged>(
      (event, emit) => _update(
        emit,
        event.id,
        (draft) => draft.copyWith(content: event.content),
      ),
    );
    on<CardComposerEventTagsChanged>(
      (event, emit) => _update(
        emit,
        event.id,
        (draft) => draft.copyWith(tagIds: event.tagIds),
      ),
    );
    on<CardComposerEventLookedUp>(_onLookedUp);
    on<CardComposerEventTextAdded>(
      (event, emit) => _update(
        emit,
        event.id,
        (draft) => draft.copyWith(
          content: draft.content.withTextAdded(
            event.text,
            toAnswer: event.toAnswer,
          ),
        ),
      ),
    );
    on<CardComposerEventDiscarded>(_onDiscarded);
    on<CardComposerEventVersionChosen>(
      (event, emit) => _update(
        emit,
        event.id,
        (draft) => draft.copyWith(
          content: draft.content.withField(event.field, event.version),
          resolved: {...draft.resolved, event.field},
        ),
      ),
    );
    on<CardComposerEventCleared>(
      (event, emit) => _update(
        emit,
        event.id,
        (draft) => draft.copyWith(
          content: CardContent.empty().withField(
            CardField.type,
            draft.content.type,
          ),
        ),
      ),
    );
    on<CardComposerEventDuplicated>(_onDuplicated);
    on<CardComposerEventLeft>(_onLeft);
    on<CardComposerEventDeleted>(_onDeleted);
    on<CardComposerEventPinToggled>(
      (event, emit) => emit(
        state.copyWith(
          pins: state.pins.contains(event.pin)
              ? ({...state.pins}..remove(event.pin))
              : {...state.pins, event.pin},
        ),
      ),
    );
  }

  /// The stored cards, by id, as last read.
  var _stored = <String, Card>{};

  /// The drafts kept from before that were brought back, until what the
  /// composer never got to save of them is.
  final _broughtBack = <String>{};
  var _tagsRead = false;

  /// The studyset the cards are written in.
  String get studysetId => _studysetId;

  /// An id for a new card.
  String newDraftId() => _cards.newId();

  /// Writes what isn't saved to the device now; whether all of it is kept
  /// there.
  Future<bool> keepUnsaved() async => await _drafts?.flush() ?? false;

  @override
  void onChange(Change<CardComposerState> change) {
    super.onChange(change);
    final drafts = _drafts;
    if (drafts == null || !change.nextState.loaded) {
      return;
    }
    final keys = <String>{};
    for (final draft in change.nextState.items) {
      if (draft.isUnsaved) {
        final card = _keptOf(draft);
        keys.add(card.key);
        drafts.keep(card);
      }
    }
    for (final draft in change.currentState.items) {
      if (draft.isUnsaved) {
        final key = draft.cardId ?? draft.id;
        // A stored card gone from the list may have moved to another
        // studyset.
        if (!keys.contains(key) &&
            (draft.cardId == null || change.nextState.byId(draft.id) != null)) {
          drafts.drop(key);
        }
      }
    }
  }

  @override
  Future<void> close() async {
    await super.close();
    await _drafts?.flush();
  }

  Future<void> _onStarted(
    CardComposerEventStarted event,
    Emitter<CardComposerState> emit,
  ) async {
    await Future.wait([
      emit.forEach(
        _cards.watch(_studysetId),
        onData: (cards) {
          _stored = {for (final card in cards) card.id: card};
          return _savingBroughtBack(_withStored(cards));
        },
        onError: (error, _) {
          log('Reading cards failed', name: 'Composer', error: error);
          return state;
        },
      ),
      emit.forEach(
        _tags.watch(),
        onData: (tagging) => _savingBroughtBack(_withTagging(tagging)),
        // Without tags the cards can still be written.
        onError: (_, _) => state,
      ),
    ]);
  }

  KeptCard _keptOf(CardDraft draft) => KeptCard(
    id: draft.id,
    studysetId: _studysetId,
    cardId: draft.cardId,
    content: draft.content,
    base: draft.base,
    tagIds: draft.tagIds,
    savedTagIds: draft.savedTagIds,
    newTagNames: draft.newTagNames,
    resolved: draft.resolved,
  );

  KeptCard? _keptNew(String id) =>
      _drafts?.newIn(_studysetId).where((kept) => kept.id == id).firstOrNull;

  /// The new card [kept] from before, as a draft.
  CardDraft _broughtBackNew(KeptCard kept) => _broughtBackAs(
    CardDraft(
      id: kept.id,
      content: kept.content,
      saved: CardContent.empty(),
      tagIds: kept.tagIds,
      savedTagIds: const {},
      newTagNames: kept.newTagNames,
    ),
  );

  /// [stored], the draft of [card] as stored, with the edit kept of it from
  /// before, if any. The edit goes on from the revisions it started from; a
  /// conflict among those is settled first, unless it was elsewhere.
  CardDraft _withKeptEdit(CardDraft stored, Card card) {
    final edit = _drafts?.editOf(card.id);
    // A new card may be stored although its saving was cut off.
    final isNew = edit == null;
    final kept = edit ?? _keptNew(card.id);
    if (kept == null) {
      return stored;
    }
    final conflicts = kept.base.length > 1 || _sameSet(kept.base, card.heads)
        ? card.conflicts
        : const <CardField, List<Object?>>{};
    final edited = stored.copyWith(
      content: kept.content,
      base: isNew ? card.heads : kept.base,
      tagIds: kept.tagIds,
      savedTagIds: kept.savedTagIds,
      newTagNames: kept.newTagNames,
      conflicts: conflicts,
      resolved: kept.resolved.intersection(conflicts.keys.toSet()),
    );
    if (!edited.isDirty) {
      _drafts?.drop(kept.key);
      return stored;
    }
    return _broughtBackAs(edited);
  }

  CardDraft _broughtBackAs(CardDraft draft) {
    _broughtBack.add(draft.id);
    final brought = draft.copyWith(
      status: draft.canSave
          ? CardDraftStatus.dirty
          : CardDraftStatus.unfinished,
    );
    return _tagsRead ? _tagged(brought, state.tagging) : brought;
  }

  /// [state], saving what was brought back complete: the composer never got
  /// to (the app ended before, or saving failed).
  CardComposerState _savingBroughtBack(CardComposerState state) {
    if (state.loaded && _tagsRead) {
      for (final id in _broughtBack) {
        if (state.byId(id)?.canSave ?? false) {
          add(CardComposerEventLeft(id));
        }
      }
      _broughtBack.clear();
    }
    return state;
  }

  /// [stored], with the empty explanation and hints [shown] holds and
  /// [stored] doesn't: a field just added and not written in yet is never
  /// saved, and stays on screen when the stored card comes again (the
  /// window left and come back to saves the card; the developer's,
  /// 1 Dec 2026).
  static CardContent _keepingBlanks(CardContent stored, CardContent shown) {
    var content = stored;
    if (stored.explanation == null && (shown.explanation?.isBlank ?? false)) {
      content = content.withField(CardField.explanation, shown.explanation);
    }
    final written = [
      for (final hint in shown.hints)
        if (!hint.isBlank) hint,
    ];
    if (written.length < shown.hints.length &&
        written.length == stored.hints.length &&
        [
          for (var i = 0; i < written.length; i++)
            written[i] == stored.hints[i],
        ].every((same) => same)) {
      content = content.copyWith(hints: shown.hints);
    }
    return content;
  }

  /// The state with the stored [cards]: drafts of cards not yet in it are
  /// added, those gone (deleted, here or elsewhere) dropped, and the others
  /// take the stored version as their baseline. Those the person hasn't
  /// changed take it whole: content, conflicts, and the revisions it came
  /// from. A changed one keeps the revisions it started from until it is
  /// saved, so its save stands beside what another device wrote meanwhile
  /// and merges with it per side, rather than replacing it unseen.
  CardComposerState _withStored(List<Card> cards) {
    final byId = {for (final draft in state.items) draft.cardId: draft};
    // A new card on its way is stored as itself.
    final saved = {
      for (final draft in state.drafts) draft.cardId ?? draft.id,
    };
    CardDraft updated(CardDraft? draft, Card card) {
      if (draft == null) {
        final tagIds = {
          for (final tag in state.tagging.of(card.id)) tag.id,
        };
        return _withKeptEdit(
          CardDraft(
            id: card.id,
            cardId: card.id,
            content: card.content,
            saved: card.content,
            base: card.heads,
            tagIds: tagIds,
            savedTagIds: tagIds,
            conflicts: card.conflicts,
            madeByAssistant: card.madeByAssistant,
          ),
          card,
        );
      }
      // On its way, the stored cards may show it already; whether it got
      // there, and its baseline, is for its saving to say.
      if (draft.status == CardDraftStatus.saving) {
        return draft;
      }
      if (draft.isDirty) {
        return draft.copyWith(
          saved: card.content,
          madeByAssistant: card.madeByAssistant,
        );
      }
      return draft.copyWith(
        saved: card.content,
        content: _keepingBlanks(card.content, draft.content),
        base: card.heads,
        conflicts: card.conflicts,
        madeByAssistant: card.madeByAssistant,
      );
    }

    final stored = {for (final card in cards) card.id};
    return state.copyWith(
      loaded: true,
      drafts: [
        for (final draft in state.drafts)
          if (draft.cardId == null || stored.contains(draft.cardId))
            switch (draft.cardId) {
              final id? => updated(draft, _stored[id]!),
              null => draft,
            },
        if (!state.loaded)
          for (final kept in _drafts?.newIn(_studysetId) ?? const <KeptCard>[])
            if (!stored.contains(kept.id)) _broughtBackNew(kept),
      ],
      existing: [
        for (final card in cards)
          if (!saved.contains(card.id)) updated(byId[card.id], card),
      ],
    );
  }

  /// The state with the person's [tagging]: cards the person hasn't given
  /// other tags take their stored ones, and tags a card waits for that now
  /// exist are its own.
  CardComposerState _withTagging(Tagging tagging) {
    _tagsRead = true;
    return state.copyWith(
      tagging: tagging,
      drafts: [for (final draft in state.drafts) _tagged(draft, tagging)],
      existing: [for (final draft in state.existing) _tagged(draft, tagging)],
    );
  }

  CardDraft _tagged(CardDraft draft, Tagging tagging) {
    final id = draft.cardId;
    // A tag may have gone while the draft was kept.
    final tagIds = _broughtBack.contains(draft.id)
        ? {
            for (final id in draft.tagIds)
              if (tagging.byId(id) != null) id,
          }
        : draft.tagIds;
    if (id == null) {
      return _withExisting(draft.copyWith(tagIds: tagIds), tagging);
    }
    final stored = {for (final tag in tagging.of(id)) tag.id};
    final unchanged = _sameSet(draft.tagIds, draft.savedTagIds);
    return _withExisting(
      draft.copyWith(
        savedTagIds: stored,
        tagIds: unchanged ? stored : tagIds,
      ),
      tagging,
    );
  }

  void _onDraftAdded(
    CardComposerEventDraftAdded event,
    Emitter<CardComposerState> emit,
  ) {
    // A new card takes the type of the one written before, and what is
    // pinned of it, as Anki's sticky fields do.
    final previous = state.byId(event.after);
    var content = CardContent.empty();
    var tagIds = <String>{};
    var newTagNames = <String>[];
    if (previous != null) {
      final from = previous.content;
      content = content.withField(CardField.type, from.type);
      if (state.pins.contains(CardPin.front)) {
        content = content.withField(CardField.front, from.front);
      }
      if (state.pins.contains(CardPin.answer)) {
        for (final field in [
          CardField.back,
          CardField.answers,
          CardField.reading,
          CardField.meanings,
          CardField.matching,
          CardField.map,
        ]) {
          content = content.withField(field, from[field]);
        }
      }
      if (state.pins.contains(CardPin.tags)) {
        tagIds = {...previous.tagIds};
        newTagNames = [...previous.newTagNames];
      }
    }
    if (event.source case final source?) {
      content = content.copyWith(source: source);
    }
    for (final name in event.tagNames) {
      if (!newTagNames.contains(name)) {
        newTagNames.add(name);
      }
    }
    emit(
      state.copyWith(
        drafts: [
          _withStatus(
            _withExisting(
              CardDraft(
                id: event.id,
                content: content,
                saved: CardContent.empty(),
                tagIds: tagIds,
                savedTagIds: const {},
                newTagNames: newTagNames,
              ),
              state.tagging,
            ),
          ),
          ...state.drafts,
        ],
      ),
    );
  }

  void _onDuplicated(
    CardComposerEventDuplicated event,
    Emitter<CardComposerState> emit,
  ) {
    final source = state.byId(event.sourceId);
    if (source == null) {
      return;
    }
    emit(
      state.copyWith(
        drafts: [
          _withStatus(
            CardDraft(
              id: event.newId,
              content: source.content,
              saved: CardContent.empty(),
              tagIds: source.tagIds,
              savedTagIds: const {},
              newTagNames: source.newTagNames,
            ),
          ),
          ...state.drafts,
        ],
      ),
    );
  }

  /// The card takes the word, and its tags in place of those another word
  /// brought (a level, a word class), the person's own staying. Tags that
  /// don't exist yet wait on the card by name until it is saved, so a word
  /// looked up and then replaced, or a card never saved, leaves none behind.
  void _onLookedUp(
    CardComposerEventLookedUp event,
    Emitter<CardComposerState> emit,
  ) => _update(emit, event.id, (draft) {
    final tagging = state.tagging;
    return _withExisting(
      draft.copyWith(
        content: event.content,
        tagIds: {
          for (final id in draft.tagIds)
            if (!isDictionaryTagName(tagging.byId(id)?.name ?? '')) id,
        },
        newTagNames: event.tagNames,
      ),
      tagging,
    );
  });

  /// A new card goes; a stored one is as stored again, its tags too.
  void _onDiscarded(
    CardComposerEventDiscarded event,
    Emitter<CardComposerState> emit,
  ) {
    final draft = state.byId(event.id);
    if (draft == null || draft.status == CardDraftStatus.saving) {
      return;
    }
    if (draft.cardId == null) {
      emit(
        state.copyWith(
          drafts: [
            for (final each in state.drafts)
              if (each.id != draft.id) each,
          ],
        ),
      );
      return;
    }
    _update(
      emit,
      draft.id,
      (d) => d.copyWith(
        content: d.saved,
        tagIds: d.savedTagIds,
        newTagNames: const [],
        resolved: const {},
      ),
    );
  }

  Future<void> _onLeft(
    CardComposerEventLeft event,
    Emitter<CardComposerState> emit,
  ) async {
    final draft = state.byId(event.id);
    if (draft == null || draft.status == CardDraftStatus.saving) {
      return;
    }
    if (!draft.canSave) {
      if (draft.isDirty) {
        _update(
          emit,
          draft.id,
          (d) => d.copyWith(status: CardDraftStatus.unfinished),
        );
      }
      await _drafts?.flush();
      return;
    }
    final content = draft.content.normalized;
    final kept = _keptOf(draft);
    _drafts?.saving(kept);
    _update(emit, draft.id, (d) => d.copyWith(status: CardDraftStatus.saving));
    // The tags it waits for are made as it is saved.
    final made = <String, String>{};
    try {
      for (final name in draft.newTagNames) {
        made[name] = await _tags.create(name);
      }
      final tagIds = {...draft.tagIds, ...made.values};
      final String cardId;
      var base = draft.base;
      if (draft.cardId case final id?) {
        cardId = id;
        // On top of the revisions it started from: all heads once the
        // person chose a version of every field in conflict.
        if (content != draft.saved.normalized || draft.conflicts.isNotEmpty) {
          base = {await _cards.saveEdit(id, content, basedOn: draft.base)};
        }
      } else {
        // As itself where it is kept, so that kept from a saving the app's
        // end cut off it is the same card, not a second one.
        cardId = await _cards.create(
          _studysetId,
          content,
          id: _drafts == null ? null : draft.id,
        );
        base = await _cards.headsOf(cardId);
      }
      if (!_sameSet(tagIds, draft.savedTagIds)) {
        await _tags.setTagsOf(cardId, tagIds);
      }
      _drafts?.saved(kept);
      // The stored card may have come in while it was saved: the draft
      // holds it now.
      emit(
        state.copyWith(
          existing: [
            for (final each in state.existing)
              if (each.cardId != cardId || each.id == draft.id) each,
          ],
        ),
      );
      _update(emit, draft.id, (d) {
        // Tags made for names it still waits for are its own now.
        final waiting = [
          for (final name in d.newTagNames)
            if (!made.containsKey(name)) name,
        ];
        final now = {
          ...d.tagIds,
          for (final name in d.newTagNames) ?made[name],
        };
        return d.copyWith(
          cardId: cardId,
          saved: content,
          // What a change made while saving builds on.
          base: base,
          tagIds: now,
          savedTagIds: tagIds,
          newTagNames: waiting,
          resolved: const {},
          savedHere: true,
          // Changed again while saving, it waits for the next leaving.
          status:
              d.content.normalized == content &&
                  _sameSet(now, tagIds) &&
                  waiting.isEmpty
              ? CardDraftStatus.saved
              : CardDraftStatus.dirty,
        );
      });
    } on Object catch (error) {
      log('Saving a card failed', name: 'Composer', error: error);
      _drafts?.notSaved(kept);
      _update(
        emit,
        draft.id,
        (d) => d.copyWith(status: CardDraftStatus.failed),
      );
    }
  }

  Future<void> _onDeleted(
    CardComposerEventDeleted event,
    Emitter<CardComposerState> emit,
  ) async {
    final draft = state.byId(event.id);
    if (draft == null) {
      return;
    }
    _drafts?.drop(draft.cardId ?? draft.id);
    emit(
      state.copyWith(
        drafts: [
          for (final each in state.drafts)
            if (each.id != draft.id) each,
        ],
        existing: [
          for (final each in state.existing)
            if (each.id != draft.id) each,
        ],
      ),
    );
    if (_stored[draft.cardId] case final card?) {
      await _cards.delete(card);
    }
  }

  /// Replaces the draft [id] with what [change] makes of it, and works out
  /// its status anew unless [change] set one.
  void _update(
    Emitter<CardComposerState> emit,
    String id,
    CardDraft Function(CardDraft draft) change,
  ) {
    CardDraft apply(CardDraft draft) {
      if (draft.id != id) {
        return draft;
      }
      final changed = change(draft);
      return changed.status != draft.status ? changed : _withStatus(changed);
    }

    emit(
      state.copyWith(
        drafts: state.drafts.map(apply).toList(),
        existing: state.existing.map(apply).toList(),
      ),
    );
  }
}

/// [draft] with its status worked out from its content, but while saving.
CardDraft _withStatus(CardDraft draft) => draft.copyWith(
  status: switch (draft.status) {
    CardDraftStatus.saving => CardDraftStatus.saving,
    CardDraftStatus.unfinished when draft.isDirty && !draft.canSave =>
      CardDraftStatus.unfinished,
    _ when draft.isDirty => CardDraftStatus.dirty,
    _ when draft.savedHere => CardDraftStatus.saved,
    _ => CardDraftStatus.clean,
  },
);

/// [draft] with the tags it waits for that exist in [tagging] as its own.
CardDraft _withExisting(CardDraft draft, Tagging tagging) {
  if (draft.newTagNames.isEmpty) {
    return draft;
  }
  final found = {
    for (final name in draft.newTagNames) ?tagging.named(name)?.id,
  };
  return draft.copyWith(
    tagIds: {...draft.tagIds, ...found},
    newTagNames: [
      for (final name in draft.newTagNames)
        if (tagging.named(name) == null) name,
    ],
  );
}

bool _sameSet(Set<String> a, Set<String> b) =>
    a.length == b.length && a.containsAll(b);

/// How a card in the composer stands.
enum CardDraftStatus() {
  /// Not changed: new and untouched, or as stored.
  clean,

  /// Changed and not saved yet: incomplete, or not left yet.
  dirty,

  /// Left before it could be saved, and not finished since: incomplete, or
  /// in conflict.
  unfinished,

  /// Being saved.
  saving,

  /// Saved as it is now.
  saved,

  /// Saving failed; leaving it again tries anew.
  failed,
}

/// What a new card takes over from the card written before it.
enum CardPin() {
  /// The front.
  front,

  /// The answer: the back, the answers, the reading and meanings, the
  /// matching, the map.
  answer,

  /// The tags.
  tags,
}

/// A card as the composer holds it: a new one or a stored one, with the
/// person's changes.
final class const CardDraft({
  /// The draft's own id: a stored card's id, or one made for a new card.
  required final String id,

  /// The content as the person has it now.
  required final CardContent content,

  /// The content as stored; empty for a new card.
  required final CardContent saved,

  /// The revisions the person's content started from, which its next save
  /// replaces; empty for a new card.
  final Set<String> base = const {},

  /// The ids of the tags the person gave it.
  required final Set<String> tagIds,

  /// The ids of the tags it has as stored.
  required final Set<String> savedTagIds,

  /// The stored card's id; null until a new card is saved.
  final String? cardId,

  /// How it stands.
  final CardDraftStatus status = CardDraftStatus.clean,

  /// The fields devices changed differently, with every version.
  final Map<CardField, List<Object?>> conflicts = const {},

  /// The fields in conflict the person chose a version for.
  final Set<CardField> resolved = const {},

  /// Whether it was saved in this sitting.
  final bool savedHere = false,

  /// The names of tags it is to have that don't exist yet (a word's level
  /// and word class, looked up): they are made when it is saved.
  final List<String> newTagNames = const [],

  /// Whether the stored card is an assistant's that nobody edited
  /// (`Card.madeByAssistant`).
  final bool madeByAssistant = false,
}) with Equatable {
  /// The fields in conflict still waiting for a version.
  Set<CardField> get unresolved => conflicts.keys.toSet().difference(resolved);

  /// What the person wrote in the fields in conflict in place of any of
  /// their versions.
  Map<CardField, Object?> get written => {
    for (final field in unresolved)
      if (!conflicts[field]!.contains(content[field])) field: content[field],
  };

  /// Whether it holds what isn't stored, going by its status.
  bool get isUnsaved => switch (status) {
    CardDraftStatus.clean || CardDraftStatus.saved => false,
    CardDraftStatus.dirty ||
    CardDraftStatus.unfinished ||
    CardDraftStatus.saving ||
    CardDraftStatus.failed => true,
  };

  /// Whether it differs from what is stored, or settles a conflict; a new
  /// card, whether it holds anything, whatever its type.
  bool get isDirty => switch (cardId) {
    null => !content.isBlank || tagIds.isNotEmpty || newTagNames.isNotEmpty,
    _ =>
      content.normalized != saved.normalized ||
          !_sameSet(tagIds, savedTagIds) ||
          newTagNames.isNotEmpty ||
          (conflicts.isNotEmpty && unresolved.isEmpty),
  };

  /// Whether leaving it saves it: changed, every conflict settled, and
  /// complete; a stored card whose content is as stored (its tags changed,
  /// say) needn't be, as its content isn't written.
  bool get canSave =>
      isDirty &&
      unresolved.isEmpty &&
      (content.isComplete ||
          (cardId != null && content.normalized == saved.normalized));

  /// This draft with some fields replaced.
  CardDraft copyWith({
    CardContent? content,
    CardContent? saved,
    Set<String>? base,
    Set<String>? tagIds,
    Set<String>? savedTagIds,
    String? cardId,
    CardDraftStatus? status,
    Map<CardField, List<Object?>>? conflicts,
    Set<CardField>? resolved,
    bool? savedHere,
    List<String>? newTagNames,
    bool? madeByAssistant,
  }) => CardDraft(
    id: id,
    content: content ?? this.content,
    saved: saved ?? this.saved,
    base: base ?? this.base,
    tagIds: tagIds ?? this.tagIds,
    savedTagIds: savedTagIds ?? this.savedTagIds,
    cardId: cardId ?? this.cardId,
    status: status ?? this.status,
    conflicts: conflicts ?? this.conflicts,
    resolved: resolved ?? this.resolved,
    savedHere: savedHere ?? this.savedHere,
    newTagNames: newTagNames ?? this.newTagNames,
    madeByAssistant: madeByAssistant ?? this.madeByAssistant,
  );

  @override
  List<Object?> get props => [
    id,
    content,
    saved,
    base,
    tagIds,
    savedTagIds,
    cardId,
    status,
    conflicts,
    resolved,
    savedHere,
    newTagNames,
    madeByAssistant,
  ];
}

/// How the composer's saving stands as a whole, for its title.
enum CardComposerSaving() {
  /// Nothing saved yet in this sitting.
  idle,

  /// A card is being saved.
  saving,

  /// A card's last save failed.
  failed,

  /// Everything is saved.
  saved,
}

/// The composer: the new cards, newest first, then the stored ones in
/// order.
final class const CardComposerState({
  /// The new cards of this sitting, newest first.
  final List<CardDraft> drafts = const [],

  /// The stored cards, in order, but for those [drafts] hold.
  final List<CardDraft> existing = const [],

  /// Whether the stored cards were read.
  final bool loaded = false,

  /// The person's tags.
  final Tagging tagging = Tagging.empty,

  /// What new cards take over from the card written before.
  final Set<CardPin> pins = const {},
}) with Equatable {
  /// Every card, as the stack shows them.
  List<CardDraft> get items => [...drafts, ...existing];

  /// The regions the map questions point at, which a map opens around.
  Set<String> get mapRegions => {
    for (final draft in items) ?draft.content.mapRegion,
  };

  /// The draft [id], or null.
  CardDraft? byId(String? id) =>
      items.where((draft) => draft.id == id).firstOrNull;

  /// The cards that leaving the composer now would lose: changed but not
  /// saved, incomplete or failed.
  int get unsaved => items
      .where(
        (draft) =>
            draft.status == CardDraftStatus.failed ||
            (draft.isDirty && draft.status != CardDraftStatus.saving),
      )
      .length;

  /// How saving stands as a whole.
  CardComposerSaving get saving {
    if (items.any((draft) => draft.status == CardDraftStatus.saving)) {
      return CardComposerSaving.saving;
    }
    if (items.any((draft) => draft.status == CardDraftStatus.failed)) {
      return CardComposerSaving.failed;
    }
    if (items.any((draft) => draft.status == CardDraftStatus.saved)) {
      return CardComposerSaving.saved;
    }
    return CardComposerSaving.idle;
  }

  /// This state with some fields replaced.
  CardComposerState copyWith({
    List<CardDraft>? drafts,
    List<CardDraft>? existing,
    bool? loaded,
    Tagging? tagging,
    Set<CardPin>? pins,
  }) => CardComposerState(
    drafts: drafts ?? this.drafts,
    existing: existing ?? this.existing,
    loaded: loaded ?? this.loaded,
    tagging: tagging ?? this.tagging,
    pins: pins ?? this.pins,
  );

  @override
  List<Object?> get props => [drafts, existing, loaded, tagging, pins];
}

/// What happens in the composer.
sealed class const CardComposerEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The composer opens: follow the studyset's cards and the tags.
final class const CardComposerEventStarted() extends CardComposerEvent;

/// Add a new card [id] on top, after the card [after] the person was on.
final class const CardComposerEventDraftAdded(
  /// The new card's draft id.
  final String id, {

  /// The draft the person was on, whose type and pinned fields it takes.
  final String? after,

  /// The page of a PDF it is written from.
  final PdfPageRef? source,

  /// Tags it is to have by name, made if need be once it is saved: the
  /// chapter of a PDF it is written from.
  final List<String> tagNames = const [],
}) extends CardComposerEvent {
  @override
  List<Object?> get props => [id, after, source, tagNames];
}

/// Text taken from elsewhere (a PDF's selection) goes after the card
/// [id]'s front, or after its answer ([CardContent.withTextAdded]).
final class const CardComposerEventTextAdded(
  /// The draft's id.
  final String id, {

  /// The text.
  required final String text,

  /// Whether it goes to the answer rather than the front.
  required final bool toAnswer,
}) extends CardComposerEvent {
  @override
  List<Object?> get props => [id, text, toAnswer];
}

/// Leave the card [id] unsaved: a new one goes, a stored one is as stored
/// again.
final class const CardComposerEventDiscarded(
  /// The draft's id.
  final String id,
) extends CardComposerEvent {
  @override
  List<Object?> get props => [id];
}

/// The person changed the card [id] to [content].
final class const CardComposerEventChanged(
  /// The draft's id.
  final String id,

  /// Its content now.
  final CardContent content,
) extends CardComposerEvent {
  @override
  List<Object?> get props => [id, content];
}

/// The person chose the tags [tagIds] for the card [id].
final class const CardComposerEventTagsChanged(
  /// The draft's id.
  final String id,

  /// The ids of the tags chosen.
  final Set<String> tagIds,
) extends CardComposerEvent {
  @override
  List<Object?> get props => [id, tagIds];
}

/// The person looked a word up for the card [id]: it is now [content], and
/// gets the tags named [tagNames] in place of those a word brought.
final class const CardComposerEventLookedUp(
  /// The draft's id.
  final String id,

  /// Its content with the word.
  final CardContent content,

  /// The word's tags, by name.
  final List<String> tagNames,
) extends CardComposerEvent {
  @override
  List<Object?> get props => [id, content, tagNames];
}

/// For a field devices changed differently, the person keeps [version].
final class const CardComposerEventVersionChosen(
  /// The draft's id.
  final String id,

  /// The field in conflict.
  final CardField field,

  /// The version to keep.
  final Object? version,
) extends CardComposerEvent {
  @override
  List<Object?> get props => [id, field, version];
}

/// Empty the card [id]'s fields, keeping its type.
final class const CardComposerEventCleared(
  /// The draft's id.
  final String id,
) extends CardComposerEvent {
  @override
  List<Object?> get props => [id];
}

/// Copy the card [sourceId] into a new card [newId] on top.
final class const CardComposerEventDuplicated(
  /// The draft copied.
  final String sourceId,

  /// The copy's draft id.
  final String newId,
) extends CardComposerEvent {
  @override
  List<Object?> get props => [sourceId, newId];
}

/// The person left the card [id]: save it if it can be.
final class const CardComposerEventLeft(
  /// The draft's id.
  final String id,
) extends CardComposerEvent {
  @override
  List<Object?> get props => [id];
}

/// Delete the card [id]; the person has confirmed it where it mattered.
final class const CardComposerEventDeleted(
  /// The draft's id.
  final String id,
) extends CardComposerEvent {
  @override
  List<Object?> get props => [id];
}

/// Pin [pin] for new cards, or unpin it.
final class const CardComposerEventPinToggled(
  /// What to pin.
  final CardPin pin,
) extends CardComposerEvent {
  @override
  List<Object?> get props => [pin];
}
