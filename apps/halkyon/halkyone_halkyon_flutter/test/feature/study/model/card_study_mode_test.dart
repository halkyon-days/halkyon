import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_study_mode.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';

void main() {
  const writing = StudyOptions(writeByHand: true);

  CardContent word(String front) => CardContent(
    type: CardType.vocabulary,
    front: RichContent.plain(front),
    back: RichContent.empty(),
    meanings: const ['a meaning'],
  );

  test('written by hand: words and characters of scripts whose strokes are '
      'drawn, not words of alphabets', () {
    expect(writtenByHand(word('食べる'), writing), isTrue);
    expect(writtenByHand(word('学习'), writing), isTrue);
    expect(writtenByHand(word('학교'), writing), isTrue);
    expect(writtenByHand(word('das Haus'), writing), isFalse);
    expect(writtenByHand(word('σπίτι'), writing), isFalse);
    expect(
      writtenByHand(
        CardContent(
          type: CardType.character,
          front: RichContent.plain('Β β'),
          back: RichContent.empty(),
          meanings: const ['v'],
        ),
        writing,
      ),
      isFalse,
    );
    expect(writtenByHand(word('食べる'), const StudyOptions()), isFalse);
  });

  // ADR 0081, D3: the progress counts a card on its facts kept, not its
  // content read anew.
  test("a card's study facts give the mode its content gives, under every "
      'study option', () {
    CardContent of(CardType type, String front) => CardContent(
      type: type,
      front: RichContent.plain(front),
      back: RichContent.plain('back'),
      meanings: const ['a meaning'],
    );
    final contents = [
      word('食べる'),
      word('das Haus'),
      word(''),
      of(CardType.character, '猫'),
      of(CardType.character, 'Β β'),
      of(CardType.frontBack, '猫'),
      of(CardType.frontBack, 'cat'),
      of(CardType.multipleChoice, '猫?'),
    ];
    for (final content in contents) {
      for (final options in const [
        StudyOptions(),
        StudyOptions(writeByHand: true),
        StudyOptions(backFirst: true),
        StudyOptions(writeByHand: true, backFirst: true),
      ]) {
        expect(
          studyModeOf(studyFactsOf(content), options),
          scheduleModeOf(content, options),
          reason: '${content.type} ${content.front.plainText}',
        );
      }
    }
  });
}
