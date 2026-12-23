import 'package:equatable/equatable.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// A flashcard an assistant proposes from a text (ADR 0021, D55): its front
/// and its back as plain text, which the person may change before adding
/// it, or leave out.
final class const ProposedCard({
  /// The question, or the term.
  required final String front,

  /// The answer.
  required final String back,
}) with Equatable {
  /// How long a side is at most; what the model writes beyond is cut.
  static const maxSideLength = 500;

  @override
  List<Object?> get props => [front, back];
}

/// How many cards one proposal holds at most.
const maxProposedCards = 30;

/// How much of a text goes to the assistant at most, in characters: a long
/// note, or a page of a PDF, is cut there.
const maxProposalSource = 12000;

/// The one tool an assistant proposes cards with, which it is told to call
/// once: the protocols can't be made to call it (halkyone_llm has no tool
/// choice), so an answer without the call proposes none.
const proposeCardsTool = LlmTool(
  name: 'propose_cards',
  description:
      'Proposes flashcards to the person, who chooses which to add. Call it '
      'once, with every card.',
  inputSchema: {
    'type': 'object',
    'properties': {
      'cards': {
        'type': 'array',
        'maxItems': maxProposedCards,
        'items': {
          'type': 'object',
          'properties': {
            'front': {
              'type': 'string',
              'description': 'The question, or the term.',
            },
            'back': {'type': 'string', 'description': 'The answer.'},
          },
          'required': ['front', 'back'],
        },
      },
    },
    'required': ['cards'],
  },
);

/// The cards [parts] of the model's turn propose: those of its call of
/// [proposeCardsTool], at most [maxProposedCards], each side cut to
/// [ProposedCard.maxSideLength], those without both sides left out; none
/// without the call.
List<ProposedCard> proposedCardsOf(List<LlmPart> parts) {
  for (final part in parts) {
    if (part
        case LlmToolCall(
          :final name,
          input: {'cards': final List<Object?> cards},
        )
        when name == proposeCardsTool.name) {
      return [
        for (final card in cards)
          if (card
              case {
                'front': final String front,
                'back': final String back,
              }
              when front.trim().isNotEmpty && back.trim().isNotEmpty)
            ProposedCard(front: _cut(front.trim()), back: _cut(back.trim())),
      ].take(maxProposedCards).toList();
    }
  }
  return const [];
}

String _cut(String side) => side.length <= ProposedCard.maxSideLength
    ? side
    : '${side.substring(0, ProposedCard.maxSideLength - 1)}…';
