import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// One bar's segments, the lowest first: each a value and its colour.
typedef BarStack = List<({double value, Color color})>;

/// A bar chart drawn by the app (no chart package: the app draws its few
/// charts itself, as the Progress part's sparkline): a bar per [labels]
/// entry, each stacked of its [stacks] segments, against a scale of round
/// steps whose values [scaleLabel] writes, with lines across. A tap or a
/// click picks a bar ([onPicked]); the bar [picked] stands out, the others
/// fade a little. A dashed line may show the period before ([previous],
/// a value a bar), and the bars may show as a line of their totals instead
/// ([asLine]; My progress, the developer's, 27 Nov 2026).
class const BarChart({
  /// What each bar stands for, below it.
  required final List<String> labels,

  /// Each bar's segments.
  required final List<BarStack> stacks,

  /// How a step of the scale is written.
  required final String Function(double value) scaleLabel,

  /// The bar picked, if any.
  required final int? picked,

  /// Picks a bar.
  required final ValueChanged<int> onPicked,
  final double height = 180,

  /// The period before, a value a bar, as a dashed line; null for none.
  final List<double>? previous,

  /// Whether the bars show as a line through their totals.
  final bool asLine = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelSmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final painter = _BarPainter(
      labels: labels,
      stacks: stacks,
      scaleLabel: scaleLabel,
      picked: picked,
      style: style,
      lines: theme.colorScheme.outlineVariant,
      direction: Directionality.of(context),
      previous: previous,
      previousColor: theme.colorScheme.onSurfaceVariant,
      asLine: asLine,
    );
    // As wide as it may be, as tall as given: no LayoutBuilder, which
    // couldn't say its height to a row evening out its cards'.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (details) {
        if (context.size case final size?) {
          if (painter.barAt(details.localPosition, size) case final bar?) {
            onPicked(bar);
          }
        }
      },
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: CustomPaint(painter: painter),
      ),
    );
  }
}

