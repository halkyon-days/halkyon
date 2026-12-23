import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/study/model/studyset_study_options.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_plan.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';

void main() {
  ByteData bytes(Object json) =>
      ByteData.sublistView(utf8.encode(jsonEncode(json)));

  Map<String, Object?> json(ByteData payload) =>
      jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
          as Map<String, Object?>;

  final description = RichContent({
    'document': {
      'type': 'page',
      'children': [
        {
          'type': 'paragraph',
          'data': {
            'delta': [
              {'insert': 'ひらがな'},
            ],
          },
        },
      ],
    },
  });

  group('The studyset payload', () {
    test('survives a round trip with everything set, Japanese included', () {
      final content = StudysetContent(
        title: '日本語',
        description: description,
        secondaryTitle: 'JLPT N5',
        colorName: 'cobalt',
        license: 'CC-BY-SA-4.0',
        licenseHolder: 'Tae Kim',
        licenseYear: 2006,
        frontLanguage: 'ja',
        backLanguage: 'en',
        subject: 'languages',
      );

      expect(decodeStudysetPayload(encodeStudysetPayload(content)), content);
    });

    test('keeps a subject this app version does not know, as a newer one '
        'may add subjects', () {
      final content = StudysetContent(
        title: 'Origami',
        description: RichContent.empty(),
        subject: 'paper-folding',
      );

      expect(json(encodeStudysetPayload(content))['subject'], 'paper-folding');
      expect(
        decodeStudysetPayload(encodeStudysetPayload(content)).subject,
        'paper-folding',
      );
    });

    test('leaves out what is not given', () {
      final payload = encodeStudysetPayload(
        StudysetContent(title: 'Japanese', description: RichContent.empty()),
      );

      expect(json(payload).keys, {'schemaVersion', 'title', 'description'});
    });

    test('names its schema version: the eighth, which subjects need', () {
      final payload = encodeStudysetPayload(
        StudysetContent(
          title: 'Japanese',
          description: RichContent.empty(),
          bibliography: const [Source(title: 'A Guide')],
        ),
      );

      expect(json(payload)['schemaVersion'], 8);
    });

    test('keeps the language of new code blocks in the ninth schema, written '
        'only with one, so apps before it read every other studyset (the '
        "developer's, 3 Dec 2026)", () {
      final content = StudysetContent(
        title: 'Go',
        description: RichContent.empty(),
        codeLanguage: 'go',
      );
      final payload = encodeStudysetPayload(content);

      expect(json(payload)['schemaVersion'], 9);
      expect(json(payload)['codeLanguage'], 'go');
      expect(decodeStudysetPayload(payload), content);
    });

    test('keeps the new practice scenarios a day in the tenth schema, '
        'written only where they differ from the 2 every studyset starts '
        'with, so apps before it read every other studyset (ADR 0082, D6)', () {
      final content = StudysetContent(
        title: 'Git',
        description: RichContent.empty(),
        studyOptions: const StudysetStudyOptions(newScenariosPerDay: 5),
      );
      final payload = encodeStudysetPayload(content);

      expect(studysetSchemaVersion, 10);
      expect(json(payload)['schemaVersion'], 10);
      expect(
        (json(payload)['study']! as Map<String, Object?>)['newScenariosPerDay'],
        5,
      );
      expect(decodeStudysetPayload(payload), content);

      final usual = encodeStudysetPayload(
        StudysetContent(
          title: 'Git',
          description: RichContent.empty(),
          studyOptions: const StudysetStudyOptions(),
        ),
      );
      expect(json(usual)['schemaVersion'], 8);
      expect(
        json(usual)['study']! as Map<String, Object?>,
        isNot(contains('newScenariosPerDay')),
      );
      expect(
        decodeStudysetPayload(usual).studyOptions!.newScenariosPerDay,
        2,
      );
    });

    test('without study options, a bibliography, exam plans or a subject '
        'writes the eighth schema all the same', () {
      final payload = encodeStudysetPayload(
        StudysetContent(title: 'Japanese', description: RichContent.empty()),
      );

      expect(json(payload)['schemaVersion'], 8);
      expect(json(payload).keys, isNot(contains('study')));
      expect(json(payload).keys, isNot(contains('bibliography')));
      expect(json(payload).keys, isNot(contains('examPlans')));
      expect(json(payload).keys, isNot(contains('exam')));
    });

    test('keeps the exam plans in their order, and the exam chosen', () {
      final content = StudysetContent(
        title: 'Japanese',
        description: description,
        examPlans: const [
          ExamPlan(id: 'final', name: 'Final exam', topics: ['kana', 'verbs']),
          ExamPlan(id: 'mock', name: 'Mock test', tags: ['JLPT-N5']),
        ],
        exam: ExamChoice(plan: 'final', date: DateTime(2026, 12, 6)),
      );
      final payload = encodeStudysetPayload(content);

      expect(decodeStudysetPayload(payload), content);
      expect(json(payload)['exam'], {'plan': 'final', 'date': '2026-12-06'});
    });

    test('leaves out exam plans and an exam it cannot read', () {
      final content = decodeStudysetPayload(
        bytes({
          'schemaVersion': 7,
          'title': 'Japanese',
          'description': description.toJson(),
          'examPlans': [
            {'name': 'No id'},
            {
              'id': 'mock',
              'name': 'Mock test',
              'tags': ['JLPT-N5', 3],
            },
          ],
          'exam': {'plan': 'mock', 'date': 'soon'},
        }),
      );

      expect(content.examPlans, const [
        ExamPlan(id: 'mock', name: 'Mock test', tags: ['JLPT-N5']),
      ]);
      expect(content.exam, isNull);
    });

    test('keeps the bibliography in its order', () {
      final content = StudysetContent(
        title: 'Japanese',
        description: description,
        bibliography: const [
          Source(
            authors: 'Tae Kim',
            year: '2014',
            title: 'A Guide to Japanese Grammar',
            isbn: '978-1-4499-5422-3',
          ),
          Source(raw: 'Banno, E. (2020). Genki I. The Japan Times.'),
        ],
      );

      expect(decodeStudysetPayload(encodeStudysetPayload(content)), content);
    });

    test('refuses a malformed bibliography', () {
      for (final bibliography in [
        'Kim 2014',
        ['Kim 2014'],
        [
          {'title': false},
        ],
      ]) {
        expect(
          () => decodeStudysetPayload(
            bytes({
              'schemaVersion': 4,
              'title': 'x',
              'description': RichContent.empty().toJson(),
              'bibliography': bibliography,
            }),
          ),
          throwsFormatException,
          reason: '$bibliography',
        );
      }
    });

    test('keeps the study options', () {
      final content = StudysetContent(
        title: 'Japanese',
        description: description,
        studyOptions: const StudysetStudyOptions(
          newPerDay: 0,
          reviewsPerDay: 150,
          order: NewCardOrder.mixed,
        ),
      );

      expect(decodeStudysetPayload(encodeStudysetPayload(content)), content);
    });

    test('reads an order it does not know as reviews first', () {
      final payload = bytes({
        'schemaVersion': 3,
        'title': 'Japanese',
        'description': description.toJson(),
        'study': {'newPerDay': 5, 'reviewsPerDay': 0, 'order': 'sideways'},
      });

      expect(
        decodeStudysetPayload(payload).studyOptions,
        const StudysetStudyOptions(newPerDay: 5),
      );
    });

    test('refuses malformed study options', () {
      final payload = bytes({
        'schemaVersion': 3,
        'title': 'Japanese',
        'description': description.toJson(),
        'study': {'newPerDay': 'many'},
      });

      expect(() => decodeStudysetPayload(payload), throwsFormatException);
    });

    test('reads the first schema, which had only a title and a '
        'description', () {
      final payload = bytes({
        'schemaVersion': 1,
        'title': 'Japanese',
        'description': description.toJson(),
      });

      expect(
        decodeStudysetPayload(payload),
        StudysetContent(title: 'Japanese', description: description),
      );
    });

    test('refuses a field of the wrong kind', () {
      final payload = bytes({
        'schemaVersion': 2,
        'title': 'Japanese',
        'description': description.toJson(),
        'licenseYear': 'long ago',
      });

      expect(() => decodeStudysetPayload(payload), throwsFormatException);
    });

    test('refuses a schema newer than this app knows', () {
      final payload = bytes({
        'schemaVersion': studysetSchemaVersion + 1,
        'title': 'From the future',
        'description': RichContent.empty().toJson(),
      });

      expect(() => decodeStudysetPayload(payload), throwsFormatException);
    });

    test('refuses what is not a studyset payload', () {
      expect(
        () => decodeStudysetPayload(redactedPayload),
        throwsFormatException,
      );
      expect(
        () => decodeStudysetPayload(bytes({'title': 'no version'})),
        throwsFormatException,
      );
    });
  });
}
