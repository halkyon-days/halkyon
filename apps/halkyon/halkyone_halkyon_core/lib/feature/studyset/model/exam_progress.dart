import 'dart:math' as math;

import 'package:halkyone_halkyon_core/feature/studyset/model/exam_plan.dart';

/// How far a person has come with what an exam plan covers: its cards (and
/// how many of them were never studied, how many were first studied today,
/// and how many are due for review now, those buried left out), the steps
/// of its learning paths (and how many are done), the pages of its PDFs
/// (and how many are read).
typedef ExamProgress = ({
  int cards,
  int newCards,
  int startedToday,
  int due,
  int steps,
  int stepsDone,
  int pages,
  int pagesRead,
});

/// How many cards a session studying for the exam would study today with
/// [progress] at [pace]: every review due, and the new cards the pace
/// leaves for the rest of the day.
int examCardsToStudy(ExamProgress progress, ExamPace pace) =>
    progress.due +
    math.min(
      progress.newCards,
      math.max(0, pace.newPerDay - progress.startedToday),
    );
