import 'dart:ui' show PathMetric;

import 'package:flutter/gestures.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/model/course_board.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What a person changes on a board (ADR 0079, A3, A4, after n8n): a step
/// added after another, a link drawn from one step to another or taken
/// away, a step moved into a stage's frame at a slot among its steps,
/// dropped onto another to run `beside` it, or into a new stage.
typedef BoardEdits = ({
  void Function(String stepId) addAfter,
  void Function(String from, String to) link,
  void Function(String from, String to) unlink,
  void Function(String stepId, String stageId, int slot) moveToStage,
  void Function(String stepId, String besideId) beside,
  void Function(String stepId) toNewStage,
});

/// A course laid out on its board ([layout], flowing [flow], with
/// [metrics]): each stage a frame headed by [stageHeader], an empty one
/// holding [emptyStage], an arrow from each stage to the next, solid once
/// the stage before is done; each step as [stepBuilder] builds it in its
/// box, and the links between steps of a stage beneath, from a step's end
/// to the start of a step needing it, solid where the step needed is done,
/// dashed while it isn't. Steps outside [shown] and their links fade, as a
/// search leaves them out; all show while it is null. Flowing down, a link
/// that would cross a step runs down a lane at its frame's side instead;
/// across, it runs around the columns between.
///
/// With [edits], the board is changed in place, as n8n's: a step's port at
/// its end, tapped, adds a step after it, and dragged onto another step
/// links them; a link tapped offers to be taken away; a step dragged with
/// a mouse or a pen goes into the frame it is dropped in, onto another step
/// to run beside it, or onto [newStage], where a stage is added after the
/// last (on touch, a long press is the step's menu, which moves it too).
class const CourseBoardView({
  required final Course course,
  required final CourseBoardLayout layout,
  required final BoardFlow flow,
  required final BoardMetrics metrics,
  required final Widget Function(int index, CourseStage stage) stageHeader,
  required final Widget Function(int index) emptyStage,
  required final Widget Function(CourseStep step) stepBuilder,
  final Widget? newStage,
  final Set<String>? shown,
  final BoardEdits? edits,
  super.key,
}) extends StatefulWidget {
  /// How faint a step a search leaves out is.
  static const fadedOpacity = 0.3;

  /// A port's size, at a step's end.
  static const portSize = 24.0;

  /// The room around the layout, so that a port at its edge is reached
  /// whole.
  static const margin = portSize / 2;

  /// The board's size: its layout's, with the [margin] around.
  Size get size => Size(layout.width + 2 * margin, layout.height + 2 * margin);

  @override
  State<CourseBoardView> createState() => _CourseBoardViewState();
}

class _CourseBoardViewState() extends State<CourseBoardView> {
  final _board = GlobalKey();

  /// A link being drawn: from the step whose port it left, to where the
  /// pointer is.
  ({String from, Offset to})? _drawing;

  /// A step being dragged: by how far, and where the pointer is.
  ({String id, Offset by, Offset at})? _dragging;

  /// The link tapped, offering to be taken away.
  BoardLink? _selected;

  /// [global] on the board's layout, however the canvas moved and zoomed
  /// it.
  Offset? _onBoard(Offset global) =>
      switch (_board.currentContext?.findRenderObject()) {
        final RenderBox box =>
          box.globalToLocal(global) -
              const Offset(CourseBoardView.margin, CourseBoardView.margin),
        _ => null,
      };

  _Geometry _geometry(BuildContext context) => _Geometry(
    layout: widget.layout,
    flow: widget.flow,
    metrics: widget.metrics,
    rightToLeft: Directionality.of(context) == TextDirection.rtl,
    moved: switch (_dragging) {
      (:final id, :final by, at: _) => (id: id, by: by),
      null => null,
    },
  );

  void _tapped(TapUpDetails details, _Geometry geometry) {
    final link = widget.edits == null
        ? null
        : geometry.linkAt(details.localPosition);
    setState(() => _selected = link);
  }

