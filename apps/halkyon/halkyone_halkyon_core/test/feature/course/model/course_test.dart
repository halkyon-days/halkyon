import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:test/test.dart';

/// A course of [steps], each (id, what it needs, whether it is done), in
/// that order, with no stages of its own: stages worked out from the needs,
/// as a course before ADR 0079's A4.
Course _course(List<(String, Set<String>, bool)> steps) => Course(
  id: 'course',
  content: CourseContent(title: 'Cloud', description: RichContent.empty()),
  steps: [
    for (final (index, (id, needs, done)) in steps.indexed)
      CourseStep(
        id: id,
        courseId: 'course',
        position: 'a$index',
        content: StepContent(
          subject: OwnSubject(title: id, description: RichContent.empty()),
          needs: needs,
          done: done ? DateTime(2026, 12, 8) : null,
        ),
      ),
  ],
);

/// A course of named [stages], (id, name), and [steps], each (id, its
/// stage, what it needs, whether it is done), in that order.
Course _staged(
  List<(String, String?)> stages,
  List<(String, String?, Set<String>, bool)> steps,
) => Course(
  id: 'course',
  content: CourseContent(
    title: 'Cloud',
    description: RichContent.empty(),
    stages: [for (final (id, name) in stages) CourseStage(id: id, name: name)],
  ),
  steps: [
    for (final (index, (id, stage, needs, done)) in steps.indexed)
      CourseStep(
        id: id,
        courseId: 'course',
        position: 'a$index',
        content: StepContent(
          subject: OwnSubject(title: id, description: RichContent.empty()),
          needs: needs,
          done: done ? DateTime(2026, 12, 8) : null,
          stage: stage,
        ),
      ),
  ],
);

List<List<String>> _ids(List<StagedSteps> stages) => [
  for (final (stage: _, :steps) in stages) [for (final step in steps) step.id],
];

