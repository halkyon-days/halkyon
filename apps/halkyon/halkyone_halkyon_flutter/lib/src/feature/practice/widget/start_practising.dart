import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/todays_practice.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/widget/practice_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/start_studying.dart';
import 'package:material_ui/material_ui.dart';

/// Goes through today's practice over the studyset [studysetId] and its
/// topics (ADR 0082, D6), and completes once it is over.
Future<void> practiseStudyset(BuildContext context, String studysetId) {
  final person = PersonDependencies.of(context);
  final today = TodaysPractice(
    person.practice,
    person.studysets,
    person.reviews,
  );
  return practiseToday(
    context,
    ({done = const {}}) => today.of(studysetId, done: done),
  );
}

/// Starts what the studyset [studysetId] invites by its [progress], as its
/// badge counts it: its cards, or, once none is left today, its practice.
Future<void> studyOrPractise(
  BuildContext context,
  String studysetId,
  StudyProgress? progress,
) => progress?.invitesPractice ?? false
    ? practiseStudyset(context, studysetId)
    : startStudying(context, studysetId);