  void _drawn(_Geometry geometry) {
    final drawing = _drawing;
    setState(() => _drawing = null);
    if (drawing == null) {
      return;
    }
    if (geometry.stepAt(drawing.to) case final to? when to != drawing.from) {
      widget.edits?.link(drawing.from, to);
    }
  }

  void _dropped(_Geometry geometry) {
    final dragging = _dragging;
    setState(() => _dragging = null);
    if (dragging == null) {
      return;
    }
    final edits = widget.edits!;
    final (:id, by: _, :at) = dragging;
    if (geometry.stepAt(at, except: id) case final other?) {
      edits.beside(id, other);
      return;
    }
    if (geometry.frameAt(at) case final stage?) {
      final steps = widget.course.stages[stage].steps;
      final others = [
        for (final step in steps)
          if (step.id != id) step.id,
      ];
      final slot = geometry.slotIn(others, at);
      final own = steps.indexWhere((step) => step.id == id);
      if (own < 0 || slot != own) {
        edits.moveToStage(id, widget.course.stages[stage].stage.id, slot);
      }
      return;
    }
    if (_contains(widget.layout.newStage, at)) {
      edits.toNewStage(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final geometry = _geometry(context);
    final layout = widget.layout;
    final metrics = widget.metrics;
    final shown = widget.shown;
    final edits = widget.edits;
    final dragging = _dragging;
    const margin = CourseBoardView.margin;
    final hovered = dragging == null ? null : geometry.frameAt(dragging.at);
    final overNew = dragging != null && _contains(layout.newStage, dragging.at);

    Positioned at(BoardBox box, {Key? key, required Widget child}) =>
        Positioned(
          key: key,
          left: box.left + margin,
          top: box.top + margin,
          width: box.width,
          height: box.height,
          child: child,
        );

    Widget node(CourseStep step) {
      final (box: original, stage: _, column: _) = layout.steps[step.id]!;
      final box = geometry.boxOf(step.id);
      final lifted = dragging?.id == step.id;
      Widget child = Opacity(
        opacity: shown == null || shown.contains(step.id)
            ? 1
            : CourseBoardView.fadedOpacity,
        child: widget.stepBuilder(step),
      );
      if (lifted) {
        child = DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(blurRadius: 16, offset: Offset(0, 6), spreadRadius: -4),
            ],
          ),
          child: child,
        );
      }
      if (edits != null) {
        child = GestureDetector(
          // a mouse or a pen drags; on touch a long press is its menu
          supportedDevices: const {
            PointerDeviceKind.mouse,
            PointerDeviceKind.stylus,
            PointerDeviceKind.invertedStylus,
          },
          onPanStart: (details) => setState(
            () => _dragging = (
              id: step.id,
              by: Offset.zero,
              at:
                  _onBoard(details.globalPosition) ??
                  Offset(original.centerX, original.centerY),
            ),
          ),
          onPanUpdate: (details) {
            final at = _onBoard(details.globalPosition);
            final start = _dragging;
            if (at == null || start == null) {
              return;
            }
            setState(
              () => _dragging = (
                id: step.id,
                by: start.by + (at - start.at),
                at: at,
              ),
            );
          },
          onPanEnd: (_) => _dropped(geometry),
          onPanCancel: () => setState(() => _dragging = null),
          child: child,
        );
      }
      return at(box, key: ValueKey(('step', step.id)), child: child);
    }

