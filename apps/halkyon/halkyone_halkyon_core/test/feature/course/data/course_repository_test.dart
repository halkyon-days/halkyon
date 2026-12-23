import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/course/data/course_payload.dart';
import 'package:halkyone_halkyon_core/feature/course/data/course_repository.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:test/test.dart';

CourseContent _titled(String title) =>
    CourseContent(title: title, description: RichContent.empty());

OwnSubject _own(String title) =>
    OwnSubject(title: title, description: RichContent.empty());

void main() {
  late FakeCourseGateway gateway;
  late CourseRepository courses;

  setUp(() {
    gateway = FakeCourseGateway();
    courses = CourseRepository(gateway);
    addTearDown(courses.dispose);
  });

  Future<Course> course(String id) async =>
      (await courses.read()).singleWhere((course) => course.id == id);

  List<String> titles(Course course) => [
    for (final step in course.steps)
      switch (step.content.subject) {
        OwnSubject(:final title) => title,
        StudysetSubject(:final studysetId, :final tag) =>
          '$studysetId${tag == null ? '' : '#${tag.name}'}',
      },
  ];

  group('a course (ADR 0079, D2)', () {
    test('is made, read back, changed and deleted with its steps', () async {
      final id = await courses.create(_titled('Cloud'));
      await courses.addStep(id, _own('Linux'));
      final other = await courses.create(_titled('Japanese'));
      await courses.addStep(other, _own('Kana'));
      expect((await course(id)).content.title, 'Cloud');

      await courses.update(id, _titled('Cloud engineering'));
      expect((await course(id)).content.title, 'Cloud engineering');

      await courses.delete(id);
      expect([for (final c in await courses.read()) c.id], [other]);
      expect(await gateway.steps(), hasLength(1), reason: 'its steps went too');
    });

    test('a blank title is refused', () {
      expect(courses.create(_titled('  ')), throwsArgumentError);
    });

    test('everyone following it hears of a change, a synced one too', () async {
      final seen = <List<Course>>[];
      final subscription = courses.watch().listen(seen.add);
      addTearDown(subscription.cancel);
      await pumpQueue();
      final id = await courses.create(_titled('Cloud'));
      await pumpQueue();
      expect(seen.last.single.id, id);

      gateway.receiveRemoteCourse(
        'course-remote',
        encodeCoursePayload(_titled('Go')),
      );
      await pumpQueue();
      expect(seen.last, hasLength(2));
    });

    test('one from a newer app, or a step of one, is left out and left '
        'alone', () async {
      final id = await courses.create(_titled('Cloud'));
      gateway
        ..receiveRemoteCourse('course-new', encodePayload(99, {'title': 'x'}))
        ..receiveRemoteStep((
          id: 'step-new',
          courseId: id,
          position: 'a0',
          done: null,
          payload: encodePayload(99, {'subject': 'x'}),
        ));
      expect([for (final c in await courses.read()) c.id], [id]);
      expect((await course(id)).steps, isEmpty);
      expect(await gateway.steps(), hasLength(1));
    });
  });

  group("shared (A5): a course's space, the person's own marks", () {
    test('a favourite is made and taken back; another member marking a '
        "step done changes nothing in the person's course", () async {
      final id = await courses.create(_titled('Cloud'));
      final step = await courses.addStep(id, _own('Dart'));
      await courses.star(id, starred: true);
      var read = await course(id);
      expect(read.starredAt, isNotNull);
      expect(read.space, gateway.spaceOf(id));

      await courses.markDone(step, DateTime(2026, 12, 8));
      final [row] = await gateway.steps();
      expect(
        decodePayload(row.payload, newestSchema: stepSchemaVersion),
        isNot(contains('done')),
        reason: "the shared step never carries one member's mark",
      );

      await courses.star(id, starred: false);
      read = await course(id);
      expect(read.starredAt, isNull);
      expect(read.step(step)!.content.done, DateTime(2026, 12, 8));
    });

    test('is archived and taken out again, for the person '
        'alone, a Viewer too (A6)', () async {
      final id = await courses.create(_titled('Cloud'));
      gateway.receiveSharing(id, viewOnly: true, owned: false);
      await courses.archive(id);
      final read = await course(id);
      expect(read.isArchived, isTrue);
      expect(read.content.title, 'Cloud');

      await courses.unarchive(id);
      expect((await course(id)).isArchived, isFalse);
    });

    test("is read as shared, a Viewer's as view-only and another's; the "
        "person's alone as neither, and theirs", () async {
      final mine = await courses.create(_titled('Cloud'));
      final theirs = await courses.create(_titled('Go'));
      gateway.receiveSharing(theirs, viewOnly: true, owned: false);
      final read = {for (final c in await courses.read()) c.id: c};
      expect(
        (read[mine]!.shared, read[mine]!.viewOnly, read[mine]!.owned),
        (false, false, true),
      );
      expect(
        (read[theirs]!.shared, read[theirs]!.viewOnly, read[theirs]!.owned),
        (true, true, false),
      );
    });

    test('a step marked done that is no step here is refused', () async {
      await courses.create(_titled('Cloud'));
      await expectLater(
        courses.markDone('step-none', DateTime(2026, 12, 8)),
        throwsArgumentError,
      );
    });
  });

  group('steps (D3)', () {
    late String cloud;

    setUp(() async => cloud = await courses.create(_titled('Cloud')));

    test('are added at the end, in order', () async {
      await courses.addStep(cloud, _own('Linux'));
      await courses.addStep(
        cloud,
        const StudysetSubject(studysetId: 'git-book'),
      );
      await courses.addStep(cloud, _own('Codeberg'));
      expect(titles(await course(cloud)), ['Linux', 'git-book', 'Codeberg']);
    });

    test("a book's chapters at once, each needing the one before, the first "
        'what it was given (Q3)', () async {
      final linux = await courses.addStep(cloud, _own('Linux'));
      final ids = await courses.addChapters(
        cloud,
        'git-book',
        [
          (id: 't1', name: 'Ch. 1'),
          (id: 't2', name: 'Ch. 2'),
          (id: 't3', name: 'Ch. 3'),
        ],
        needs: {linux},
      );
      final read = await course(cloud);
      expect(titles(read), [
        'Linux',
        'git-book#Ch. 1',
        'git-book#Ch. 2',
        'git-book#Ch. 3',
      ]);
      expect(read.step(ids[0])!.content.needs, {linux});
      expect(read.step(ids[1])!.content.needs, {ids[0]});
      expect(read.step(ids[2])!.content.needs, {ids[1]});
      expect(
        read.step(ids[0])!.content.subject,
        const StudysetSubject(
          studysetId: 'git-book',
          tag: (id: 't1', name: 'Ch. 1'),
        ),
      );
    });

    test('need others of their course; a need making a cycle is refused, '
        'as is one outside the course', () async {
      final dart = await courses.addStep(cloud, _own('Dart'));
      final flutter = await courses.addStep(
        cloud,
        _own('Flutter'),
        needs: {dart},
      );
      final elsewhere = await courses.addStep(
        await courses.create(_titled('Other')),
        _own('Elsewhere'),
      );

      await expectLater(courses.setNeeds(dart, {flutter}), throwsArgumentError);
      await expectLater(courses.setNeeds(dart, {dart}), throwsArgumentError);
      await expectLater(
        courses.setNeeds(flutter, {elsewhere}),
        throwsArgumentError,
      );
      await expectLater(
        courses.addStep(cloud, _own('App'), needs: {elsewhere}),
        throwsArgumentError,
      );
      expect((await course(cloud)).step(dart)!.content.needs, isEmpty);

      final app = await courses.addStep(cloud, _own('App'));
      await courses.setNeeds(app, {dart, flutter});
      expect((await course(cloud)).step(app)!.content.needs, {dart, flutter});
    });

    test('are marked done on a day, and unmarked (D4)', () async {
      final dart = await courses.addStep(cloud, _own('Dart'));
      final flutter = await courses.addStep(
        cloud,
        _own('Flutter'),
        needs: {dart},
      );
      await courses.markDone(dart, DateTime(2026, 12, 8, 21, 30));
      var read = await course(cloud);
      expect(read.step(dart)!.content.done, DateTime(2026, 12, 8));
      expect(read.stateOf(read.step(flutter)!), CourseStepState.open);

      await courses.unmarkDone(dart);
      read = await course(cloud);
      expect(read.step(dart)!.content.done, isNull);
      expect(read.stateOf(read.step(flutter)!), CourseStepState.waiting);
    });

    test('change what they are, keeping their needs and mark', () async {
      final dart = await courses.addStep(cloud, _own('Dart'));
      final flutter = await courses.addStep(
        cloud,
        _own('Flutter'),
        needs: {dart},
      );
      await courses.markDone(flutter, DateTime(2026, 12, 8));
      await courses.updateSubject(
        flutter,
        const StudysetSubject(studysetId: 'flutter-book', topics: false),
      );
      final step = (await course(cloud)).step(flutter)!;
      expect(
        step.content.subject,
        const StudysetSubject(studysetId: 'flutter-book', topics: false),
      );
      expect(step.content.needs, {dart});
      expect(step.content.done, DateTime(2026, 12, 8));
    });

    test('move', () async {
      final a = await courses.addStep(cloud, _own('A'));
      await courses.addStep(cloud, _own('B'));
      await courses.addStep(cloud, _own('C'));
      await courses.move(a, 2);
      expect(titles(await course(cloud)), ['B', 'C', 'A']);
      await courses.move(a, 0);
      expect(titles(await course(cloud)), ['A', 'B', 'C']);
    });

    test('removed, are needed by none any more', () async {
      final dart = await courses.addStep(cloud, _own('Dart'));
      final go = await courses.addStep(cloud, _own('Go'));
      final flutter = await courses.addStep(
        cloud,
        _own('Flutter'),
        needs: {dart, go},
      );
      await courses.removeStep(dart);
      final read = await course(cloud);
      expect(titles(read), ['Go', 'Flutter']);
      expect(read.step(flutter)!.content.needs, {go});
    });

    test('of a course gone are left out', () async {
      gateway.receiveRemoteStep((
        id: 'step-orphan',
        courseId: 'course-gone',
        position: 'a0',
        done: null,
        payload: encodeStepPayload(StepContent(subject: _own('Lost'))),
      ));
      expect([for (final c in await courses.read()) c.id], [cloud]);
      expect((await course(cloud)).steps, isEmpty);
    });
  });

  group('stages (A4)', () {
    late String cloud;

    setUp(() async => cloud = await courses.create(_titled('Cloud')));

    String? stageOf(Course course, String stepId) =>
        course.step(stepId)!.content.stage;

    test('a new course has one stage, unnamed, which steps join', () async {
      final read = await course(cloud);
      expect(read.content.stages, hasLength(1));
      expect(read.content.stages.single.name, isNull);
      final linux = await courses.addStep(cloud, _own('Linux'));
      expect(
        stageOf(await course(cloud), linux),
        read.content.stages.single.id,
      );
    });

    test('are added, named, moved, and a step added to the one '
        'chosen', () async {
      final foundations = (await course(cloud)).content.stages.single.id;
      final containers = await courses.addStage(cloud, name: 'Containers');
      await courses.renameStage(cloud, foundations, ' Foundations ');
      var read = await course(cloud);
      expect(
        [for (final s in read.content.stages) s.name],
        [
          'Foundations',
          'Containers',
        ],
      );

      await courses.moveStage(cloud, containers, 0);
      read = await course(cloud);
      expect(
        [for (final s in read.content.stages) s.id],
        [
          containers,
          foundations,
        ],
      );
      await courses.renameStage(cloud, containers, '  ');
      expect((await course(cloud)).content.stages.first.name, isNull);

      final docker = await courses.addStep(
        cloud,
        _own('Docker'),
        stage: containers,
      );
      expect(stageOf(await course(cloud), docker), containers);
      final second = await courses.addStage(cloud, at: 1);
      expect((await course(cloud)).content.stages[1].id, second);
    });

    test('a new step joins the stage of the steps it needs, else the last; '
        'it may need only steps of its own stage', () async {
      final first = (await course(cloud)).content.stages.single.id;
      final linux = await courses.addStep(cloud, _own('Linux'));
      final later = await courses.addStage(cloud);
      final bash = await courses.addStep(cloud, _own('Bash'), needs: {linux});
      final docker = await courses.addStep(cloud, _own('Docker'));
      var read = await course(cloud);
      expect(stageOf(read, bash), first);
      expect(stageOf(read, docker), later);

      await expectLater(
        courses.setNeeds(docker, {linux}),
        throwsArgumentError,
      );
      await expectLater(
        courses.addStep(cloud, _own('K8s'), needs: {linux}, stage: later),
        throwsArgumentError,
      );
      read = await course(cloud);
      expect(read.step(docker)!.content.needs, isEmpty);
    });

    test('a step moved to another stage leaves its links to the stage it '
        'left, both ways, and goes where it is put', () async {
      final first = (await course(cloud)).content.stages.single.id;
      final linux = await courses.addStep(cloud, _own('Linux'));
      final bash = await courses.addStep(cloud, _own('Bash'), needs: {linux});
      final later = await courses.addStage(cloud);
      final docker = await courses.addStep(cloud, _own('Docker'));
      final k8s = await courses.addStep(
        cloud,
        _own('K8s'),
        needs: {docker},
      );

      await courses.moveToStage(bash, later, slot: 1);
      var read = await course(cloud);
      expect(stageOf(read, bash), later);
      expect(read.step(bash)!.content.needs, isEmpty);
      expect([for (final s in read.stages[1].steps) s.id], [docker, bash, k8s]);

      await courses.moveToStage(docker, first);
      read = await course(cloud);
      expect(read.step(k8s)!.content.needs, isEmpty);
      expect([for (final s in read.stages[0].steps) s.id], [linux, docker]);
    });

    test('a stage removed hands its steps to the one before, the first to '
        'the one after; undone, all is as it was; the only one '
        'stays', () async {
      final first = (await course(cloud)).content.stages.single.id;
      final linux = await courses.addStep(cloud, _own('Linux'));
      final second = await courses.addStage(cloud, name: 'Containers');
      final docker = await courses.addStep(cloud, _own('Docker'));
      final k8s = await courses.addStep(
        cloud,
        _own('K8s'),
        needs: {docker},
      );
      final before = await course(cloud);

      final undo = await courses.removeStage(cloud, second);
      var read = await course(cloud);
      expect([for (final s in read.content.stages) s.id], [first]);
      expect(stageOf(read, docker), first);
      expect(read.step(k8s)!.content.needs, {docker});

      await courses.restore(undo);
      expect(await course(cloud), before);

      await courses.removeStage(cloud, first);
      read = await course(cloud);
      expect(stageOf(read, linux), second);
      await expectLater(
        courses.removeStage(cloud, second),
        throwsArgumentError,
      );
    });

    test('a course made before stages were its own has them pinned as they '
        'were worked out, by its first change; links between stages '
        'go', () async {
      gateway
        ..receiveRemoteCourse('old', encodeCoursePayload(_titled('Old')))
        ..receiveRemoteStep((
          id: 'linux',
          courseId: 'old',
          position: 'a0',
          done: null,
          payload: encodeStepPayload(StepContent(subject: _own('Linux'))),
        ))
        ..receiveRemoteStep((
          id: 'bash',
          courseId: 'old',
          position: 'a1',
          done: null,
          payload: encodeStepPayload(
            StepContent(subject: _own('Bash'), needs: const {'linux'}),
          ),
        ))
        ..receiveRemoteStep((
          id: 'dart',
          courseId: 'old',
          position: 'a2',
          done: null,
          payload: encodeStepPayload(StepContent(subject: _own('Dart'))),
        ));
      final worked = await course('old');
      expect(worked.hasOwnStages, isFalse);

      await courses.renameStage('old', 'stage-2', 'Shell');
      final read = await course('old');
      expect(read.content.stages, const [
        CourseStage(id: 'stage-1'),
        CourseStage(id: 'stage-2', name: 'Shell'),
      ]);
      expect(stageOf(read, 'linux'), 'stage-1');
      expect(stageOf(read, 'bash'), 'stage-2');
      expect(stageOf(read, 'dart'), 'stage-1');
      expect(read.step('bash')!.content.needs, isEmpty);
      expect(read.stages, hasLength(2));
    });
  });
}

/// Lets the repository's queued reads and their deliveries run.
Future<void> pumpQueue() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}
