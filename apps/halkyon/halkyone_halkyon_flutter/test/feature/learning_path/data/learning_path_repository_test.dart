import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_step_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';

void main() {
  late FakeLearningPathGateway gateway;
  late LearningPathRepository paths;

  setUp(() {
    gateway = FakeLearningPathGateway();
    paths = LearningPathRepository(gateway);
  });
  tearDown(() => paths.dispose());

  StepContent titled(StepKind kind, String title) =>
      StepContent.empty(kind).withField(StepField.title, title);

  group('Paths', () {
    test('a new path goes after the others, its titles trimmed', () async {
      await paths.createPath('japanese', LearningPathContent.titled('Kana'));
      await paths.createPath(
        'japanese',
        LearningPathContent(
          title: ' Particles ',
          secondaryTitle: '  ',
          description: RichContent.empty(),
        ),
      );
      await paths.createPath('german', LearningPathContent.titled('Cases'));

      final listed = await paths.pathsOf('japanese');

      expect([for (final p in listed) p.content.title], ['Kana', 'Particles']);
      expect(listed.last.content.secondaryTitle, isNull);
    });

    test('edits a path, the last writer winning', () async {
      final id = await paths.createPath(
        'japanese',
        LearningPathContent.titled('Kana'),
      );

      await paths.updatePath(
        id,
        LearningPathContent(
          title: 'Kana',
          secondaryTitle: '仮名',
          description: RichContent.empty(),
        ),
      );

      expect(
        (await paths.pathsOf('japanese')).single.content.secondaryTitle,
        '仮名',
      );
    });

    test('moves a path between two others', () async {
      for (final title in ['a', 'b', 'c']) {
        await paths.createPath('japanese', LearningPathContent.titled(title));
      }
      final third = (await paths.pathsOf('japanese')).last;

      await paths.movePath('japanese', third.id, toIndex: 0);

      expect(
        [for (final p in await paths.pathsOf('japanese')) p.content.title],
        ['c', 'a', 'b'],
      );
    });

    test('counts the paths of every studyset', () async {
      await paths.createPath('japanese', LearningPathContent.titled('a'));
      await paths.createPath('japanese', LearningPathContent.titled('b'));
      await paths.createPath('german', LearningPathContent.titled('c'));

      expect(await paths.countsByStudyset(), {'japanese': 2, 'german': 1});
    });

    test('deleting a path blanks and deletes its steps first, then itself, '
        'blanked', () async {
      final id = await paths.createPath(
        'japanese',
        LearningPathContent.titled('Secret'),
      );
      final step = await paths.createStep(
        id,
        StepKind.info,
        titled(StepKind.info, 'Secret step'),
      );

      await paths.deletePath(id);

      expect(gateway.deletions, [
        'blank step ${step.stepId}',
        'delete step ${step.stepId}',
        'blank path $id',
        'delete path $id',
      ]);
      expect(gateway.revisionPayloads.values, everyElement(redactedPayload));
      expect(await paths.pathsOf('japanese'), isEmpty);
    });

    test("deletes a studyset's paths and no other's", () async {
      await paths.createPath('japanese', LearningPathContent.titled('a'));
      await paths.createPath('german', LearningPathContent.titled('b'));

      await paths.deleteAllOf('japanese');

      expect(await paths.pathsOf('japanese'), isEmpty);
      expect(await paths.pathsOf('german'), hasLength(1));
    });
  });

  group('Steps', () {
    late String path;

    setUp(() async {
      path = await paths.createPath(
        'japanese',
        LearningPathContent.titled('Particles'),
      );
    });

    test('a new step goes after the others, of the kind it was made', () async {
      await paths.createStep(
        path,
        StepKind.info,
        titled(StepKind.info, 'Read'),
      );
      await paths.createStep(
        path,
        StepKind.singleChoice,
        titled(StepKind.singleChoice, 'Choose'),
      );

      final steps = await paths.stepsOf(path);

      expect([for (final s in steps) s.content.title], ['Read', 'Choose']);
      expect(
        [for (final s in steps) s.kind],
        [
          StepKind.info,
          StepKind.singleChoice,
        ],
      );
    });

    test('steps made together go after the others in their order, as one '
        'change', () async {
      await paths.createStep(
        path,
        StepKind.info,
        titled(StepKind.info, 'First'),
      );
      var changes = 0;
      final counting = paths.changes.listen((_) => changes++);
      addTearDown(counting.cancel);

      final ids = await paths.createSteps(path, [
        (kind: StepKind.info, content: titled(StepKind.info, 'Read')),
        (
          kind: StepKind.singleChoice,
          content: titled(StepKind.singleChoice, 'Choose'),
        ),
      ]);
      await pumpEventQueue();

      final steps = await paths.stepsOf(path);
      expect(
        [for (final s in steps) s.content.title],
        [
          'First',
          'Read',
          'Choose',
        ],
      );
      expect([for (final s in steps.skip(1)) s.id], ids);
      expect(steps.last.kind, StepKind.singleChoice);
      expect(changes, 1);
    });

    test('an edit saved on what it started from merges with another '
        "device's", () async {
      final created = await paths.createStep(
        path,
        StepKind.singleChoice,
        titled(StepKind.singleChoice, 'Particles'),
      );
      gateway.receiveRemoteRevision(
        id: 'srev-9000',
        stepId: created.stepId,
        parents: {created.revisionId},
        payload: encodeStepPayload(
          titled(StepKind.singleChoice, 'Particles').withField(
            StepField.exercise,
            const SingleChoice(options: ['は', 'が'], correct: 0),
          ),
        ),
      );

      await paths.saveStep(
        created.stepId,
        titled(StepKind.singleChoice, 'は or が?'),
        basedOn: {created.revisionId},
      );

      final merged = (await paths.stepsOf(path)).single;
      expect(merged.content.title, 'は or が?');
      expect(
        merged.content.exercise,
        const SingleChoice(options: ['は', 'が'], correct: 0),
      );
      expect(merged.hasConflict, isFalse);
    });

    test('a step of a kind this app does not know is left out', () async {
      await paths.createStep(path, StepKind.info, titled(StepKind.info, 'a'));
      await gateway.insertStep(
        pathId: path,
        position: 'z0',
        kind: 'hologram',
        payload: encodeStepPayload(titled(StepKind.info, 'future')),
      );

      expect(await paths.stepsOf(path), hasLength(1));
    });

    test('moves a step, and deletes one blanked first', () async {
      final a = await paths.createStep(
        path,
        StepKind.info,
        titled(StepKind.info, 'a'),
      );
      await paths.createStep(path, StepKind.info, titled(StepKind.info, 'b'));

      await paths.moveStep(path, a.stepId, toIndex: 1);
      expect(
        [for (final s in await paths.stepsOf(path)) s.content.title],
        [
          'b',
          'a',
        ],
      );

      await paths.deleteStep(a.stepId);
      expect(gateway.deletions, [
        'blank step ${a.stepId}',
        'delete step ${a.stepId}',
      ]);
      expect(
        [for (final s in await paths.stepsOf(path)) s.content.title],
        [
          'b',
        ],
      );
    });

    test('tells of every change, made here or synced from elsewhere', () async {
      var changes = 0;
      final subscription = paths.changes.listen((_) => changes++);
      addTearDown(subscription.cancel);

      final created = await paths.createStep(
        path,
        StepKind.info,
        titled(StepKind.info, 'a'),
      );
      gateway.receiveRemoteRevision(
        id: 'srev-9000',
        stepId: created.stepId,
        parents: {created.revisionId},
        payload: encodeStepPayload(titled(StepKind.info, 'b')),
      );
      await Future<void>.delayed(Duration.zero);

      expect(changes, 2);
    });
  });
}
