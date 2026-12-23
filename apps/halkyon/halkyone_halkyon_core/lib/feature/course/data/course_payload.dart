import 'dart:typed_data';

import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';

// A course's and a step's content as their synced records store them (see
// core/content/payload; Halkyon's ADR 0079). Schema 1 for both: a course's
// title and description; a step's subject (`studyset`, with its tag and
// whether its topics count, or `own`, with its title, description and date),
// the steps it needs, sorted, and the day it was marked done. Days are
// `yyyy-mm-dd`, the person's calendar, as an exam's. Schema 2 (A4): a
// course's `stages`, each its id and name, and a step's `stage`, its id;
// written only where there are some, so that older apps go on reading the
// courses that have none. Schema 3 (A5): a course's `color`, a palette name,
// and `secondaryTitle`, written only where it has either. Since A5 a step's
// `done` is each member's own, kept apart from the shared step, and no longer
// written into it; one an older app wrote is still read.

/// The newest schema this app writes for a course.
const courseSchemaVersion = 3;

/// The newest schema this app writes for a step.
const stepSchemaVersion = 2;

/// Encodes a course's [content].
ByteData encodeCoursePayload(CourseContent content) => encodePayload(
  switch (content) {
    CourseContent(colorName: _?) ||
    CourseContent(secondaryTitle: _?) => courseSchemaVersion,
    CourseContent(stages: []) => 1,
    _ => 2,
  },
  {
    'title': content.title.trim(),
    'description': content.description.toJson(),
    if (content.stages.isNotEmpty)
      'stages': [
        for (final CourseStage(:id, :name) in content.stages)
          {'id': id, 'name': ?name},
      ],
    'color': ?content.colorName,
    'secondaryTitle': ?content.secondaryTitle,
  },
);

/// Decodes a course's payload.
///
/// Throws a [FormatException] for anything else, including content written
/// by a newer app version in a schema this one doesn't know.
CourseContent decodeCoursePayload(ByteData payload) {
  final json = decodePayload(payload, newestSchema: courseSchemaVersion);
  if (json case {
    'title': final String title,
    'description': final Map<String, Object?> description,
  }) {
    return CourseContent(
      title: title,
      description: RichContent.fromJson(description),
      stages: switch (json['stages']) {
        final List<Object?> stages => [
          for (final stage in stages)
            if (stage case {'id': final String id})
              CourseStage(
                id: id,
                name: switch (stage['name']) {
                  final String name => name,
                  _ => null,
                },
              ),
        ],
        _ => const [],
      },
      colorName: switch (json['color']) {
        final String color => color,
        _ => null,
      },
      secondaryTitle: switch (json['secondaryTitle']) {
        final String secondary => secondary,
        _ => null,
      },
    );
  }
  throw const FormatException('Not a course payload.');
}

/// Encodes a step's [content], the day it was marked done left out: each
/// member's own (A5).
ByteData encodeStepPayload(StepContent content) =>
    encodePayload(content.stage == null ? 1 : stepSchemaVersion, {
      'subject': switch (content.subject) {
        StudysetSubject(:final studysetId, :final tag, :final topics) => {
          'kind': 'studyset',
          'studyset': studysetId,
          if (tag != null) 'tag': {'id': tag.id, 'name': tag.name},
          'topics': topics,
        },
        OwnSubject(:final title, :final description, :final date) => {
          'kind': 'own',
          'title': title.trim(),
          'description': description.toJson(),
          if (date != null) 'date': _day(date),
        },
      },
      'needs': [...content.needs]..sort(),
      'stage': ?content.stage,
    });

/// Decodes a step's payload.
///
/// Throws a [FormatException] for anything else, including content written
/// by a newer app version in a schema this one doesn't know.
StepContent decodeStepPayload(ByteData payload) {
  final json = decodePayload(payload, newestSchema: stepSchemaVersion);
  final subject = switch (json['subject']) {
    {'kind': 'studyset', 'studyset': final String studysetId} && final s =>
      StudysetSubject(
        studysetId: studysetId,
        tag: switch (s['tag']) {
          {'id': final String id, 'name': final String name} => (
            id: id,
            name: name,
          ),
          _ => null,
        },
        topics: s['topics'] != false,
      ),
    {
          'kind': 'own',
          'title': final String title,
          'description': final Map<String, Object?> description,
        } &&
        final s =>
      OwnSubject(
        title: title,
        description: RichContent.fromJson(description),
        date: _dayOf(s['date']),
      ),
    _ => throw const FormatException('Not a step payload.'),
  };
  return StepContent(
    subject: subject,
    needs: switch (json['needs']) {
      final List<Object?> needs => {...needs.whereType<String>()},
      _ => const {},
    },
    done: _dayOf(json['done']),
    stage: switch (json['stage']) {
      final String stage => stage,
      _ => null,
    },
  );
}

String _day(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

DateTime? _dayOf(Object? json) {
  if (json is! String) {
    return null;
  }
  final parsed = DateTime.tryParse(json);
  return parsed == null
      ? null
      : DateTime(parsed.year, parsed.month, parsed.day);
}
