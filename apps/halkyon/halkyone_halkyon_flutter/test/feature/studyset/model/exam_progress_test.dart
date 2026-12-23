import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_plan.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_progress.dart';

void main() {
  ExamProgress progress({
    int newCards = 0,
    int startedToday = 0,
    int due = 0,
  }) => (
    cards: 100,
    newCards: newCards,
    startedToday: startedToday,
    due: due,
    steps: 0,
    stepsDone: 0,
    pages: 0,
    pagesRead: 0,
  );

  const ExamPace pace = (
    daysLeft: 30,
    newPerDay: 5,
    stepsPerWeek: 0,
    pagesPerDay: 0,
  );

  test('studying for the exam takes every review due and the new cards '
      'the pace leaves for the day', () {
    expect(examCardsToStudy(progress(newCards: 40, due: 12), pace), 17);
    expect(
      examCardsToStudy(progress(newCards: 40, startedToday: 3, due: 2), pace),
      4,
    );
    expect(
      examCardsToStudy(progress(newCards: 40, startedToday: 7), pace),
      0,
      reason: 'more started today than the pace asks',
    );
    expect(
      examCardsToStudy(progress(newCards: 2, due: 1), pace),
      3,
      reason: 'no more new cards than there are',
    );
  });
}
