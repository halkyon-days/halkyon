import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_plan.dart';

void main() {
  group('Plans offered from level tags', () {
    test('offer every level up to the highest present, each taking the '
        'levels below it, whatever the case of the tags', () {
      final plans = automaticExamPlans(['JLPT-N5', 'jlpt-n3', 'noun']);

      expect(plans, const [
        ExamPlan(id: 'auto:jlpt:1', name: 'JLPT N5', tags: ['JLPT-N5']),
        ExamPlan(id: 'auto:jlpt:2', name: 'JLPT N4', tags: ['JLPT-N5']),
        ExamPlan(
          id: 'auto:jlpt:3',
          name: 'JLPT N3',
          tags: ['JLPT-N5', 'JLPT-N3'],
        ),
      ]);
      expect(plans.every((plan) => plan.automatic), isTrue);
    });

    test('come for HSK and Korean levels too, and none without level '
        'tags', () {
      expect(
        [
          for (final plan in automaticExamPlans(['HSK-7-9', '중급'])) plan.name,
        ],
        ['HSK 7–9', 'Korean 중급'],
      );
      expect(automaticExamPlans(['noun', 'verb']), isEmpty);
    });

    test('leave out the levels below the lowest present, which would cover '
        'nothing', () {
      expect(automaticExamPlans(['HSK-3', 'HSK-5']), const [
        ExamPlan(id: 'auto:hsk:3', name: 'HSK 3', tags: ['HSK-3']),
        ExamPlan(id: 'auto:hsk:4', name: 'HSK 4', tags: ['HSK-3']),
        ExamPlan(id: 'auto:hsk:5', name: 'HSK 5', tags: ['HSK-3', 'HSK-5']),
      ]);
    });
  });

  group('An exam plan', () {
    test('survives a round trip, and is its author’s', () {
      const plan = ExamPlan(
        id: 'final',
        name: 'Final exam',
        topics: ['kana'],
        tags: ['verb'],
      );

      expect(ExamPlan.fromJson(plan.toJson()), plan);
      expect(plan.automatic, isFalse);
      expect(const ExamPlan(id: 'a', name: 'A').toJson(), {
        'id': 'a',
        'name': 'A',
      });
    });

    test('is null for what is not one', () {
      expect(ExamPlan.fromJson({'name': 'No id'}), isNull);
      expect(ExamPlan.fromJson('final'), isNull);
    });
  });

  group('The exam chosen', () {
    test('keeps its day as the calendar has it', () {
      final choice = ExamChoice(plan: 'final', date: DateTime(2026, 3, 9));

      expect(choice.toJson(), {'plan': 'final', 'date': '2026-03-09'});
      expect(ExamChoice.fromJson(choice.toJson()), choice);
    });

    test('is null without a day it can read', () {
      expect(ExamChoice.fromJson({'plan': 'final', 'date': 'soon'}), isNull);
      expect(ExamChoice.fromJson({'plan': 'final'}), isNull);
    });

    test('counts the days left by the calendar, and is past from the day '
        'after it on', () {
      final choice = ExamChoice(plan: 'final', date: DateTime(2026, 12, 6));

      expect(choice.daysLeftAt(DateTime(2026, 10, 7, 23)), 60);
      expect(choice.daysLeftAt(DateTime(2026, 12, 6, 8)), 0);
      expect(choice.isPastAt(DateTime(2026, 12, 6, 23, 59)), isFalse);
      expect(choice.isPastAt(DateTime(2026, 12, 7)), isTrue);
      expect(choice.daysLeftAt(DateTime(2026, 12, 8)), 0);
    });
  });

  group('The pace to an exam', () {
    test('spreads what is new so that it is done a week before the exam', () {
      final pace = examPace(
        today: DateTime(2026, 10, 14, 21),
        examDate: DateTime(2026, 12, 6),
        newCards: 460,
        stepsLeft: 13,
        pagesLeft: 0,
      );

      // 53 days left, 46 of them to learn in: 10 cards a day, and 13 steps
      // over six and a half weeks.
      expect(pace, (
        daysLeft: 53,
        newPerDay: 10,
        stepsPerWeek: 2,
        pagesPerDay: 0,
      ));
    });

    test('leaves half the days left for reviews when the exam is closer '
        'than two weeks', () {
      final pace = examPace(
        today: DateTime(2026, 10, 14),
        examDate: DateTime(2026, 10, 24),
        newCards: 25,
        stepsLeft: 3,
        pagesLeft: 101,
      );

      // 10 days left, 5 of them to learn in.
      expect(pace, (
        daysLeft: 10,
        newPerDay: 5,
        stepsPerWeek: 3,
        pagesPerDay: 21,
      ));
    });

    test('keeps its rate when followed until two weeks are left', () {
      int newPerDay(DateTime today, int newCards) => examPace(
        today: today,
        examDate: DateTime(2026, 12, 6),
        newCards: newCards,
        stepsLeft: 0,
        pagesLeft: 0,
      ).newPerDay;

      // 30 days out, 230 cards over the 23 before the last week.
      expect(newPerDay(DateTime(2026, 11, 6), 230), 10);
      // 16 days on, 70 are left, with 14 days to go: not half the rate.
      expect(newPerDay(DateTime(2026, 11, 22), 70), 10);
    });

    test('counts calendar days across a change of summer time', () {
      expect(
        examPace(
          today: DateTime(2026, 10, 20),
          examDate: DateTime(2026, 10, 30),
          newCards: 0,
          stepsLeft: 0,
          pagesLeft: 0,
        ).daysLeft,
        10,
      );
    });

    test('asks for everything at once on the day or after it', () {
      final pace = examPace(
        today: DateTime(2026, 12, 8),
        examDate: DateTime(2026, 12, 6),
        newCards: 40,
        stepsLeft: 0,
        pagesLeft: 0,
      );

      expect(pace.daysLeft, 0);
      expect(pace.newPerDay, 40);
    });
  });
}
