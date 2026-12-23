// Learning paths synced over the network, against a separately started server
// (ADR 0001, rule 9): a path's own content in its row, its steps' as revisions
// merged per field (ADR 0003), the answers as a log.
//
// Needs `serverpod start` running; tool/check.sh skips these tests. Run them in
// this package with `flutter test -t requires-server`. Each run makes one new
// person on the development database (`signInNewPerson`).
@Tags(['requires-server'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/answer.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/model/progress.dart';
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart';

import 'support/sync_devices.dart';

void main() {
  late AuthSuccess person;
  late Directory folder;
  final devices = <SyncDevice>[];

  setUpAll(() async {
    person = await signInNewPerson();
  });

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('path_sync_');
  });

  tearDown(() async {
    for (final device in devices) {
      await device.close();
    }
    devices.clear();
    await folder.delete(recursive: true);
  });

  Future<SyncDevice> device(String name) async {
    final device = await SyncDevice.open(
      person,
      File('${folder.path}/$name.sqlite'),
      space: person.authUserId,
    );
    devices.add(device);
    return device;
  }

  Future<void> syncBoth(SyncDevice phone, SyncDevice laptop) async {
    await phone.sync();
    await laptop.sync();
    await phone.sync();
  }

  const choice = SingleChoice(options: ['は', 'が'], correct: 0);

  StepContent step(StepKind kind, String title, [Exercise? exercise]) {
    final content = StepContent.empty(kind).withField(StepField.title, title);
    return exercise == null
        ? content
        : content.withField(StepField.exercise, exercise);
  }

  /// A studyset with a path of an info step and a choice, made on [phone]
  /// and synced to [laptop]; returns the path and the steps with their
  /// first revisions.
  Future<
    (
      String,
      ({String stepId, String revisionId}),
      ({String stepId, String revisionId}),
    )
  >
  shared(SyncDevice phone, SyncDevice laptop) async {
    final studyset = await phone.studysets.create(
      StudysetContent.titled('Japanese'),
    );
    final path = await phone.paths.createPath(
      studyset,
      LearningPathContent.titled('Particles'),
    );
    final info = await phone.paths.createStep(
      path,
      StepKind.info,
      step(StepKind.info, 'は marks the topic'),
    );
    final question = await phone.paths.createStep(
      path,
      StepKind.singleChoice,
      step(StepKind.singleChoice, 'Which marks the topic?', choice),
    );
    await phone.sync();
    await laptop.sync();
    return (path, info, question);
  }

  test('a path written on one device reaches the other, with its steps and '
      'tags', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final (path, _, _) = await shared(phone, laptop);
    // A name of its own: the person's tags from the tests before sync too.
    final lesson = await phone.tags.create('lesson-one');
    await phone.tags.setTagsOfPath(path, {lesson});
    await syncBoth(phone, laptop);

    final steps = await laptop.paths.stepsOf(path);
    expect(
      [for (final s in steps) s.kind],
      [
        StepKind.info,
        StepKind.singleChoice,
      ],
    );
    expect(steps.last.content.exercise, choice);
    expect((await laptop.tags.read()).pathsWith(lesson), {path});
  });

  test('steps made together, as an import makes them, reach the other '
      'device in their order', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final studyset = await phone.studysets.create(
      StudysetContent.titled('Japanese'),
    );
    final path = await phone.paths.createPath(
      studyset,
      LearningPathContent.titled('Particles'),
    );
    final ids = await phone.paths.createSteps(path, [
      (kind: StepKind.info, content: step(StepKind.info, 'は marks the topic')),
      (
        kind: StepKind.singleChoice,
        content: step(StepKind.singleChoice, 'Which marks the topic?', choice),
      ),
    ]);
    await syncBoth(phone, laptop);

    final steps = await laptop.paths.stepsOf(path);
    expect([for (final s in steps) s.id], ids);
    expect(steps.last.content.exercise, choice);
  });

  test("a step's title changed on one device and its exercise on another "
      'both survive', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final (path, _, question) = await shared(phone, laptop);
    const fixed = SingleChoice(options: ['は', 'が', 'を'], correct: 0);

    await phone.paths.saveStep(
      question.stepId,
      step(StepKind.singleChoice, 'は or が?', choice),
      basedOn: {question.revisionId},
    );
    await laptop.paths.saveStep(
      question.stepId,
      step(StepKind.singleChoice, 'Which marks the topic?', fixed),
      basedOn: {question.revisionId},
    );
    await syncBoth(phone, laptop);

    for (final device in [phone, laptop]) {
      final merged = (await device.paths.stepsOf(path)).last;
      expect(merged.content.title, 'は or が?');
      expect(merged.content.exercise, fixed);
      expect(merged.hasConflict, isFalse);
    }
  });

  test('answers on two devices both count, and a fresh start on one '
      'reaches the other', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final (_, info, question) = await shared(phone, laptop);
    final kinds = {
      info.stepId: StepKind.info,
      question.stepId: StepKind.singleChoice,
    };

    await phone.pathProgress.record(info.stepId, AnswerOutcome.continued);
    await laptop.pathProgress.record(
      question.stepId,
      AnswerOutcome.right,
      const SingleChoiceAnswer(0),
    );
    await syncBoth(phone, laptop);
    for (final device in [phone, laptop]) {
      final progress = await device.pathProgress.of(kinds);
      expect([for (final p in progress.values) p.done], [true, true]);
    }

    await phone.pathProgress.reset(kinds.keys.toSet());
    await syncBoth(phone, laptop);

    final afresh = await laptop.pathProgress.of(kinds);
    expect(afresh.values.any((p) => p.done), isFalse);
  });

  test("a deleted path's content is blank on the server, and its answers "
      'go', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final (path, info, _) = await shared(phone, laptop);
    await phone.pathProgress.record(info.stepId, AnswerOutcome.continued);
    await syncBoth(phone, laptop);

    await phone.paths.deletePath(path);
    await phone.sync();
    await laptop.sync();

    expect(await laptop.paths.stepsOf(path), isEmpty);
    // The engine keeps deleted rows until the space is deleted, so their
    // content has to be gone (ADR 0002, rule 2).
    // SELECT "payload" FROM "learning_path_step_revision" WHERE "stepId" = $1
    final revisions = await queryServer(
      'SELECT "payload" FROM "learning_path_step_revision" '
      'WHERE "stepId" = @id:uuid',
      {'id': info.stepId},
    );
    expect(revisions, isNotEmpty);
    expect([for (final row in revisions) row.single], everyElement(isEmpty));
    // SELECT "payload" FROM "learning_path" WHERE "id" = $1
    final paths = await queryServer(
      'SELECT "payload" FROM "learning_path" WHERE "id" = @id:uuid',
      {'id': path},
    );
    expect([for (final row in paths) row.single], everyElement(isEmpty));
  });
}