    final selected = _selected;
    final removeAt = selected == null ? null : geometry.middleOf(selected);
    final newStage = widget.newStage;
    return SizedBox.fromSize(
      key: _board,
      size: widget.size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final (index, frame) in layout.frames.indexed)
            at(
              frame,
              key: ValueKey(('frame', widget.course.stages[index].stage.id)),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: hovered == index
                        ? colors.primary
                        : colors.outlineVariant,
                    width: hovered == index ? 2 : 1,
                  ),
                ),
              ),
            ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(margin),
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTapUp: (details) => _tapped(details, geometry),
                child: CustomPaint(
                  painter: _LinksPainter(
                    geometry: geometry,
                    stagesDone: [
                      for (var i = 0; i < widget.course.stages.length; i++)
                        widget.course.stageDone(i),
                    ],
                    done: colors.primary,
                    waiting: colors.outline,
                    shown: shown,
                    selected: selected,
                    drawing: switch (_drawing) {
                      (:final from, :final to) => (
                        from: geometry.portOf(from),
                        to: to,
                      ),
                      null => null,
                    },
                  ),
                ),
              ),
            ),
          ),
          for (final (index, frame) in layout.frames.indexed) ...[
            at(
              BoardBox(
                left: frame.left + metrics.padding,
                top: frame.top,
                width: frame.width - 2 * metrics.padding,
                height: metrics.headerHeight,
              ),
              child: widget.stageHeader(
                index,
                widget.course.stages[index].stage,
              ),
            ),
            if (widget.course.stages[index].steps.isEmpty)
              at(
                BoardBox(
                  left: frame.left + metrics.padding,
                  top: frame.top + metrics.headerHeight,
                  width: frame.width - 2 * metrics.padding,
                  height: frame.height - metrics.headerHeight - metrics.padding,
                ),
                child: widget.emptyStage(index),
              ),
          ],
          if (newStage != null)
            at(
              layout.newStage,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: overNew ? colors.primary : colors.outlineVariant,
                    width: overNew ? 2 : 1,
                  ),
                ),
                child: newStage,
              ),
            ),
          for (final step in widget.course.steps)
            if (step.id != dragging?.id) node(step),
          if (edits != null)
            for (final step in widget.course.steps)
              if (geometry.portOf(step.id) case final port)
                Positioned(
                  key: ValueKey(('port', step.id)),
                  left: port.dx,
                  top: port.dy,
                  width: CourseBoardView.portSize,
                  height: CourseBoardView.portSize,
                  child: _Port(
                    tooltip: l10n.courseBoardAddAfter,
                    onTap: () => edits.addAfter(step.id),
                    onDraw: (global) {
                      final to = _onBoard(global);
                      if (to != null) {
                        setState(() => _drawing = (from: step.id, to: to));
                      }
                    },
                    onDrawn: () => _drawn(geometry),
                    onCancel: () => setState(() => _drawing = null),
                  ),
                ),
          // the step dragged over the rest
          for (final step in widget.course.steps)
            if (step.id == dragging?.id) node(step),
          if ((selected, removeAt) case (final link?, final at?))
            Positioned(
              left: at.dx + margin - 20,
              top: at.dy + margin - 20,
              width: 40,
              height: 40,
              child: IconButton.filledTonal(
                tooltip: l10n.courseBoardRemoveLink,
                icon: const Icon(LucideIcons.x, size: 18),
                onPressed: () {
                  setState(() => _selected = null);
                  edits?.unlink(link.from, link.to);
                },
              ),
            ),
        ],
      ),
    );
  }
}

bool _contains(BoardBox box, Offset point) =>
    point.dx >= box.left &&
    point.dx <= box.right &&
    point.dy >= box.top &&
    point.dy <= box.bottom;

/// A step's port, at its end: tapped, it adds a step after it; dragged, it
/// draws a link to where the pointer goes.
class const _Port({
  required final String tooltip,
  required final VoidCallback onTap,
  required final ValueChanged<Offset> onDraw,
  required final VoidCallback onDrawn,
  required final VoidCallback onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onPanStart: (details) => onDraw(details.globalPosition),
        onPanUpdate: (details) => onDraw(details.globalPosition),
        onPanEnd: (_) => onDrawn(),
        onPanCancel: onCancel,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: colors.primary, width: 1.5),
            ),
            child: Icon(LucideIcons.plus, size: 14, color: colors.primary),
          ),
        ),
      ),
    );
  }
}

