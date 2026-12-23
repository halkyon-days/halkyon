import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/model/character_strokes.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_parsing/path_parsing.dart';

/// The stroke whose SVG path data is [data] as a path to draw, in
/// KanjiVG's square.
Path strokePath(String data) {
  final path = Path();
  writeSvgPathDataToPath(data, _PathWriter(path));
  return path;
}

class _PathWriter(final Path _path) implements PathProxy {
  @override
  void moveTo(double x, double y) => _path.moveTo(x, y);

  @override
  void lineTo(double x, double y) => _path.lineTo(x, y);

  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => _path.cubicTo(x1, y1, x2, y2, x3, y3);

  @override
  void close() => _path.close();
}

/// [strokes] written one after another on a square [size] wide, with the
/// lines through its middle: each stroke traced in turn over the ones to
/// come, drawn faint; Play again starts over.
///
/// Flutter's renderer on phones (Impeller) works a stroked path out anew at
/// every draw (flutter/flutter#192676, open in 2026-10), so the square, the
/// faint strokes and those already traced are painted once into an image
/// ([SettledLayer]), again only as a stroke ends; each frame draws that and
/// the stroke being traced.
class const StrokeOrderView({
  required final CharacterStrokes strokes,
  final double size = 200,
  super.key,
}) extends StatefulWidget {
  /// How long tracing one stroke takes.
  static const perStroke = Duration(milliseconds: 600);

  @override
  State<StrokeOrderView> createState() => _StrokeOrderViewState();
}

class _StrokeOrderViewState()
    extends State<StrokeOrderView>
    with SingleTickerProviderStateMixin {
  late var _paths = _pathsOf(widget.strokes);
  late final _controller = AnimationController(
    vsync: this,
    duration: StrokeOrderView.perStroke * _paths.length,
  );
  final _settled = SettledLayer();

  static List<TracedPath> _pathsOf(CharacterStrokes strokes) => [
    for (final path in strokes.paths) TracedPath(strokePath(path)),
  ];

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void didUpdateWidget(StrokeOrderView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.strokes != oldWidget.strokes) {
      _paths = _pathsOf(widget.strokes);
      _controller
        ..duration = StrokeOrderView.perStroke * _paths.length
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _settled.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: widget.size,
          // Only the square repaints as it plays, not the sheet around.
          child: RepaintBoundary(
            child: CustomPaint(
              painter: StrokesPainter(
                paths: _paths,
                progress: _controller,
                ink: colors.onSurface,
                faint: colors.outlineVariant,
                guide: colors.outlineVariant,
                settled: _settled,
                pixelRatio: MediaQuery.devicePixelRatioOf(context),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () => _controller.forward(from: 0),
          icon: const Icon(LucideIcons.rotateCcw, size: 18),
          label: Text(l10n.kanjiPlayAgain),
        ),
      ],
    );
  }
}

/// A stroke's path with its measures, worked out once, to trace part of it
/// frame by frame.
class TracedPath(
  /// The whole stroke.
  final Path path,
) {
  /// Its contours, to take the first part of each.
  final List<ui.PathMetric> metrics = path.computeMetrics().toList();
}

/// What stays the same over many frames, painted once into an image of the
/// canvas's pixels and drawn as that until it changes.
class SettledLayer() {
  ui.Image? _image;
  Object? _key;

  /// Draws the layer on [canvas], [size] large at [pixelRatio]: as it was
  /// while [key] is the same, else [paint] anew.
  void draw(
    Canvas canvas,
    Size size,
    double pixelRatio,
    Object key,
    void Function(Canvas canvas) paint,
  ) {
    final fullKey = (key, size, pixelRatio);
    var image = _image;
    if (image == null || fullKey != _key) {
      final recorder = ui.PictureRecorder();
      paint(Canvas(recorder)..scale(pixelRatio));
      final picture = recorder.endRecording();
      image = picture.toImageSync(
        math.max(1, (size.width * pixelRatio).ceil()),
        math.max(1, (size.height * pixelRatio).ceil()),
      );
      picture.dispose();
      _image?.dispose();
      _image = image;
      _key = fullKey;
    }
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      Offset.zero & Size(image.width / pixelRatio, image.height / pixelRatio),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  /// Lets the image go.
  void dispose() {
    _image?.dispose();
    _image = null;
  }
}

/// Paints strokes in KanjiVG's square, scaled to the canvas: the square's
/// border and the dashed lines through its middle in [guide], every stroke
/// in [faint], and over them the strokes written so far in [ink], so far
/// as [progress] (0 to 1, each stroke an equal share) has come; all of
/// them at 1. What only changes as a stroke ends is drawn from [settled].
class StrokesPainter({
  required final List<TracedPath> paths,
  required final Animation<double> progress,
  required final Color ink,
  required final Color faint,
  required final Color guide,

  /// Where what changes only as a stroke ends is kept.
  required final SettledLayer settled,

  /// The screen's pixels to a logical pixel, for [settled]'s image.
  required final double pixelRatio,
}) extends CustomPainter {
  this : super(repaint: progress);

  @override
  void paint(Canvas canvas, Size size) {
    final done = progress.value * paths.length;
    final whole = math.min(done.floor(), paths.length);
    final scale = size.shortestSide / CharacterStrokes.box;
    final inkPaint = strokePaint(ink);
    settled.draw(canvas, size, pixelRatio, (paths, whole, ink, faint, guide), (
      canvas,
    ) {
      paintGuides(canvas, size, guide);
      canvas.scale(scale);
      final faintPaint = strokePaint(faint);
      for (final (i, traced) in paths.indexed) {
        canvas.drawPath(traced.path, i < whole ? inkPaint : faintPaint);
      }
    });
    if (whole < paths.length && done > whole) {
      // The stroke being traced, as far as it has come.
      final part = done - whole;
      canvas
        ..save()
        ..scale(scale);
      for (final metric in paths[whole].metrics) {
        canvas.drawPath(metric.extractPath(0, metric.length * part), inkPaint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(StrokesPainter oldDelegate) =>
      !identical(oldDelegate.progress, progress) ||
      !identical(oldDelegate.paths, paths) ||
      oldDelegate.ink != ink ||
      oldDelegate.faint != faint ||
      oldDelegate.guide != guide ||
      oldDelegate.pixelRatio != pixelRatio;
}

/// How strokes are drawn in KanjiVG's square: [color], round at their ends
/// and turns.
Paint strokePaint(Color color) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = 4
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// The square characters are written in, on [size]: its border and the
/// dashed lines through its middle, in [color].
void paintGuides(Canvas canvas, Size size, Color color) {
  final paint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1;
  canvas.drawRRect(
    RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
    paint,
  );
  void dashed(Offset from, Offset to) {
    const dash = 4.0;
    final length = (to - from).distance;
    final direction = (to - from) / length;
    for (var at = 0.0; at < length; at += dash * 2) {
      canvas.drawLine(
        from + direction * at,
        from + direction * (at + dash).clamp(0, length),
        paint,
      );
    }
  }

  dashed(Offset(size.width / 2, 0), Offset(size.width / 2, size.height));
  dashed(Offset(0, size.height / 2), Offset(size.width, size.height / 2));
}
