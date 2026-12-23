import 'package:equatable/equatable.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/feature/study/model/studyset_study_options.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_plan.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/subject.dart';

/// What a person writes about a studyset: everything its synced payload
/// holds. Where it sits and whether it is starred or archived are columns of
/// their own (see `Studyset`), so that changing one of those on one device
/// and this on another don't overwrite each other.
final class const StudysetContent({
  /// The name people see.
  required final String title,

  /// What the studyset is about, as rich text.
  required final RichContent description,

  /// A short qualifier shown above the title, such as "JLPT N5"; null when
  /// there is none.
  final String? secondaryTitle,

  /// The name of its colour in the app's palette; null for the default. A
  /// name this app version doesn't know counts as the default too.
  final String? colorName,

  /// The licence its content is under: an SPDX identifier where there is one
  /// (`CC-BY-SA-4.0`), otherwise the licence's name; null when none is given.
  final String? license,

  /// Who holds the rights, as the licence's attribution names them.
  final String? licenseHolder,

  /// The year of the copyright notice.
  final int? licenseYear,

  /// The language of the cards' fronts, as a BCP 47 tag (`ja`); null when not
  /// given.
  final String? frontLanguage,

  /// The language of the cards' backs, like [frontLanguage].
  final String? backLanguage,

  /// How it is studied; null for the defaults (see [StudysetStudyOptions]).
  final StudysetStudyOptions? studyOptions,

  /// The works cited across the studyset, in the order they were added.
  final List<Source> bibliography = const [],

  /// Where it came from, in a copy of a published studyset: the published
  /// studyset, the studyset there, and the release it last took; null for a
  /// studyset of the person's own.
  final PublishedRef? published,

  /// Where the published studyset it is a copy of is
  /// (`halkyon.eu/@ada/japanese`), on the copy's top studyset;
  /// null on the others and on one of the person's own.
  final String? publishedAt,

  /// The exams it plans for, as its author wrote them (published with it).
  final List<ExamPlan> examPlans = const [],

  /// The exam the person prepares for and its date, theirs alone (never
  /// published); null without one.
  final ExamChoice? exam,

  /// The ID of the [Subject] it is filed under (decided by the developer,
  /// 10 Nov 2026), on a top studyset alone, which its sub-studysets show
  /// (`subjectOf`); published with it. Null where none was chosen; one this
  /// app version doesn't know is kept and reads as none.
  final String? subject,

  /// The language new code blocks in it start in, by its fence name (`go`),
  /// chosen where code is written (Halkyon's ADR 0062, D10); its topics
  /// inherit it (`studysetCodeLanguage`). Null where none was chosen.
  final String? codeLanguage,
}) with Equatable {
  /// Content with only a [title] and an empty description, as a new
  /// studyset starts.
  factory titled(String title) =>
      StudysetContent(title: title, description: RichContent.empty());

  @override
  List<Object?> get props => [
    title,
    description,
    secondaryTitle,
    colorName,
    license,
    licenseHolder,
    licenseYear,
    frontLanguage,
    backLanguage,
    studyOptions,
    bibliography,
    published,
    publishedAt,
    examPlans,
    exam,
    subject,
    codeLanguage,
  ];

  /// This content with a new [title] or [description]. The other fields can
  /// be cleared, so they change by building new content.
  StudysetContent copyWith({String? title, RichContent? description}) =>
      StudysetContent(
        title: title ?? this.title,
        description: description ?? this.description,
        secondaryTitle: secondaryTitle,
        colorName: colorName,
        license: license,
        licenseHolder: licenseHolder,
        licenseYear: licenseYear,
        frontLanguage: frontLanguage,
        backLanguage: backLanguage,
        studyOptions: studyOptions,
        bibliography: bibliography,
        published: published,
        publishedAt: publishedAt,
        examPlans: examPlans,
        exam: exam,
        subject: subject,
        codeLanguage: codeLanguage,
      );

  /// This content with its tagline and licence as given, each null for
  /// none (Halkyon's ADR 0065: an agent's draft changes them).
  StudysetContent withDetails({
    required String? secondaryTitle,
    required String? license,
    required String? licenseHolder,
    required int? licenseYear,
  }) => StudysetContent(
    title: title,
    description: description,
    secondaryTitle: secondaryTitle,
    colorName: colorName,
    license: license,
    licenseHolder: licenseHolder,
    licenseYear: licenseYear,
    frontLanguage: frontLanguage,
    backLanguage: backLanguage,
    studyOptions: studyOptions,
    bibliography: bibliography,
    published: published,
    publishedAt: publishedAt,
    examPlans: examPlans,
    exam: exam,
    subject: subject,
    codeLanguage: codeLanguage,
  );

  /// This content filed under [subject] and in the colour [colorName], each
  /// null for none.
  StudysetContent withLook({
    required String? subject,
    required String? colorName,
  }) => StudysetContent(
    title: title,
    description: description,
    secondaryTitle: secondaryTitle,
    colorName: colorName,
    license: license,
    licenseHolder: licenseHolder,
    licenseYear: licenseYear,
    frontLanguage: frontLanguage,
    backLanguage: backLanguage,
    studyOptions: studyOptions,
    bibliography: bibliography,
    published: published,
    publishedAt: publishedAt,
    examPlans: examPlans,
    exam: exam,
    subject: subject,
    codeLanguage: codeLanguage,
  );

  /// This content studied with [options]; null for the defaults.
  StudysetContent withStudyOptions(StudysetStudyOptions? options) =>
      StudysetContent(
        title: title,
        description: description,
        secondaryTitle: secondaryTitle,
        colorName: colorName,
        license: license,
        licenseHolder: licenseHolder,
        licenseYear: licenseYear,
        frontLanguage: frontLanguage,
        backLanguage: backLanguage,
        studyOptions: options,
        bibliography: bibliography,
        published: published,
        publishedAt: publishedAt,
        examPlans: examPlans,
        exam: exam,
        subject: subject,
        codeLanguage: codeLanguage,
      );

  /// This content citing [bibliography].
  StudysetContent withBibliography(List<Source> bibliography) =>
      StudysetContent(
        title: title,
        description: description,
        secondaryTitle: secondaryTitle,
        colorName: colorName,
        license: license,
        licenseHolder: licenseHolder,
        licenseYear: licenseYear,
        frontLanguage: frontLanguage,
        backLanguage: backLanguage,
        studyOptions: studyOptions,
        bibliography: bibliography,
        published: published,
        publishedAt: publishedAt,
        examPlans: examPlans,
        exam: exam,
        subject: subject,
        codeLanguage: codeLanguage,
      );

  /// This content planning for the exams [plans].
  StudysetContent withExamPlans(List<ExamPlan> plans) => StudysetContent(
    title: title,
    description: description,
    secondaryTitle: secondaryTitle,
    colorName: colorName,
    license: license,
    licenseHolder: licenseHolder,
    licenseYear: licenseYear,
    frontLanguage: frontLanguage,
    backLanguage: backLanguage,
    studyOptions: studyOptions,
    bibliography: bibliography,
    published: published,
    publishedAt: publishedAt,
    examPlans: plans,
    exam: exam,
    subject: subject,
    codeLanguage: codeLanguage,
  );

  /// This content with the person preparing for [exam]; null for none.
  StudysetContent withExam(ExamChoice? exam) => StudysetContent(
    title: title,
    description: description,
    secondaryTitle: secondaryTitle,
    colorName: colorName,
    license: license,
    licenseHolder: licenseHolder,
    licenseYear: licenseYear,
    frontLanguage: frontLanguage,
    backLanguage: backLanguage,
    studyOptions: studyOptions,
    bibliography: bibliography,
    published: published,
    publishedAt: publishedAt,
    examPlans: examPlans,
    exam: exam,
    subject: subject,
    codeLanguage: codeLanguage,
  );

  /// This content with new code blocks in it starting in [language]; null
  /// for none.
  StudysetContent withCodeLanguage(String? language) => StudysetContent(
    title: title,
    description: description,
    secondaryTitle: secondaryTitle,
    colorName: colorName,
    license: license,
    licenseHolder: licenseHolder,
    licenseYear: licenseYear,
    frontLanguage: frontLanguage,
    backLanguage: backLanguage,
    studyOptions: studyOptions,
    bibliography: bibliography,
    published: published,
    publishedAt: publishedAt,
    examPlans: examPlans,
    exam: exam,
    subject: subject,
    codeLanguage: language,
  );
}