/// Where a board's frames, steps, ports and links lie, a step being dragged
/// [moved] where it is.
class _Geometry({
  required final CourseBoardLayout layout,
  required final BoardFlow flow,
  required final BoardMetrics metrics,
  required final bool rightToLeft,
  required final ({String id, Offset by})? moved,
}) {
  /// Each column's top and bottom, by its stage and its place there, to
  /// tell a column's upper rows from its lowest.
  late final Map<(int, int), ({double top, double bottom})> _rows = () {
    final rows = <(int, int), ({double top, double bottom})>{};
    for (final (:box, :stage, :column) in layout.steps.values) {
      final key = (stage, column);
      final known = rows[key];
      rows[key] = (
        top: known == null || box.top < known.top ? box.top : known.top,
        bottom: known == null || box.bottom > known.bottom
            ? box.bottom
            : known.bottom,
      );
    }
    return rows;
  }();

  /// The step [id]'s box, moved if it is being dragged.
  BoardBox boxOf(String id) {
    final box = layout.steps[id]!.box;
    return switch (moved) {
      (id: final movedId, :final by) when movedId == id => BoardBox(
        left: box.left + by.dx,
        top: box.top + by.dy,
        width: box.width,
        height: box.height,
      ),
      _ => box,
    };
  }

  /// The step [id]'s port, at its end.
  Offset portOf(String id) {
    final box = boxOf(id);
    return switch (flow) {
      BoardFlow.across => Offset(
        rightToLeft ? box.left : box.right,
        box.centerY,
      ),
      BoardFlow.down => Offset(box.centerX, box.bottom),
    };
  }

  /// The step whose box holds [point], but [except].
  String? stepAt(Offset point, {String? except}) {
    for (final MapEntry(key: id, value: (:box, stage: _, column: _))
        in layout.steps.entries) {
      if (id != except && _contains(box, point)) {
        return id;
      }
    }
    return null;
  }

  /// The index of the stage whose frame holds [point].
  int? frameAt(Offset point) {
    for (final (index, frame) in layout.frames.indexed) {
      if (_contains(frame, point)) {
        return index;
      }
    }
    return null;
  }

  /// Where among [others], steps of one stage, a step dropped at [point]
  /// goes: after those before it as the board is read.
  int slotIn(List<String> others, Offset point) => others.where((other) {
    final box = layout.steps[other]!.box;
    return switch (flow) {
      BoardFlow.across =>
        (rightToLeft ? box.left > point.dx : box.right < point.dx) ||
            (box.left <= point.dx &&
                point.dx <= box.right &&
                box.centerY < point.dy),
      BoardFlow.down =>
        box.bottom < point.dy ||
            (box.top <= point.dy &&
                point.dy <= box.bottom &&
                box.centerX < point.dx),
    };
  }).length;

  /// The link whose line passes within [reach] of [point].
  BoardLink? linkAt(Offset point, {double reach = 10}) {
    for (final link in layout.links) {
      final (_, _, path) = curveOf(link);
      for (final metric in path.computeMetrics()) {
        for (var at = 0.0; at <= metric.length; at += 4) {
          final tangent = metric.getTangentForOffset(at);
          if (tangent != null && (tangent.position - point).distance <= reach) {
            return link;
          }
        }
      }
    }
    return null;
  }

  /// The middle of [link]'s line.
  Offset? middleOf(BoardLink link) {
    if (!layout.steps.containsKey(link.from) ||
        !layout.steps.containsKey(link.to)) {
      return null;
    }
    final (_, _, path) = curveOf(link);
    for (final metric in path.computeMetrics()) {
      return metric.getTangentForOffset(metric.length / 2)?.position;
    }
    return null;
  }

  /// The arrow from the stage at [index] to the next: its ends.
  (Offset, Offset) arrowAfter(int index) {
    final (a, b) = (layout.frames[index], layout.frames[index + 1]);
    return switch (flow) {
      BoardFlow.across => (
        Offset(rightToLeft ? a.left : a.right, a.centerY),
        Offset(rightToLeft ? b.right : b.left, b.centerY),
      ),
      BoardFlow.down => (
        Offset(a.centerX, a.bottom),
        Offset(b.centerX, b.top),
      ),
    };
  }

  /// The curve of [link], as n8n's, or the way it takes around steps: its
  /// ends and its path.
  (Offset, Offset, Path) curveOf(BoardLink link) {
    final (box: _, :stage, column: fromColumn) = layout.steps[link.from]!;
    final toColumn = layout.steps[link.to]!.column;
    final a = boxOf(link.from);
    final b = boxOf(link.to);
    switch (flow) {
      case BoardFlow.across:
        if (moved == null) {
          if (boardDetour(layout, link, metrics, rightToLeft: rightToLeft)
              case final detour?) {
            final points = [for (final (:x, :y) in detour) Offset(x, y)];
            return (points.first, points.last, _rounded(points));
          }
        }
        final start = Offset(rightToLeft ? a.left : a.right, a.centerY);
        final end = Offset(rightToLeft ? b.right : b.left, b.centerY);
        return (start, end, _bezier(start, end, across: true));
      case BoardFlow.down:
        final from = _rows[(stage, fromColumn)]!;
        final to = _rows[(stage, toColumn)]!;
        final fromLowest = a.bottom >= from.bottom - 0.5;
        final toUppermost = b.top <= to.top + 0.5;
        final next = toColumn == fromColumn + 1;
        if ((fromLowest && toUppermost && next) || moved != null) {
          final start = Offset(a.centerX, a.bottom);
          final end = Offset(b.centerX, b.top);
          return (start, end, _bezier(start, end, across: false));
        }
        final frame = layout.frames[stage];
        bool leftOf(BoardBox box) => box.centerX <= frame.centerX;
        double laneOf(bool left) => left
            ? frame.left + metrics.padding / 2
            : frame.right - metrics.padding / 2;
        // across below the column it leaves
        final below = from.bottom + metrics.columnGap / 2;
        final points = <Offset>[];
        if (fromLowest) {
          points
            ..add(Offset(a.centerX, a.bottom))
            ..add(Offset(a.centerX, below));
        } else {
          final left = leftOf(a);
          points
            ..add(Offset(left ? a.left : a.right, a.centerY))
            ..add(Offset(laneOf(left), a.centerY))
            ..add(Offset(laneOf(left), below));
        }
        if (toUppermost && next) {
          points
            ..add(Offset(b.centerX, below))
            ..add(Offset(b.centerX, b.top));
        } else if (toUppermost) {
          // past columns between: down a lane to just above its own
          final left = leftOf(b);
          final above = to.top - metrics.columnGap / 2;
          points
            ..add(Offset(laneOf(left), below))
            ..add(Offset(laneOf(left), above))
            ..add(Offset(b.centerX, above))
            ..add(Offset(b.centerX, b.top));
        } else {
          final left = leftOf(b);
          points
            ..add(Offset(laneOf(left), below))
            ..add(Offset(laneOf(left), b.centerY))
            ..add(Offset(left ? b.left : b.right, b.centerY));
        }
        return (points.first, points.last, _rounded(points));
    }
  }

  /// n8n's curve from [start] to [end], leaving and arriving [across] or
  /// down.
  static Path _bezier(Offset start, Offset end, {required bool across}) {
    final path = Path()..moveTo(start.dx, start.dy);
    if (across) {
      final pull = (end.dx - start.dx) / 2;
      return path..cubicTo(
        start.dx + pull,
        start.dy,
        end.dx - pull,
        end.dy,
        end.dx,
        end.dy,
      );
    }
    final pull = (end.dy - start.dy) / 2;
    return path..cubicTo(
      start.dx,
      start.dy + pull,
      end.dx,
      end.dy - pull,
      end.dx,
      end.dy,
    );
  }

  /// A path through [points], its corners rounded.
  static Path _rounded(List<Offset> points) {
    const radius = 8.0;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length - 1; i++) {
      final corner = points[i];
      final into = points[i - 1] - corner;
      final out = points[i + 1] - corner;
      if (into.distance == 0 || out.distance == 0) {
        continue;
      }
      final r = [radius, into.distance / 2, out.distance / 2].reduce(
        (a, b) => a < b ? a : b,
      );
      final before = corner + into / into.distance * r;
      final after = corner + out / out.distance * r;
      path
        ..lineTo(before.dx, before.dy)
        ..quadraticBezierTo(corner.dx, corner.dy, after.dx, after.dy);
    }
    path.lineTo(points.last.dx, points.last.dy);
    return path;
  }
}

