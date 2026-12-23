import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/model/course_board.dart';

void main() {
  /// A course of [stages], each its id and its steps, each step's id and
  /// what it needs, in this order; those in [done] done.
  Course course(
    Map<String, Map<String, Set<String>>> stages, {
    Set<String> done = const {},
  }) => Course(
    id: 'course',
    content: CourseContent(
      title: 'Cloud',
      description: RichContent.empty(),
      stages: [for (final id in stages.keys) CourseStage(id: id)],
    ),
    steps: [
      for (final (index, (stage, id, needs)) in [
        for (final MapEntry(key: stage, value: steps) in stages.entries)
          for (final MapEntry(key: id, value: needs) in steps.entries)
            (stage, id, needs),
      ].indexed)
        CourseStep(
          id: id,
          courseId: 'course',
          position: 'a${index.toString().padLeft(2, '0')}',
          content: StepContent(
            subject: OwnSubject(title: id, description: RichContent.empty()),
            needs: needs,
            done: done.contains(id) ? DateTime(2026, 12, 18) : null,
            stage: stage,
          ),
        ),
    ],
  );

  const m = BoardMetrics(
    stepWidth: 200,
    stepHeight: 100,
    headerHeight: 30,
    stageGap: 60,
    columnGap: 40,
    stepGap: 10,
    padding: 10,
    newStageWidth: 100,
    newStageHeight: 50,
  );

  // Foundations: Linux, then Bash; Programming: Dart and Go, then Flutter,
  // which needs Linux too, of the stage before; and an empty stage.
  final cloud = course(
    {
      'foundations': {
        'linux': {},
        'bash': {'linux'},
      },
      'programming': {
        'dart': {},
        'go': {},
        'flutter': {'dart', 'linux'},
      },
      'empty': {},
    },
    done: {'linux'},
  );

  BoardBox? boxOf(CourseBoardLayout layout, String id) => layout.steps[id]?.box;

  group('across', () {
    final layout = courseBoardLayout(
      cloud,
      flow: BoardFlow.across,
      metrics: m,
    );

    test('a frame each stage, side by side, each as wide as its columns, '
        'all as tall as the tallest, then room for a new stage', () {
      expect(layout.frames, const [
        BoardBox(left: 0, top: 0, width: 460, height: 270),
        BoardBox(left: 520, top: 0, width: 460, height: 270),
        BoardBox(left: 1040, top: 0, width: 220, height: 270),
      ]);
      expect(
        layout.newStage,
        const BoardBox(left: 1320, top: 0, width: 100, height: 270),
      );
      expect(layout.width, 1420);
      expect(layout.height, 270);
    });

    test("in a frame, a column for each step's depth in its stage, steps "
        'one below the other from the top', () {
      expect(boxOf(layout, 'linux')?.left, 10);
      expect(boxOf(layout, 'bash')?.left, 250);
      expect(boxOf(layout, 'dart')?.left, 530);
      expect(boxOf(layout, 'go')?.left, 530);
      expect(boxOf(layout, 'flutter')?.left, 770);
      expect(boxOf(layout, 'linux')?.top, 40);
      expect(boxOf(layout, 'dart')?.top, 40);
      expect(boxOf(layout, 'go')?.top, 150);
      expect(boxOf(layout, 'flutter')?.top, 40);
      expect(layout.steps['flutter']?.stage, 1);
      expect(layout.steps['flutter']?.column, 1);
    });

    test('a link for each need within a stage, done where the step needed '
        'is; none across stages', () {
      expect(layout.links, [
        (from: 'linux', to: 'bash', done: true),
        (from: 'dart', to: 'flutter', done: false),
      ]);
    });

    test('right to left, mirrored', () {
      final mirrored = courseBoardLayout(
        cloud,
        flow: BoardFlow.across,
        rightToLeft: true,
        metrics: m,
      );
      expect(boxOf(mirrored, 'linux')?.left, 1210);
      expect(mirrored.frames.first.left, 960);
      expect(mirrored.newStage.left, 0);
    });

    test('a course without stages, room for a new one alone', () {
      final empty = courseBoardLayout(
        course({}),
        flow: BoardFlow.across,
        metrics: m,
      );
      expect(empty.frames, isEmpty);
      expect(empty.newStage.left, 0);
      expect(empty.width, 100);
    });
  });

  group('down', () {
    final layout = courseBoardLayout(
      cloud,
      flow: BoardFlow.down,
      width: 440,
      metrics: m,
    );

    test('a frame each stage, one below the other, the whole width, then '
        'room for a new stage', () {
      expect(layout.frames, const [
        BoardBox(left: 0, top: 0, width: 440, height: 300),
        BoardBox(left: 0, top: 360, width: 440, height: 300),
        BoardBox(left: 0, top: 720, width: 440, height: 110),
      ]);
      expect(
        layout.newStage,
        const BoardBox(left: 0, top: 890, width: 440, height: 50),
      );
      expect(layout.height, 940);
    });

    test("a column's steps in rows of two where they fit, a row short of "
        "steps centred, the next column's below", () {
      expect(
        boxOf(layout, 'linux'),
        const BoardBox(
          left: 117.5,
          top: 40,
          width: 205,
          height: 100,
        ),
      );
      expect(boxOf(layout, 'bash')?.top, 180);
      expect(boxOf(layout, 'dart')?.left, 10);
      expect(boxOf(layout, 'go')?.left, 225);
      expect(boxOf(layout, 'go')?.top, 400);
      expect(boxOf(layout, 'flutter')?.top, 540);
    });

    test('one a row where two would be narrower than the narrowest', () {
      final narrow = courseBoardLayout(
        cloud,
        flow: BoardFlow.down,
        width: 300,
        metrics: m,
      );
      expect(boxOf(narrow, 'dart')?.width, 280);
      expect(
        boxOf(narrow, 'go')?.top,
        boxOf(narrow, 'dart')!.bottom + m.stepGap,
      );
    });
  });

  group('a link skipping columns across', () {
    // A, then B, then C, then D needing C and A: its link from A skips two
    // columns.
    final skipping = course({
      'stage': {
        'a': {},
        'b': {'a'},
        'c': {'b'},
        'd': {'c', 'a'},
      },
    });
    final layout = courseBoardLayout(
      skipping,
      flow: BoardFlow.across,
      metrics: m,
    );
    BoardLink link(String from, String to) =>
        layout.links.firstWhere((l) => l.from == from && l.to == to);

    test('runs around the steps between where its curve would cross '
        'one', () {
      expect(boardDetour(layout, link('a', 'd'), m), [
        (x: 210.0, y: 90.0),
        (x: 230.0, y: 90.0),
        (x: 230.0, y: 145.0),
        (x: 710.0, y: 145.0),
        (x: 710.0, y: 90.0),
        (x: 730.0, y: 90.0),
      ]);
    });

    test('right to left, mirrored', () {
      final mirrored = courseBoardLayout(
        skipping,
        flow: BoardFlow.across,
        rightToLeft: true,
        metrics: m,
      );
      final detour = boardDetour(
        mirrored,
        link('a', 'd'),
        m,
        rightToLeft: true,
      );
      expect(detour?.first.x, mirrored.steps['a']!.box.left);
      expect(detour?[1].x, mirrored.steps['a']!.box.left - 20);
      expect(detour?.last.x, mirrored.steps['d']!.box.right);
    });

    test('keeps its curve between columns next to each other', () {
      for (final l in layout.links) {
        final next =
            layout.steps[l.to]!.column == layout.steps[l.from]!.column + 1;
        expect(boardDetour(layout, l, m) == null, next);
      }
    });
  });
}
