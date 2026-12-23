import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';

/// The most options a word quizzed as multiple choice offers.
const _options = 4;

/// The fewest: a word with fewer stays one to flip.
const _fewestOptions = 3;

/// What wrong answers are drawn from: the main meanings, the readings and
/// the expressions of the words studied, each once (whatever its case).
final class const QuizPools({
  required final List<String> meanings,
  required final List<String> readings,
  required final List<String> expressions,
}) with Equatable {
  /// The pools of [words]; cards of other types are passed over.
  factory of(Iterable<CardContent> words) {
    final vocabulary = [
      for (final word in words)
        if (word.type == CardType.vocabulary) word,
    ];
    return QuizPools(
      meanings: _distinct([
        for (final word in vocabulary) word.meanings.firstOrNull ?? '',
      ]),
      readings: _distinct([for (final word in vocabulary) word.reading]),
      expressions: _distinct([
        for (final word in vocabulary) word.front.plainText,
      ]),
    );
  }

  @override
  List<Object?> get props => [meanings, readings, expressions];
}

/// [word] as a multiple-choice question asking [aspect]: its right answer
/// first and up to three wrong ones drawn from [pools] by [random]; null
/// when the word lacks what is asked, or there are fewer than two wrong
/// answers to draw, and it stays a word to flip. What counts as right
/// for the word (any of its meanings, whatever its case) is never offered
/// as wrong.
CardContent? vocabularyQuiz(
  CardContent word, {
  required VocabularyQuizAspect aspect,
  required QuizPools pools,
  required math.Random random,
}) {
  if (word.type != CardType.vocabulary) {
    return null;
  }
  CardContent? asking(VocabularyQuizAspect aspect) {
    final meaning = word.meanings.firstOrNull?.trim() ?? '';
    final (right, pool, prompt, alsoRight) = switch (aspect) {
      VocabularyQuizAspect.meaning || VocabularyQuizAspect.mixed => (
        meaning,
        pools.meanings,
        word.front,
        word.meanings,
      ),
      VocabularyQuizAspect.reading => (
        word.reading.trim(),
        pools.readings,
        word.front,
        [word.reading],
      ),
      VocabularyQuizAspect.expression => (
        word.front.plainText.trim(),
        pools.expressions,
        RichContent.plain(meaning),
        [word.front.plainText],
      ),
    };
    if (right.isEmpty ||
        (aspect == VocabularyQuizAspect.expression && meaning.isEmpty)) {
      return null;
    }
    final taken = {for (final each in alsoRight) each.trim().toLowerCase()};
    final wrong = <String>[];
    for (final each in [...pool]..shuffle(random)) {
      if (wrong.length == _options - 1) {
        break;
      }
      final key = each.trim().toLowerCase();
      if (key.isNotEmpty && taken.add(key)) {
        wrong.add(each.trim());
      }
    }
    if (wrong.length + 1 < _fewestOptions) {
      return null;
    }
    return CardContent(
      type: CardType.multipleChoice,
      front: prompt,
      back: RichContent.empty(),
      answers: [
        CardAnswer(content: RichContent.plain(right), correct: true),
        for (final each in wrong) CardAnswer(content: RichContent.plain(each)),
      ],
    );
  }

  if (aspect != VocabularyQuizAspect.mixed) {
    return asking(aspect);
  }
  final first = random.nextBool()
      ? VocabularyQuizAspect.reading
      : VocabularyQuizAspect.meaning;
  final other = first == VocabularyQuizAspect.reading
      ? VocabularyQuizAspect.meaning
      : VocabularyQuizAspect.reading;
  return asking(first) ?? asking(other);
}

/// [values] trimmed, without blanks, each once whatever its case, in their
/// order.
List<String> _distinct(List<String> values) {
  final seen = <String>{};
  return [
    for (final value in values)
      if (value.trim() case final value
          when value.isNotEmpty && seen.add(value.toLowerCase()))
        value,
  ];
}
