import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';

import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_analysis.dart';
import 'package:material_ui/material_ui.dart';

/// A line over the distance or the time (ADR 0030, D24, drawn by hand rather than with a
/// chart package): [points] scaled to the box, the lowest and the highest
/// value beside it as [label] writes them. [inverted] puts low values at the
/// top, as a faster pace is fewer seconds. [bands] are shaded behind the
/// line: a plan's work steps (D43).
///
/// Held, a line marks the point nearest the finger, following it, and its
/// value shows beside the title, with its moment as [xLabel] writes it
/// where given (the developer's review of 3 Nov 2026, as stock charts do).
class const WorkoutChart({
  required final String title,
  required final List<ChartPoint> points,
  required final String Function(double value) label,
  final String Function(double x)? xLabel,
  final bool inverted = false,
  final List<ChartBand> bands = const [],
  super.key,
}) extends StatefulWidget {
  /// The plotted area, for tests to hold.
  static const plotKey = Key('workout-chart-plot');

  @override
  State<WorkoutChart> createState() => _WorkoutChartState();
}

class _WorkoutChartState() extends State<WorkoutChart> {
  /// The point under the finger while the chart is held.
  ChartPoint? _held;

  /// The point whose x is nearest to [dx] across a plot [width] wide.
  ChartPoint _nearest(double dx, double width) {
    final points = chartInOrder(widget.points);
    final first = points.first.x;
    final span = max(points.last.x - first, 1);
    final x = first + (dx / max(width, 1)).clamp(0, 1) * span;
    var best = points.first;
    for (final point in points) {
      if ((point.x - x).abs() < (best.x - x).abs()) {
        best = point;
      }
    }
    return best;
  }

  void _hold(Offset at, double width, {bool first = false}) {
    final point = _nearest(at.dx, width);
    if (first) {
      unawaited(HapticFeedback.selectionClick());
    }
    if (point != _held) {
      setState(() => _held = point);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final points = chartInOrder(widget.points);
    final label = widget.label;
    final inverted = widget.inverted;
    final values = [for (final point in points) point.value];
    final (low, high) = (values.reduce(min), values.reduce(max));
    final caption = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final held = _held;
    return Semantics(
      label: '${widget.title}: ${label(low)} – ${label(high)}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(widget.title, style: theme.textTheme.titleMedium),
              ),
              if (held != null)
                Text(
                  [
                    label(held.value),
                    if (widget.xLabel case final xLabel?) xLabel(held.x),
                  ].join(' · '),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) => GestureDetector(
                      key: WorkoutChart.plotKey,
                      behavior: HitTestBehavior.opaque,
                      onLongPressStart: (details) => _hold(
                        details.localPosition,
                        constraints.maxWidth,
                        first: true,
                      ),
                      onLongPressMoveUpdate: (details) =>
                          _hold(details.localPosition, constraints.maxWidth),
                      onLongPressEnd: (_) => setState(() => _held = null),
                      onLongPressCancel: () => setState(() => _held = null),
                      child: CustomPaint(
                        painter: _LinePainter(
                          points,
                          bands: widget.bands,
                          shade: theme.colorScheme.primary.withValues(
                            alpha: 0.12,
                          ),
                          low: low,
                          high: high,
                          inverted: inverted,
                          line: theme.colorScheme.primary,
                          grid: theme.colorScheme.outlineVariant,
                          held: held,
                          mark: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(label(inverted ? low : high), style: caption),
                    Text(label(inverted ? high : low), style: caption),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// [points] in the order of their x, so that a line never runs backwards
/// (D65); [points] itself where they are in order already.
List<ChartPoint> chartInOrder(List<ChartPoint> points) {
  for (var i = 1; i < points.length; i++) {
    if (points[i].x < points[i - 1].x) {
      return [...points]..sort((a, b) => a.x.compareTo(b.x));
    }
  }
  return points;
}

class _LinePainter(
  final List<ChartPoint> _points, {
  required final List<ChartBand> bands,
  required final Color shade,
  required final double low,
  required final double high,
  required final bool inverted,
  required final Color line,
  required final Color grid,
  required final Color mark,
  final ChartPoint? held,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    canvas
      ..drawLine(Offset.zero, Offset(size.width, 0), gridPaint)
      ..drawLine(
        Offset(0, size.height),
        Offset(size.width, size.height),
        gridPaint,
      );
    // In order (chartInOrder): the first is the least, the last the most.
    final first = _points.first.x;
    final span = max(_points.last.x - first, 1);
    double xOf(double x) => ((x - first) / span).clamp(0, 1) * size.width;
    final shading = Paint()..color = shade;
    for (final band in bands) {
      canvas.drawRect(
        Rect.fromLTRB(xOf(band.from), 0, xOf(band.to), size.height),
        shading,
      );
    }
    // A flat line sits in the middle.
    final range = high - low;
    Offset at(ChartPoint point) {
      final share = range == 0 ? 0.5 : (point.value - low) / range;
      return Offset(
        (point.x - first) / span * size.width,
        (inverted ? share : 1 - share) * size.height,
      );
    }

    final path = Path()..moveTo(at(_points.first).dx, at(_points.first).dy);
    for (final point in _points.skip(1)) {
      final offset = at(point);
      path.lineTo(offset.dx, offset.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
    // The point held: a line down the plot through it, and a dot on it.
    if (held case final held?) {
      final offset = at(held);
      canvas
        ..drawLine(
          Offset(offset.dx, 0),
          Offset(offset.dx, size.height),
          Paint()
            ..color = mark.withValues(alpha: 0.6)
            ..strokeWidth = 1,
        )
        ..drawCircle(offset, 4, Paint()..color = line)
        ..drawCircle(
          offset,
          4,
          Paint()
            ..color = mark
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
    }
  }

  @override
  bool shouldRepaint(_LinePainter oldDelegate) =>
      !identical(oldDelegate._points, _points) ||
      !identical(oldDelegate.bands, bands) ||
      oldDelegate.shade != shade ||
      oldDelegate.line != line ||
      oldDelegate.grid != grid ||
      oldDelegate.held != held ||
      oldDelegate.mark != mark;
}
