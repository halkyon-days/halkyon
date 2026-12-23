import 'dart:typed_data';

import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/course/data/course_payload.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:test/test.dart';

/// The schema [payload] was written in.
int schemaOf(ByteData payload) =>
    decodePayload(payload, newestSchema: 99)['schemaVersion']! as int;

void main() {
  test('a course reads back as written', () {
    final content = CourseContent(
      title: 'Cloud',
      description: RichContent.plain('CKA, then CKS'),
    );
    expect(decodeCoursePayload(encodeCoursePayload(content)), content);
  });

  test('a studyset step reads back, its chapter and topics too', () {
    const subjects = [
      StudysetSubject(studysetId: 'git-book'),
      StudysetSubject(
        studysetId: 'git-book',
        tag: (id: 't1', name: 'Ch. 1'),
        topics: false,
      ),
    ];
    for (final subject in subjects) {
      final content = StepContent(subject: subject, needs: const {'b', 'a'});
      expect(decodeStepPayload(encodeStepPayload(content)), content);
    }
  });

  test('an own step reads back with its date; the day it was marked done, '
      "each member's own in a shared course (A5), isn't written into it, and "
      'one an older app wrote is read as a day', () {
    final content = StepContent(
      subject: OwnSubject(
        title: 'CKA',
        description: RichContent.plain('The exam'),
        date: DateTime(2027, 9, 14),
      ),
      done: DateTime(2026, 12, 8),
    );
    final json = decodePayload(
      encodeStepPayload(content),
      newestSchema: stepSchemaVersion,
    );
    expect(json, isNot(contains('done')));
    expect((json['subject']! as Map)['date'], '2027-09-14');
    expect(
      decodeStepPayload(encodeStepPayload(content)),
      content.doneOn(null),
    );
    expect(
      decodeStepPayload(
        encodePayload(1, {...json, 'done': '2026-12-08'}),
      ).done,
      DateTime(2026, 12, 8),
    );
  });

  test('a course with a colour and a secondary title reads back with them, '
      'in schema 3; one without either stays in the schema before (A5)', () {
    final coloured = CourseContent(
      title: 'Cloud',
      description: RichContent.empty(),
      stages: const [CourseStage(id: 's1')],
      colorName: 'reef',
      secondaryTitle: 'CKA and CKS',
    );
    expect(decodeCoursePayload(encodeCoursePayload(coloured)), coloured);
    expect(schemaOf(encodeCoursePayload(coloured)), 3);
    expect(
      schemaOf(
        encodeCoursePayload(
          CourseContent(
            title: 'Cloud',
            description: RichContent.empty(),
            stages: const [CourseStage(id: 's1')],
          ),
        ),
      ),
      2,
    );
  });

  test('a course with stages of its own reads back with them, in schema 2; '
      'one without stays in schema 1, which older apps read (A4)', () {
    final staged = CourseContent(
      title: 'Cloud',
      description: RichContent.empty(),
      stages: const [
        CourseStage(id: 's1', name: 'Foundations'),
        CourseStage(id: 's2'),
      ],
    );
    expect(decodeCoursePayload(encodeCoursePayload(staged)), staged);
    expect(schemaOf(encodeCoursePayload(staged)), 2);
    expect(
      schemaOf(encodeCoursePayload(staged.withStages(const []))),
      1,
    );
  });

  test('a step in a stage reads back with it, in schema 2; one in none '
      'stays in schema 1', () {
    const content = StepContent(
      subject: StudysetSubject(studysetId: 'docker'),
      stage: 's2',
    );
    expect(decodeStepPayload(encodeStepPayload(content)), content);
    expect(schemaOf(encodeStepPayload(content)), 2);
    expect(schemaOf(encodeStepPayload(content.inStage(null))), 1);
  });

  test("a newer app's, or anything else, is refused", () {
    expect(
      () => decodeStepPayload(encodePayload(3, {'subject': {}})),
      throwsFormatException,
    );
    expect(
      () => decodeStepPayload(
        encodePayload(1, {
          'subject': {'kind': 'task'},
        }),
      ),
      throwsFormatException,
    );
    expect(
      () => decodeCoursePayload(encodePayload(4, {'title': 'x'})),
      throwsFormatException,
    );
  });
}