void main() {
  group('a step (ADR 0079, D4, A4)', () {
    // Foundations: Linux, then Bash; Programming: Dart, then Flutter
    final cloud = _staged(
      [('foundations', 'Foundations'), ('programming', 'Programming')],
      [
        ('linux', 'foundations', {}, true),
        ('bash', 'foundations', {'linux'}, false),
        ('dart', 'programming', {}, false),
        ('flutter', 'programming', {'dart'}, false),
      ],
    );

    test('is done once marked so, whatever it waits on', () {
      final course = _staged(
        [('a', null), ('b', null)],
        [
          ('dart', 'a', {}, false),
          ('flutter', 'b', {}, true),
        ],
      );
      expect(course.stateOf(course.step('flutter')!), CourseStepState.done);
    });

    test('is open once every earlier stage is done and every step of its '
        'own stage it needs', () {
      expect(cloud.stateOf(cloud.step('bash')!), CourseStepState.open);
      final done = _staged(
        [('foundations', null), ('programming', null)],
        [
          ('linux', 'foundations', {}, true),
          ('dart', 'programming', {}, false),
        ],
      );
      expect(done.stateOf(done.step('dart')!), CourseStepState.open);
    });

    test('waits while an earlier stage is not done, naming the first', () {
      final dart = cloud.step('dart')!;
      expect(cloud.stateOf(dart), CourseStepState.waiting);
      expect(cloud.waitingStage(dart)?.id, 'foundations');
      expect(cloud.waitingOn(dart), isEmpty);
    });

    test('waits while a step of its stage it needs is not done, naming '
        'those', () {
      final course = _staged(
        [('programming', null)],
        [
          ('dart', 'programming', {}, false),
          ('flutter', 'programming', {'dart'}, false),
        ],
      );
      final flutter = course.step('flutter')!;
      expect(course.stateOf(flutter), CourseStepState.waiting);
      expect(course.waitingStage(flutter), isNull);
      expect(course.waitingOn(flutter), {'dart'});
    });

    test('an empty stage is done, and needs on steps gone or of other '
        'stages count no more', () {
      final course = _staged(
        [('empty', null), ('programming', null), ('later', null)],
        [
          ('flutter', 'programming', {'dart', 'later'}, false),
          ('later', 'later', {}, false),
        ],
      );
      final flutter = course.step('flutter')!;
      expect(course.stateOf(flutter), CourseStepState.open);
      expect(course.waitingOn(flutter), isEmpty);
    });
  });

  group('stages (A4)', () {
    test("are the course's own, each holding its steps in their order, an "
        'empty one too', () {
      final course = _staged(
        [('foundations', 'Foundations'), ('empty', null), ('k8s', 'K8s')],
        [
          ('docker', 'k8s', {}, false),
          ('linux', 'foundations', {}, false),
          ('kubernetes', 'k8s', {'docker'}, false),
        ],
      );
      expect(
        [for (final s in course.stages) s.stage.name],
        [
          'Foundations',
          null,
          'K8s',
        ],
      );
      expect(_ids(course.stages), [
        ['linux'],
        <String>[],
        ['docker', 'kubernetes'],
      ]);
      expect(course.stageIndexOf('kubernetes'), 2);
      expect(course.hasOwnStages, isTrue);
    });

    test('a step naming no stage of the course stands where its needs put '
        'it, within the stages there are', () {
      final course = _staged(
        [('one', null), ('two', null)],
        [
          ('linux', 'one', {}, false),
          ('bash', null, {'linux'}, false),
          ('docker', 'gone', {'bash'}, false),
          ('git', null, {}, false),
        ],
      );
      expect(_ids(course.stages), [
        ['linux', 'git'],
        ['bash', 'docker'],
      ]);
    });

    test('without stages of its own, a course has them worked out from the '
        'needs, as before, unnamed, with ids every device makes alike', () {
      final course = _course([
        ('linux', {}, false),
        ('git', {}, false),
        ('dart', {'linux'}, false),
        ('flutter', {'dart'}, false),
        ('prometheus', {'linux'}, false),
        ('cilium', {'linux'}, false),
        ('cka', {'flutter', 'git', 'cilium'}, false),
      ]);
      expect(course.hasOwnStages, isFalse);
      expect(_ids(course.stages), [
        ['linux', 'git'],
        ['dart', 'prometheus', 'cilium'],
        ['flutter'],
        ['cka'],
      ]);
      expect(
        [for (final s in course.stages) s.stage],
        [
          for (var n = 1; n <= 4; n++) CourseStage(id: 'stage-$n'),
        ],
      );
    });

    test('ordered by position, not by how they were listed', () {
      final course = _course([('a', {}, false), ('b', {}, false)]);
      final swapped = Course(
        id: course.id,
        content: course.content,
        steps: [
          course.steps[1].at('a0'),
          course.steps[0].at('a1'),
        ],
      );
      expect(_ids(swapped.stages), [
        ['b', 'a'],
      ]);
      expect([for (final step in swapped.steps) step.id], ['b', 'a']);
    });

    test('none for a course without steps or stages', () {
      expect(_course([]).stages, isEmpty);
    });

    test("a stage's columns: a step one column after the latest step of "
        'its stage it needs, those needing none of it in the first', () {
      final course = _staged(
        [('foundations', null), ('programming', null)],
        [
          ('linux', 'foundations', {}, false),
          ('dart', 'programming', {'linux'}, false),
          ('go', 'programming', {}, false),
          ('flutter', 'programming', {'dart'}, false),
          ('app', 'programming', {'flutter', 'go'}, false),
        ],
      );
      List<List<String>> columns(int stage) => [
        for (final column in course.columnsOf(stage))
          [for (final step in column) step.id],
      ];
      expect(columns(0), [
        ['linux'],
      ]);
      expect(columns(1), [
        ['dart', 'go'],
        ['flutter'],
        ['app'],
      ]);
    });

    test('a step may need only steps of its own stage', () {
      final course = _staged(
        [('foundations', null), ('programming', null)],
        [
          ('linux', 'foundations', {}, false),
          ('dart', 'programming', {}, false),
          ('flutter', 'programming', {'dart'}, false),
          ('go', 'programming', {}, false),
        ],
      );
      expect(
        [for (final step in course.mayNeed('dart')) step.id],
        ['go'],
      );
    });
  });

  group('cycles (D3)', () {
    final course = _staged(
      [('programming', null)],
      [
        ('dart', 'programming', {}, false),
        ('flutter', 'programming', {'dart'}, false),
        ('app', 'programming', {'flutter'}, false),
        ('go', 'programming', {}, false),
      ],
    );

    test('a need back on a step needing it, however far, would make one', () {
      expect(course.wouldCycle('dart', {'app'}), isTrue);
      expect(course.wouldCycle('dart', {'flutter'}), isTrue);
      expect(course.wouldCycle('dart', {'dart'}), isTrue);
    });

    test('a need on a step apart would not', () {
      expect(course.wouldCycle('dart', {'go'}), isFalse);
      expect(course.wouldCycle('app', {'dart', 'go'}), isFalse);
      expect(course.wouldCycle('go', {}), isFalse);
    });

    test('the steps a step may need: the others but those needing it', () {
      expect(
        [for (final step in course.mayNeed('flutter')) step.id],
        ['dart', 'go'],
      );
    });
  });

  test('counts the steps done of all', () {
    final course = _course([
      ('linux', {}, true),
      ('git', {}, true),
      ('dart', {}, false),
    ]);
    expect(course.doneCount, 2);
    expect(course.steps, hasLength(3));
  });
}
