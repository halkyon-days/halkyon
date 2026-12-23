import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';

/// A word of the studyset that uses a character studied: its card, the
/// studyset it is in, and what it holds.
typedef ExampleWord = ({String cardId, String studysetId, CardContent content});

/// How many words a character's answer shows at most.
const maxExampleWords = 5;

/// The words of [words] that use [character], up to [maxExampleWords], in
/// their order; [exceptId] (the character's own card) left out.
List<ExampleWord> exampleWordsOf(
  String character,
  Iterable<ExampleWord> words, {
  String? exceptId,
}) => character.isEmpty
    ? const []
    : [
        for (final word in words)
          if (word.cardId != exceptId &&
              word.content.type == CardType.vocabulary &&
              word.content.front.plainText.contains(character))
            word,
      ].take(maxExampleWords).toList();
