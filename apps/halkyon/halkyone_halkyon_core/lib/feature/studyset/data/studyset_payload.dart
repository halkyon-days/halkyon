import 'dart:typed_data';

import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/feature/study/model/studyset_study_options.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_plan.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';

// A studyset's content as its synced row stores it (see core/content/payload).
//
// Schema 1 held the title and the description. Schema 2 added the secondary
// title, the colour, the licence (name, holder, year) and the languages of
// the cards' sides, each left out when not given; schema 1 reads as schema 2
// without them. Schema 3 added the study options (`study`: new cards and
// reviews a day, 0 for no limit, and the order), left out when the studyset
// has none. Schema 4 added the bibliography (`bibliography`: sources, as
// Source.toJson writes them), left out when empty. Schema 5 added where a
// copy's studyset came from (`published`, see published_ref.dart, with the
// published studyset's `location` on the copy's top studyset), left out for a
// studyset of its own. Schema 6 gave a source of the bibliography its kind
// (`kind`: `website` or `video`, left out for a book or an article). Schema 7
// added the exams it plans for (`examPlans`: id, name, the topics it covers
// by their ids, the tags by their names; left out when none) and the one the
// person prepares for (`exam`: the plan's id and the exam's day,
// `YYYY-MM-DD`; theirs alone, never published). Schema 8 added the subject
// (`subject`: a Subject's ID, kept even where this app doesn't know it), left
// out when none was chosen. Schema 9 added the language new code blocks start
// in (`codeLanguage`, a fence name, Halkyon's ADR 0062, D10) and is written
// only where one is given: apps before it read every other studyset.
// Schema 10 added the new practice scenarios a day (`newScenariosPerDay` in
// `study`, Halkyon's ADR 0082, D6), written likewise only where they differ
// from the 2 every studyset starts with.

/// The newest schema this app reads and writes.
const studysetSchemaVersion = 10;

/// Encodes a studyset's content into its payload.
ByteData encodeStudysetPayload(StudysetContent content) => encodePayload(
  switch (content) {
    StudysetContent(studyOptions: final options?)
        when options.newScenariosPerDay !=
            StudysetStudyOptions.defaultNewScenariosPerDay =>
      10,
    StudysetContent(codeLanguage: _?) => 9,
    _ => 8,
  },
  {
    'title': content.title,
    'description': content.description.toJson(),
    'secondaryTitle': ?content.secondaryTitle,
    'color': ?content.colorName,
    'license': ?content.license,
    'licenseHolder': ?content.licenseHolder,
    'licenseYear': ?content.licenseYear,
    'frontLanguage': ?content.frontLanguage,
    'backLanguage': ?content.backLanguage,
    if (content.studyOptions case final options?)
      'study': {
        'newPerDay': options.newPerDay,
        'reviewsPerDay': options.reviewsPerDay,
        'order': options.order.name,
        if (options.newScenariosPerDay !=
            StudysetStudyOptions.defaultNewScenariosPerDay)
          'newScenariosPerDay': options.newScenariosPerDay,
      },
    if (content.bibliography.isNotEmpty)
      'bibliography': [
        for (final source in content.bibliography) source.toJson(),
      ],
    if (content.published case final published?)
      'published': {
        ...publishedRefToJson(published),
        'location': ?content.publishedAt,
      },
    if (content.examPlans.isNotEmpty)
      'examPlans': [for (final plan in content.examPlans) plan.toJson()],
    if (content.exam case final exam?) 'exam': exam.toJson(),
    'subject': ?content.subject,
    'codeLanguage': ?content.codeLanguage,
  },
);

/// Decodes a studyset's payload.
///
/// Throws a [FormatException] for anything else, including content written
/// by a newer app version in a schema this one doesn't know.
StudysetContent decodeStudysetPayload(ByteData payload) {
  final json = decodePayload(payload, newestSchema: studysetSchemaVersion);
  if (json case {
    'title': final String title,
    'description': final Map<String, Object?> description,
  }) {
    return StudysetContent(
      title: title,
      description: RichContent.fromJson(description),
      secondaryTitle: _optional(json, 'secondaryTitle'),
      colorName: _optional(json, 'color'),
      license: _optional(json, 'license'),
      licenseHolder: _optional(json, 'licenseHolder'),
      licenseYear: _optional(json, 'licenseYear'),
      frontLanguage: _optional(json, 'frontLanguage'),
      backLanguage: _optional(json, 'backLanguage'),
      studyOptions: switch (_optional<Map<String, Object?>>(json, 'study')) {
        null => null,
        final study => StudysetStudyOptions(
          newPerDay:
              _optional(study, 'newPerDay') ??
              const StudysetStudyOptions().newPerDay,
          reviewsPerDay:
              _optional(study, 'reviewsPerDay') ??
              StudysetStudyOptions.unlimited,
          // An order of a newer app reads as the default.
          order:
              NewCardOrder.values.asNameMap()[study['order']] ??
              NewCardOrder.reviewsFirst,
          newScenariosPerDay:
              _optional(study, 'newScenariosPerDay') ??
              StudysetStudyOptions.defaultNewScenariosPerDay,
        ),
      },
      bibliography: [
        for (final source
            in _optional<List<Object?>>(json, 'bibliography') ?? const [])
          Source.fromJson(source),
      ],
      // A map pattern leaves other keys be: `location` beside the origin.
      published: publishedRefFromJson(json['published']),
      publishedAt: switch (json['published']) {
        {'location': final String location} => location,
        _ => null,
      },
      examPlans: [
        for (final plan
            in _optional<List<Object?>>(json, 'examPlans') ?? const [])
          ?ExamPlan.fromJson(plan),
      ],
      exam: ExamChoice.fromJson(json['exam']),
      subject: _optional(json, 'subject'),
      codeLanguage: _optional(json, 'codeLanguage'),
    );
  }
  throw const FormatException('Not a studyset payload.');
}

/// The optional field [key] of [json]: null when absent, and a
/// [FormatException] when it holds something other than a [T].
T? _optional<T extends Object>(Map<String, Object?> json, String key) =>
    switch (json[key]) {
      null => null,
      final T value => value,
      _ => throw FormatException('A studyset payload has a malformed $key.'),
    };
