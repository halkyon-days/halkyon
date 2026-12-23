import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/content/pdf_page_ref.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_prompt.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/card_proposals.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// How far proposing cards has come.
enum ProposalStage() {
  /// The assistant is writing them.
  writing,

  /// They are there, to be chosen.
  proposed,

  /// The assistant proposed none.
  none,

  /// The assistant didn't answer.
  failed,
}

/// The cards an assistant proposes, as their sheet shows them (D55).
final class const CardProposalsState({
  final ProposalStage stage = ProposalStage.writing,

  /// The cards proposed, as the person changed them.
  final List<ProposedCard> cards = const [],

  /// Those to be added, by their place in [cards]: every one at first.
  final Set<int> chosen = const {},

  /// Why the assistant didn't answer.
  final AssistantFailed? failure,
}) with Equatable {
  @override
  List<Object?> get props => [stage, cards, chosen, failure];
}

/// Has [_choice] propose flashcards from [_text] (ADR 0021, D55): one
/// question with the one tool, its cards all chosen at first; the person
/// changes them or leaves some out, and those chosen are added to the end
/// of [_studysetId], tied to the page [_source] where they came from one.
/// Nothing of the question is kept: the cards added are what remains.
class CardProposalsCubit({
  required final AssistantRepository _assistants,
  required final CardRepository _cards,
  required final AssistantChoice _choice,

  /// What the cards are to be made from; cut to [maxProposalSource].
  required final String _text,
  required final String _studysetId,
  final PdfPageRef? _source,
}) extends Cubit<CardProposalsState> {
  this : super(const CardProposalsState());

  StreamSubscription<LlmEvent>? _proposing;
  Completer<void>? _proposed;

  /// Asks for cards, anew where some were asked for before.
  Future<void> propose() async {
    _stopProposing();
    emit(const CardProposalsState());
    // Cut by characters, never within one.
    final text = String.fromCharCodes(_text.runes.take(maxProposalSource));
    final done = _proposed = Completer<void>();
    LlmFinished? finished;
    void fail(AssistantFailed failure) {
      if (!isClosed) {
        emit(
          CardProposalsState(stage: ProposalStage.failed, failure: failure),
        );
      }
    }

    _proposing = _assistants
        .ask(
          _choice,
          LlmRequest(
            messages: [
              LlmMessage.user([LlmText(text)]),
            ],
            // At the assistant's own effort, with room for its thinking
            // and every card of a proposal (D63).
            maxOutputTokens: _choice.outputCeilingAt(null),
            system: proposalPrompt(),
            tools: const [proposeCardsTool],
          ),
        )
        .listen(
          (event) {
            if (event case final LlmFinished whole) {
              finished = whole;
            }
          },
          onError: (Object error) {
            _proposing = null;
            fail(switch (error) {
              final AssistantFailed failure => failure,
              _ => const AssistantFailed(AssistantProblem.failed),
            });
            if (!done.isCompleted) {
              done.complete();
            }
          },
          onDone: () {
            _proposing = null;
            switch (finished) {
              case final whole?:
                final cards = proposedCardsOf(whole.message.parts);
                if (!isClosed) {
                  emit(
                    cards.isEmpty
                        ? const CardProposalsState(stage: ProposalStage.none)
                        : CardProposalsState(
                            stage: ProposalStage.proposed,
                            cards: cards,
                            chosen: {for (var i = 0; i < cards.length; i++) i},
                          ),
                  );
                }
              case null:
                fail(const AssistantFailed(AssistantProblem.failed));
            }
            if (!done.isCompleted) {
              done.complete();
            }
          },
          cancelOnError: true,
        );
    await done.future;
  }

  /// Chooses the card at [index], or leaves it out.
  void toggle(int index) {
    final chosen = {...state.chosen};
    if (!chosen.remove(index)) {
      chosen.add(index);
    }
    emit(_with(chosen: chosen));
  }

  /// Changes the card at [index] to [card].
  void edit(int index, ProposedCard card) =>
      emit(_with(cards: [...state.cards]..[index] = card));

  /// Adds the cards chosen, in their order, as front/back cards; how many.
  Future<int> add() async {
    final chosen = [
      for (final (index, card) in state.cards.indexed)
        if (state.chosen.contains(index)) card,
    ];
    await _cards.createAll(_studysetId, [
      for (final card in chosen)
        CardContent(
          front: RichContent.plain(card.front),
          back: RichContent.plain(card.back),
          source: _source,
        ),
    ], origin: assistantCardOrigin);
    return chosen.length;
  }

  CardProposalsState _with({List<ProposedCard>? cards, Set<int>? chosen}) =>
      CardProposalsState(
        stage: state.stage,
        cards: cards ?? state.cards,
        chosen: chosen ?? state.chosen,
        failure: state.failure,
      );

  /// Stops the answer on its way, if any. Its cancelling isn't awaited:
  /// nothing more of it arrives once asked, and a finished stream's cancel
  /// may complete in another zone, never under a widget test's fake clock.
  void _stopProposing() {
    if (_proposing case final proposing?) {
      _proposing = null;
      unawaited(proposing.cancel());
    }
    if (_proposed case final proposed? when !proposed.isCompleted) {
      proposed.complete();
    }
  }

  @override
  Future<void> close() async {
    _stopProposing();
    await super.close();
  }
}
