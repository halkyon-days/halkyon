import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';

// A course as a board (Halkyon's ADR 0079, A2 to A4, after n8n's canvas):
// each of its stages a frame under its name, its steps nodes in it, standing
// in columns by what they need of their stage, those needs the links between
// them. Laid out from the course alone, so nothing of the layout is kept.

/// How a board flows: [across], its stages frames side by side, read left to
/// right (right to left in a language written so), wider than a phone; or
/// [down], one below the other, on a phone.
enum BoardFlow() {
  across,
  down,
}

/// A box on a board, in logical pixels from the board's top left.
final class const BoardBox({
  required final double left,
  required final double top,
  required final double width,
  required final double height,
}) with Equatable {
  double get right => left + width;
  double get bottom => top + height;
  double get centerX => left + width / 2;
  double get centerY => top + height / 2;

  @override
  List<Object?> get props => [left, top, width, height];
}

/// A link on a board: the step `to` needs the step `from` of its stage,
/// which is `done` or not yet.
typedef BoardLink = ({String from, String to, bool done});

/// Where everything of a course stands on its board.
final class const CourseBoardLayout({
  /// Each step's box, by its id.
  required final Map<String, BoxedStep> steps,

  /// Each stage's frame, its name atop it, the first stage's first.
  required final List<BoardBox> frames,

  /// What each step needs of its stage, from the step needed.
  required final List<BoardLink> links,

  /// Where a stage is added, after the last.
  required final BoardBox newStage,

  /// The board's size.
  required final double width,
  required final double height,
});

/// A step's box, the stage it stands in and its column there.
typedef BoxedStep = ({BoardBox box, int stage, int column});

/// The sizes a board is laid out with.
final class const BoardMetrics({
  final double stepWidth = 240,
  final double stepHeight = 148,

  /// A frame's head, its stage's name.
  final double headerHeight = 44,

  /// Between frames, room for the arrow from one stage to the next.
  final double stageGap = 56,

  /// Between a stage's columns (across) or the rows of its columns (down),
  /// room for the links.
  final double columnGap = 56,

  /// Between steps of a column, or side by side in a row.
  final double stepGap = 16,

  /// Inside a frame around its steps, and twice beneath them: the lanes a
  /// link takes where its curve would cross a step.
  final double padding = 12,

  /// Down, the narrowest a step may be with another beside it.
  final double narrowest = 150,

  /// Where a stage is added: across its width, down its height.
  final double newStageWidth = 160,
  final double newStageHeight = 56,
}) with Equatable {
  @override
  List<Object?> get props => [
    stepWidth,
    stepHeight,
    headerHeight,
    stageGap,
    columnGap,
    stepGap,
    padding,
    narrowest,
    newStageWidth,
    newStageHeight,
  ];
}

/// Lays [course] out on a board flowing [flow]: each stage a frame, its
/// steps in columns by what they need of it (across: a column each, its
/// steps one below the other, top first; down: a column's steps in rows of
/// two where [width] has the room, a row short of steps centred, the next
/// column's below), an empty stage a frame with room for one, and where a
/// stage is added after the last. [rightToLeft] mirrors a board flowing
/// across.
CourseBoardLayout courseBoardLayout(
  Course course, {
  required BoardFlow flow,
  double width = 0,
  bool rightToLeft = false,
  BoardMetrics metrics = const BoardMetrics(),
}) {
  final columns = [
    for (var stage = 0; stage < course.stages.length; stage++)
      course.columnsOf(stage),
  ];
  final links = [
    for (final step in course.steps)
      for (final need in step.content.needs)
        if (course.step(need) case final needed?
            when course.stageIndexOf(need) == course.stageIndexOf(step.id))
          (from: need, to: step.id, done: needed.content.done != null),
  ];
  return switch (flow) {
    BoardFlow.across => _across(columns, links, rightToLeft, metrics),
    BoardFlow.down => _down(columns, links, width, metrics),
  };
}

CourseBoardLayout _across(
  List<List<List<CourseStep>>> stages,
  List<BoardLink> links,
  bool rightToLeft,
  BoardMetrics m,
) {
  double columnHeight(int count) =>
      count * m.stepHeight + math.max(0, count - 1) * m.stepGap;
  final tallest = [
    m.stepHeight,
    for (final columns in stages)
      for (final column in columns) columnHeight(column.length),
  ].reduce(math.max);
  final frameHeight = m.headerHeight + m.padding + tallest + 2 * m.padding;
  final steps = <String, BoxedStep>{};
  final frames = <BoardBox>[];
  var x = 0.0;
  for (final (stage, columns) in stages.indexed) {
    final count = math.max(1, columns.length);
    final frameWidth =
        2 * m.padding + count * m.stepWidth + (count - 1) * m.columnGap;
    frames.add(
      BoardBox(left: x, top: 0, width: frameWidth, height: frameHeight),
    );
    for (final (index, column) in columns.indexed) {
      for (final (row, step) in column.indexed) {
        steps[step.id] = (
          box: BoardBox(
            left: x + m.padding + index * (m.stepWidth + m.columnGap),
            top: m.headerHeight + m.padding + row * (m.stepHeight + m.stepGap),
            width: m.stepWidth,
            height: m.stepHeight,
          ),
          stage: stage,
          column: index,
        );
      }
    }
    x += frameWidth + m.stageGap;
  }
  final newStage = BoardBox(
    left: x,
    top: 0,
    width: m.newStageWidth,
    height: frameHeight,
  );
  final width = x + m.newStageWidth;
  BoardBox mirrored(BoardBox box) => rightToLeft
      ? BoardBox(
          left: width - box.right,
          top: box.top,
          width: box.width,
          height: box.height,
        )
      : box;
  return CourseBoardLayout(
    steps: {
      for (final MapEntry(key: id, value: (:box, :stage, :column))
          in steps.entries)
        id: (box: mirrored(box), stage: stage, column: column),
    },
    frames: [for (final frame in frames) mirrored(frame)],
    links: links,
    newStage: mirrored(newStage),
    width: width,
    height: frameHeight,
  );
}

