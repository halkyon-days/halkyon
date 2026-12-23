import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/example_word.dart';

/// A card [id] of the type [type] whose front is [front].
ExampleWord word(
  String id,
  String front, {
  CardType type = CardType.vocabulary,
}) => (
  cardId: id,
  studysetId: 'japanese',
  content: CardContent(
    type: type,
    front: RichContent.plain(front),
    back: RichContent.empty(),
  ),
);

void main() {
  test('the words written with a character, in their order', () {
    final words = [
      word('1', '食べる'),
      word('2', '猫'),
      word('3', '食事'),
    ];

    expect(
      [
        for (final found in exampleWordsOf('食', words)) found.cardId,
      ],
      ['1', '3'],
    );
  });

  test('neither the character itself nor anything but words', () {
    final words = [
      word('kanji', '食', type: CardType.character),
      word('own', '食'),
      word('plain', '食', type: CardType.frontBack),
    ];

    expect(exampleWordsOf('食', words, exceptId: 'own'), isEmpty);
  });

  test('at most five', () {
    final words = [for (var i = 0; i < 8; i++) word('$i', '食$i')];

    expect(exampleWordsOf('食', words), hasLength(maxExampleWords));
    expect(maxExampleWords, 5);
  });

  test('none for a card without a character', () {
    expect(exampleWordsOf('', [word('1', '食べる')]), isEmpty);
  });
}
