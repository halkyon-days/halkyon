import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';

/// What a step is called: its chapter, its studyset's title or its own; a
/// studyset not here says so (ADR 0079, D6): gone, in the person's own
/// course, or not shared with them, in a course someone else [owned] (A5).
String stepName(
  CourseStep step,
  Map<String, Studyset> studysets,
  AppLocalizations l10n, {
  bool owned = true,
}) => switch (step.content.subject) {
  StudysetSubject(:final tag?) => tag.name,
  StudysetSubject(:final studysetId) =>
    studysets[studysetId]?.content.title ?? _missing(l10n, owned: owned),
  OwnSubject(:final title) => title,
};

/// The studyset a chapter's step is of, below its name; null for any
/// other step. A studyset not here says so, as in [stepName].
String? chapterOf(
  CourseStep step,
  Map<String, Studyset> studysets,
  AppLocalizations l10n, {
  bool owned = true,
}) => switch (step.content.subject) {
  StudysetSubject(tag: _?, :final studysetId) =>
    studysets[studysetId]?.content.title ?? _missing(l10n, owned: owned),
  _ => null,
};

String _missing(AppLocalizations l10n, {required bool owned}) =>
    owned ? l10n.courseStudysetGone : l10n.courseStudysetNotShared;