CourseBoardLayout _down(
  List<List<List<CourseStep>>> stages,
  List<BoardLink> links,
  double width,
  BoardMetrics m,
) {
  final inside = width - 2 * m.padding;
  final perRow = inside >= 2 * m.narrowest + m.stepGap ? 2 : 1;
  final stepWidth = math.min(
    (inside - (perRow - 1) * m.stepGap) / perRow,
    perRow == 1 ? inside : m.stepWidth * 1.5,
  );
  final steps = <String, BoxedStep>{};
  final frames = <BoardBox>[];
  var y = 0.0;
  for (final (stage, columns) in stages.indexed) {
    var top = y + m.headerHeight + m.padding;
    var bottom = top + m.stepHeight / 2;
    for (final (index, column) in columns.indexed) {
      for (var first = 0; first < column.length; first += perRow) {
        final row = column.sublist(
          first,
          math.min(first + perRow, column.length),
        );
        final rowWidth = row.length * stepWidth + (row.length - 1) * m.stepGap;
        for (final (place, step) in row.indexed) {
          steps[step.id] = (
            box: BoardBox(
              left:
                  m.padding +
                  (inside - rowWidth) / 2 +
                  place * (stepWidth + m.stepGap),
              top: top,
              width: stepWidth,
              height: m.stepHeight,
            ),
            stage: stage,
            column: index,
          );
        }
        bottom = top + m.stepHeight;
        top = bottom + m.stepGap;
      }
      top = bottom + m.columnGap;
    }
    final frameBottom = bottom + 2 * m.padding;
    frames.add(
      BoardBox(left: 0, top: y, width: width, height: frameBottom - y),
    );
    y = frameBottom + m.stageGap;
  }
  return CourseBoardLayout(
    steps: steps,
    frames: frames,
    links: links,
    newStage: BoardBox(left: 0, top: y, width: width, height: m.newStageHeight),
    width: width,
    height: y + m.newStageHeight,
  );
}

/// A point on a board.
typedef BoardPoint = ({double x, double y});

/// The way [link] takes across [layout] where n8n's curve from one step to
/// the other would cross a step of a column between: out of its step into
/// the gap after its column, across above or below the columns between
/// (above where they leave room beneath the frame's head and that is
/// nearer), and into its step from the gap before; its corners, from end to
/// end. Null where the curve crosses no step, as between columns next to
/// each other.
List<BoardPoint>? boardDetour(
  CourseBoardLayout layout,
  BoardLink link,
  BoardMetrics metrics, {
  bool rightToLeft = false,
}) {
  final from = layout.steps[link.from];
  final to = layout.steps[link.to];
  if (from == null ||
      to == null ||
      from.stage != to.stage ||
      to.column - from.column < 2) {
    return null;
  }
  final between = [
    for (final (:box, :stage, :column) in layout.steps.values)
      if (stage == from.stage && column > from.column && column < to.column)
        box,
  ];
  final (a, b) = (from.box, to.box);
  final start = (x: rightToLeft ? a.left : a.right, y: a.centerY);
  final end = (x: rightToLeft ? b.right : b.left, y: b.centerY);
  if (!_curveCrosses(start, end, between)) {
    return null;
  }
  final room = math.max(metrics.padding, metrics.stepGap) / 2;
  final above = between.map((box) => box.top).reduce(math.min) - room;
  final below = between.map((box) => box.bottom).reduce(math.max) + room;
  final middle = (start.y + end.y) / 2;
  final head = layout.frames[from.stage].top + metrics.headerHeight;
  final y = above > head && (middle - above).abs() < (below - middle).abs()
      ? above
      : below;
  final out = start.x + (rightToLeft ? -1 : 1) * metrics.columnGap / 2;
  final into = end.x - (rightToLeft ? -1 : 1) * metrics.columnGap / 2;
  return [
    start,
    (x: out, y: start.y),
    (x: out, y: y),
    (x: into, y: y),
    (x: into, y: end.y),
    end,
  ];
}

/// Whether n8n's curve from [start] to [end] passes through one of [boxes].
bool _curveCrosses(BoardPoint start, BoardPoint end, List<BoardBox> boxes) {
  final pull = (end.x - start.x) / 2;
  double cubic(double t, double p0, double p1, double p2, double p3) {
    final u = 1 - t;
    return u * u * u * p0 +
        3 * u * u * t * p1 +
        3 * u * t * t * p2 +
        t * t * t * p3;
  }

  for (var i = 0; i <= 64; i++) {
    final t = i / 64;
    final x = cubic(t, start.x, start.x + pull, end.x - pull, end.x);
    final y = cubic(t, start.y, start.y, end.y, end.y);
    for (final box in boxes) {
      if (x >= box.left && x <= box.right && y >= box.top && y <= box.bottom) {
        return true;
      }
    }
  }
  return false;
}
