import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/answer.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';

void main() {
  group('Single choice', () {
    const exercise = SingleChoice(options: ['は', 'が', 'を'], correct: 0);

    test('the right option is right', () {
      expect(grade(exercise, const SingleChoiceAnswer(0)).right, isTrue);
    });

    test('a wrong option is wrong, and only it shows as such', () {
      expect(
        grade(exercise, const SingleChoiceAnswer(2)),
        const Grade(right: false, wrongPicks: {2}),
      );
    });
  });

  group('Multiple choice', () {
    const exercise = MultipleChoice(
      options: ['は', 'が', 'を', 'に'],
      correct: {0, 1},
    );

    test('every right option and no other is right', () {
      expect(
        grade(exercise, const MultipleChoiceAnswer({0, 1})).right,
        isTrue,
      );
    });

    test('a missing right option is wrong without revealing it', () {
      expect(
        grade(exercise, const MultipleChoiceAnswer({0})),
        const Grade(right: false),
      );
    });

    test('a wrong pick is wrong, and shows as such', () {
      expect(
        grade(exercise, const MultipleChoiceAnswer({0, 1, 3})),
        const Grade(right: false, wrongPicks: {3}),
      );
    });
  });

  group('Drag and drop', () {
    const exercise = DragAndDrop(
      targets: ['Topic', 'Subject'],
      items: [
        DragItem(text: 'は', target: 0),
        DragItem(text: 'が', target: 1),
        DragItem(text: 'も', target: 0),
      ],
    );

    test('every item in its category is right', () {
      expect(
        grade(exercise, const DragAndDropAnswer({0: 0, 1: 1, 2: 0})).right,
        isTrue,
      );
    });

    test('an item left out is wrong, but not shown as wrong', () {
      expect(
        grade(exercise, const DragAndDropAnswer({0: 0, 1: 1})),
        const Grade(right: false),
      );
    });

    test('an item in the wrong category shows as wrong', () {
      expect(
        grade(exercise, const DragAndDropAnswer({0: 1, 1: 1, 2: 0})),
        const Grade(right: false, wrongPicks: {0}),
      );
    });
  });

  group('Fill in the blank', () {
    const exercise = FillInTheBlank(
      passage: '私___学生です。猫___好きです。',
      blanks: ['は', 'が'],
    );

    test('knows its gaps and the text around them', () {
      expect(exercise.gaps, 2);
      expect(exercise.parts, ['私', '学生です。猫', '好きです。']);
      expect(exercise.isComplete, isTrue);
    });

    test('the right word in every gap is right', () {
      expect(
        grade(exercise, const FillInTheBlankAnswer(['は', 'が'])).right,
        isTrue,
      );
    });

    test('a gap left empty is wrong, but not shown as wrong', () {
      expect(
        grade(exercise, const FillInTheBlankAnswer(['は', null])),
        const Grade(right: false),
      );
    });

    test('a wrong word shows as wrong', () {
      expect(
        grade(exercise, const FillInTheBlankAnswer(['が', 'は'])),
        const Grade(right: false, wrongPicks: {0, 1}),
      );
    });
  });

  test('an answer of another kind is wrong', () {
    expect(
      grade(
        const SingleChoice(options: ['a', 'b'], correct: 0),
        const MultipleChoiceAnswer({0}),
      ).right,
      isFalse,
    );
  });

  group('An exercise is complete', () {
    test('with two options and the right one chosen', () {
      expect(const SingleChoice(options: ['a', 'b']).isComplete, isFalse);
      expect(
        const SingleChoice(options: ['a', ''], correct: 0).isComplete,
        isFalse,
      );
      expect(
        const SingleChoice(options: ['a', 'b'], correct: 1).isComplete,
        isTrue,
      );
    });

    test('with a word for every gap', () {
      expect(
        const FillInTheBlank(passage: 'a ___ b ___', blanks: ['x']).isComplete,
        isFalse,
      );
      expect(const FillInTheBlank(passage: 'no gaps').isComplete, isFalse);
    });

    test('with two categories and every item in one', () {
      expect(
        const DragAndDrop(
          targets: ['a', 'b'],
          items: [DragItem(text: 'x', target: 2)],
        ).isComplete,
        isFalse,
      );
    });
  });
}