/// The links of a board, as [CourseBoardView] draws them, the one
/// [selected] stronger, one being [drawing] from a port to the pointer, and
/// the arrows from stage to stage, solid after a stage done.
class const _LinksPainter({
  required final _Geometry geometry,
  required final List<bool> stagesDone,
  required final Color done,
  required final Color waiting,
  required final Set<String>? shown,
  required final BoardLink? selected,
  required final ({Offset from, Offset to})? drawing,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    for (var index = 0; index < geometry.layout.frames.length - 1; index++) {
      final (from, to) = geometry.arrowAfter(index);
      final isDone = stagesDone[index];
      final paint = Paint()
        ..color = isDone ? done : waiting
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      final line = Path()
        ..moveTo(from.dx, from.dy)
        ..lineTo(to.dx, to.dy);
      if (isDone) {
        canvas.drawPath(line, paint);
      } else {
        for (final metric in line.computeMetrics()) {
          _dashed(canvas, metric, paint);
        }
      }
      // its head, pointing into the next stage
      final direction = (to - from) / (to - from).distance;
      final side = Offset(-direction.dy, direction.dx);
      canvas.drawPath(
        Path()
          ..moveTo(to.dx, to.dy)
          ..lineTo(
            (to - direction * 9 + side * 5).dx,
            (to - direction * 9 + side * 5).dy,
          )
          ..lineTo(
            (to - direction * 9 - side * 5).dx,
            (to - direction * 9 - side * 5).dy,
          )
          ..close(),
        Paint()..color = isDone ? done : waiting,
      );
    }
    for (final link in geometry.layout.links) {
      final (:from, :to, done: isDone) = link;
      if (!geometry.layout.steps.containsKey(from) ||
          !geometry.layout.steps.containsKey(to)) {
        continue;
      }
      final faded =
          shown != null && !(shown!.contains(from) && shown!.contains(to));
      final isSelected = link == selected;
      final color = (isDone || isSelected ? done : waiting).withValues(
        alpha: faded ? CourseBoardView.fadedOpacity : 1,
      );
      final (a, b, path) = geometry.curveOf(link);
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? 3.5 : (isDone ? 2 : 1.5)
        ..strokeCap = StrokeCap.round;
      if (isDone || isSelected) {
        canvas.drawPath(path, paint);
      } else {
        for (final metric in path.computeMetrics()) {
          _dashed(canvas, metric, paint);
        }
      }
      final dot = Paint()..color = color;
      canvas
        ..drawCircle(a, 3.5, dot)
        ..drawCircle(b, 3.5, dot);
    }
    if (drawing case (:final from, :final to)) {
      canvas
        ..drawPath(
          _Geometry._bezier(
            from,
            to,
            across: geometry.flow == BoardFlow.across,
          ),
          Paint()
            ..color = done
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round,
        )
        ..drawCircle(to, 4, Paint()..color = done);
    }
  }

  static void _dashed(Canvas canvas, PathMetric metric, Paint paint) {
    const dash = 6.0;
    const gap = 5.0;
    for (var at = 0.0; at < metric.length; at += dash + gap) {
      canvas.drawPath(metric.extractPath(at, at + dash), paint);
    }
  }

  @override
  bool shouldRepaint(_LinksPainter old) => true;
}