class _BarPainter({
  required final List<String> labels,
  required final List<BarStack> stacks,
  required final String Function(double value) scaleLabel,
  required final int? picked,
  required final TextStyle style,
  required final Color lines,
  required final TextDirection direction,
  final List<double>? previous,
  final Color previousColor = const Color(0xFF888888),
  final bool asLine = false,
}) extends CustomPainter {
  /// Room below the bars for their labels.
  static const _labelRoom = 20.0;

  /// The gap between the scale's labels and the bars.
  static const _gap = 8.0;

  /// The round steps the scale is made of, and how many it has.
  ({double step, int count}) get _scale {
    final most = [
      ...?previous,
      for (final stack in stacks)
        stack.fold<double>(0, (sum, segment) => sum + segment.value),
    ].fold<double>(0, math.max);
    if (most <= 0) {
      return (step: 1, count: 4);
    }
    // A step of 1, 2 or 5 times a power of ten, for about four steps.
    final rough = most / 4;
    final power = math
        .pow(10, (math.log(rough) / math.ln10).floor())
        .toDouble();
    final step = [
      1,
      2,
      5,
      10,
    ].map((each) => each * power).firstWhere((each) => each >= rough);
    return (step: step, count: (most / step).ceil());
  }

  TextPainter _text(String text) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: direction,
    maxLines: 1,
  )..layout();

  /// Where the bars lie: from the end of the scale's labels to the edge.
  Rect _plot(Size size) {
    final (:step, :count) = _scale;
    final widest = [
      for (var i = 0; i <= count; i++) _text(scaleLabel(step * i)).width,
    ].fold<double>(0, math.max);
    return Rect.fromLTRB(
      widest + _gap,
      style.fontSize! / 2,
      size.width,
      size.height - _labelRoom,
    );
  }

  /// The bar at [point], if any: anywhere in its column.
  int? barAt(Offset point, Size size) {
    final plot = _plot(size);
    if (stacks.isEmpty || point.dx < plot.left || point.dx > plot.right) {
      return null;
    }
    final slot = plot.width / stacks.length;
    return ((point.dx - plot.left) / slot).floor().clamp(0, stacks.length - 1);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final (:step, :count) = _scale;
    final plot = _plot(size);
    final top = step * count;
    double y(double value) => plot.bottom - value / top * plot.height;

    final line = Paint()
      ..color = lines
      ..strokeWidth = 1;
    for (var i = 0; i <= count; i++) {
      final at = y(step * i);
      canvas.drawLine(Offset(plot.left, at), Offset(plot.right, at), line);
      final label = _text(scaleLabel(step * i));
      label.paint(
        canvas,
        Offset(plot.left - _gap - label.width, at - label.height / 2),
      );
    }

    final slot = plot.width / stacks.length;
    final width = math.min<double>(slot * 0.5, 28);
    double middleOf(int index) => plot.left + slot * (index + 0.5);
    if (asLine) {
      _line(
        canvas,
        [
          for (final (index, stack) in stacks.indexed)
            Offset(
              middleOf(index),
              y(stack.fold<double>(0, (sum, s) => sum + s.value)),
            ),
        ],
        Paint()
          ..color =
              stacks
                  .expand((stack) => stack)
                  .map((segment) => segment.color)
                  .firstOrNull ??
              lines
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round,
        picked: picked,
      );
    }
    // As many labels as fit, from the newest back.
    final labelWidths = [for (final label in labels) _text(label).width];
    final widest = labelWidths.fold<double>(0, math.max);
    final every = math.max(1, ((widest + 8) / slot).ceil());
    for (final (index, stack) in stacks.indexed) {
      final middle = plot.left + slot * (index + 0.5);
      final faded = picked != null && picked != index;
      var base = 0.0;
      final segments = [
        if (!asLine)
          for (final segment in stack)
            if (segment.value > 0) segment,
      ];
      for (final (i, segment) in segments.indexed) {
        final rect = Rect.fromLTRB(
          middle - width / 2,
          y(base + segment.value),
          middle + width / 2,
          y(base),
        );
        base += segment.value;
        final radius = Radius.circular(math.min(4, width / 2));
        canvas.drawRRect(
          i == segments.length - 1
              ? RRect.fromRectAndCorners(
                  rect,
                  topLeft: radius,
                  topRight: radius,
                )
              : RRect.fromRectAndCorners(rect),
          Paint()
            ..color = faded
                ? segment.color.withValues(alpha: 0.45)
                : segment.color,
        );
      }
      if ((stacks.length - 1 - index) % every == 0) {
        final label = _text(labels[index]);
        label.paint(
          canvas,
          Offset(middle - label.width / 2, plot.bottom + 6),
        );
      }
    }
    if (previous case final previous? when previous.length == stacks.length) {
      _dashed(
        canvas,
        [
          for (final (index, value) in previous.indexed)
            Offset(middleOf(index), y(value)),
        ],
        Paint()
          ..color = previousColor
          ..strokeWidth = 1.5,
      );
    }
  }

  /// The line through [points], a dot on each, the one [picked] larger.
  void _line(Canvas canvas, List<Offset> points, Paint paint, {int? picked}) {
    if (points.isEmpty) {
      return;
    }
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(path, paint);
    final dot = Paint()..color = paint.color;
    for (final (index, point) in points.indexed) {
      canvas.drawCircle(point, index == picked ? 5 : 3, dot);
    }
  }

  /// The dashed line through [points].
  void _dashed(Canvas canvas, List<Offset> points, Paint paint) {
    const dash = 5.0;
    const gap = 4.0;
    for (var i = 1; i < points.length; i++) {
      final from = points[i - 1];
      final to = points[i];
      final length = (to - from).distance;
      final along = (to - from) / length;
      for (var at = 0.0; at < length; at += dash + gap) {
        canvas.drawLine(
          from + along * at,
          from + along * math.min(at + dash, length),
          paint,
        );
      }
    }
  }

  @override
  // The bars are made anew with every build, so new lists mean new bars.
  bool shouldRepaint(_BarPainter old) =>
      !identical(old.stacks, stacks) ||
      !identical(old.labels, labels) ||
      old.picked != picked ||
      !identical(old.previous, previous) ||
      old.asLine != asLine ||
      old.style != style ||
      old.lines != lines;
}
