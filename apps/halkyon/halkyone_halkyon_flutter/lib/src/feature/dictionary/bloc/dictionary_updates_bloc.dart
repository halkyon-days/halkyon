import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/content/revision_merge.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_updates.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';

/// Which cards are behind their dictionary, and taking the corrections
/// into all of them at once. Without the instance, none are.
class DictionaryUpdatesBloc(final DictionaryUpdates _updates)
    extends Bloc<DictionaryUpdatesEvent, DictionaryUpdatesState> {
  this : super(const DictionaryUpdatesState()) {
    on<DictionaryUpdatesEventChecked>(_onChecked);
    on<DictionaryUpdatesEventTaken>(_onTaken);
  }

  /// The cards last asked about, by what decides it: a list that changed
  /// otherwise (a card studied, tagged, moved) isn't asked about again.
  Set<(String, DictionaryRef?, String?)>? _asked;

  Future<void> _onChecked(
    DictionaryUpdatesEventChecked event,
    Emitter<DictionaryUpdatesState> emit,
  ) async {
    final asked = {
      for (final card in event.cards)
        (card.id, card.content.entry, card.content.entryVersion),
    };
    if (_asked != null &&
        asked.length == _asked!.length &&
        asked.containsAll(_asked!)) {
      return;
    }
    _asked = asked;
    try {
      emit(
        DictionaryUpdatesState(
          behind: await _updates.behind(event.cards, event.languages),
        ),
      );
    } on Object catch (error) {
      log('Asking for corrections failed', name: 'Dictionary', error: error);
      emit(const DictionaryUpdatesState());
    }
  }

  Future<void> _onTaken(
    DictionaryUpdatesEventTaken event,
    Emitter<DictionaryUpdatesState> emit,
  ) async {
    if (state.taking || state.behind.isEmpty) {
      return;
    }
    emit(DictionaryUpdatesState(behind: state.behind, taking: true));
    var taken = 0;
    var toSettle = 0;
    try {
      for (final each in (await _updates.take(state.behind)).values) {
        switch (each) {
          case UpdateTaken.taken:
            taken++;
          case UpdateTaken.toSettle:
            taken++;
            toSettle++;
          case UpdateTaken.none:
            break;
        }
      }
      // The cards change, and are asked about again as they come.
      _asked = null;
      emit(
        DictionaryUpdatesState(outcome: (taken: taken, toSettle: toSettle)),
      );
    } on Object catch (error) {
      log('Taking corrections failed', name: 'Dictionary', error: error);
      _asked = null;
      emit(DictionaryUpdatesState(behind: state.behind, failed: true));
    }
  }
}

/// The cards behind their dictionary, by id, each with its entry as it is
/// now; whether the corrections are being taken; what taking them came to
/// (how many cards took them, how many of those have a conflict to
/// settle), and whether it failed: both just now, cleared by the next
/// state.
final class const DictionaryUpdatesState({
  final Map<String, DictionaryItem> behind = const {},
  final bool taking = false,
  final ({int taken, int toSettle})? outcome,
  final bool failed = false,
}) with Equatable {
  @override
  List<Object?> get props => [behind, taking, outcome, failed];
}

/// What happens to the cards behind their dictionary.
sealed class const DictionaryUpdatesEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The [cards] shown, of a studyset in [languages]: which are behind?
final class const DictionaryUpdatesEventChecked(
  final List<Card> cards,
  final StudysetLanguages languages,
) extends DictionaryUpdatesEvent {
  @override
  List<Object?> get props => [cards, languages];
}

/// The person takes the corrections into every card behind.
final class const DictionaryUpdatesEventTaken() extends DictionaryUpdatesEvent;
