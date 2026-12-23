import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/vocabulary_quiz.dart';

CardContent word(String expression, String reading, List<String> meanings) =>
    CardContent(
      type: CardType.vocabulary,
      front: RichContent.plain(expression),
      back: RichContent.empty(),
      reading: reading,
      meanings: meanings,
    );

void main() {
  final taberu = word('食べる', 'たべる', ['to eat', 'to live on']);
  final words = [
    taberu,
    word('飲む', 'のむ', ['to drink']),
    word('見る', 'みる', ['to see']),
    word('聞く', 'きく', ['to hear']),
    word('食う', 'くう', ['TO EAT']),
    word('暮らす', 'くらす', ['to live on']),
  ];
  final pools = QuizPools.of(words);

  Set<String> options(CardContent quiz) => {
    for (final answer in quiz.answers) answer.content.plainText.trim(),
  };

  test('asks the meaning of a word among three others, the meaning right', () {
    final quiz = vocabularyQuiz(
      taberu,
      aspect: VocabularyQuizAspect.meaning,
      pools: pools,
      random: math.Random(1),
    )!;

    expect(quiz.type, CardType.multipleChoice);
    expect(quiz.front, taberu.front);
    expect(quiz.answers, hasLength(4));
    expect(
      [
        for (final answer in quiz.answers)
          if (answer.correct) answer.content.plainText.trim(),
      ],
      ['to eat'],
    );
    // None of its own meanings counts as wrong, in any case.
    expect(options(quiz), isNot(contains('TO EAT')));
    expect(options(quiz), isNot(contains('to live on')));
  });

  test('asks the reading, or the expression for the meaning', () {
    final reading = vocabularyQuiz(
      taberu,
      aspect: VocabularyQuizAspect.reading,
      pools: pools,
      random: math.Random(1),
    )!;
    expect(reading.front, taberu.front);
    expect(options(reading), contains('たべる'));

    final expression = vocabularyQuiz(
      taberu,
      aspect: VocabularyQuizAspect.expression,
      pools: pools,
      random: math.Random(1),
    )!;
    expect(expression.front.plainText.trim(), 'to eat');
    expect(options(expression), contains('食べる'));
  });

  test('stays a word to flip without enough to choose from, or without the '
      'aspect asked', () {
    final few = QuizPools.of([
      taberu,
      word('飲む', 'のむ', ['to drink']),
    ]);
    expect(
      vocabularyQuiz(
        taberu,
        aspect: VocabularyQuizAspect.meaning,
        pools: few,
        random: math.Random(1),
      ),
      isNull,
    );
    expect(
      vocabularyQuiz(
        word('すごい', '', ['amazing']),
        aspect: VocabularyQuizAspect.reading,
        pools: pools,
        random: math.Random(1),
      ),
      isNull,
    );
  });

  test('mixed asks the reading or the meaning, never the expression', () {
    for (var seed = 0; seed < 10; seed++) {
      final quiz = vocabularyQuiz(
        taberu,
        aspect: VocabularyQuizAspect.mixed,
        pools: pools,
        random: math.Random(seed),
      )!;
      expect(quiz.front, taberu.front);
      final right = quiz.answers.singleWhere((answer) => answer.correct);
      expect(['たべる', 'to eat'], contains(right.content.plainText.trim()));
    }
  });
}
