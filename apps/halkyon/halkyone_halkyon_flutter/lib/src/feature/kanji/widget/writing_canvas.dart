import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/model/character_strokes.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/model/stroke_check.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/widget/stroke_order_view.dart';
import 'package:material_ui/material_ui.dart';

/// A square [size] wide to write [strokes]'s character on by hand, stroke
/// by stroke: each stroke is checked as it ends ([checkStroke]); one that
/// is the next counts and is drawn as KanjiVG draws it, any other flashes
/// and goes, and [onStroke] hears which it was. After two misses in a row
/// the next stroke shows faintly, as it does while [hinting]. Once every
/// stroke is written, [onWritten] is called; [revealed], the strokes not
/// written show faintly.
///
/// The square takes every touch on it at once, so writing never scrolls or
/// swipes what it is in.
class const WritingCanvas({
  required final CharacterStrokes strokes,
  required final ValueChanged<StrokeVerdict> onStroke,
  required final VoidCallback onWritten,
  final double size = 280,
  final bool hinting = false,
  final bool revealed = false,
  super.key,
}) extends StatefulWidget {
  /// How long a stroke that doesn't count stays to be seen.
  static const flash = Duration(milliseconds: 500);

  @override
  State<WritingCanvas> createState() => _WritingCanvasState();
}

class _WritingCanvasState() extends State<WritingCanvas> {
  late var _paths = _pathsOf(widget.strokes);
  late var _lines = widget.strokes.polylines();

  /// How many strokes are written.
  var _done = 0;

  /// The misses since the last stroke that counted.
  var _misses = 0;

  /// The stroke being written, in KanjiVG's square.
  List<StrokePoint>? _writing;

  /// The pointer writing it; one at a time.
  int? _pointer;

  /// The last stroke that didn't count, while it flashes.
  List<StrokePoint>? _rejected;
  Timer? _flash;

  /// How far off the middle the hand writes, on average over the strokes
  /// that counted: the strokes to come are checked as if moved back by it.
  var _offset = (x: 0.0, y: 0.0);

  static List<Path> _pathsOf(CharacterStrokes strokes) => [
    for (final path in strokes.paths) strokePath(path),
  ];

  @override
  void didUpdateWidget(WritingCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.strokes != oldWidget.strokes) {
      _paths = _pathsOf(widget.strokes);
      _lines = widget.strokes.polylines();
      _done = 0;
      _misses = 0;
      _writing = null;
      _rejected = null;
      _offset = (x: 0.0, y: 0.0);
    }
  }

  @override
  void dispose() {
    _flash?.cancel();
    super.dispose();
  }

  bool get _finished => _done >= _lines.length || widget.revealed;

  StrokePoint _inBox(Offset local) => (
    x: local.dx / widget.size * CharacterStrokes.box,
    y: local.dy / widget.size * CharacterStrokes.box,
  );

  void _down(PointerDownEvent event) {
    if (_pointer != null || _finished) {
      return;
    }
    setState(() {
      _pointer = event.pointer;
      _writing = [_inBox(event.localPosition)];
    });
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer) {
      return;
    }
    setState(() => _writing = [..._writing!, _inBox(event.localPosition)]);
  }

  void _up(PointerUpEvent event) {
    if (event.pointer != _pointer) {
      return;
    }
    final written = _writing!;
    _pointer = null;
    final moved = [
      for (final (:x, :y) in written) (x: x - _offset.x, y: y - _offset.y),
    ];
    final verdict = checkStroke(moved, _lines, _done);
    setState(() {
      _writing = null;
      if (verdict == StrokeVerdict.right) {
        final off = strokeOffset(written, _lines[_done]);
        _offset = (
          x: (_offset.x * _done + off.x) / (_done + 1),
          y: (_offset.y * _done + off.y) / (_done + 1),
        );
        _done++;
        _misses = 0;
      } else {
        _misses++;
        _rejected = written;
        _flash?.cancel();
        _flash = Timer(WritingCanvas.flash, () {
          if (mounted) {
            setState(() => _rejected = null);
          }
        });
      }
    });
    widget.onStroke(verdict);
    if (verdict == StrokeVerdict.right && _done == _lines.length) {
      widget.onWritten();
    }
  }

  void _cancel(PointerCancelEvent event) {
    if (event.pointer == _pointer) {
      setState(() {
        _pointer = null;
        _writing = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return SizedBox.square(
      dimension: widget.size,
      child: RawGestureDetector(
        gestures: {
          EagerGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                EagerGestureRecognizer.new,
                (_) {},
              ),
        },
        child: Listener(
          onPointerDown: _down,
          onPointerMove: _move,
          onPointerUp: _up,
          onPointerCancel: _cancel,
          child: CustomPaint(
            painter: _WritingPainter(
              paths: _paths,
              done: _done,
              hint: !_finished && (widget.hinting || _misses >= 2)
                  ? _done
                  : null,
              revealed: widget.revealed,
              writing: _writing,
              rejected: _rejected,
              ink: colors.onSurface,
              hintColor: colors.primary.withValues(alpha: 0.35),
              wrong: colors.error,
              guide: colors.outlineVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints writing in progress: the guides, the strokes written so far as
/// KanjiVG draws them, the [hint] stroke and, [revealed], those not written
/// faintly, the stroke being written, and the one that didn't count.
class const _WritingPainter({
  required final List<Path> paths,
  required final int done,
  required final int? hint,
  required final bool revealed,
  required final List<StrokePoint>? writing,
  required final List<StrokePoint>? rejected,
  required final Color ink,
  required final Color hintColor,
  required final Color wrong,
  required final Color guide,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    paintGuides(canvas, size, guide);
    canvas
      ..save()
      ..scale(size.shortestSide / CharacterStrokes.box);
    final faint = strokePaint(hintColor);
    for (final (i, path) in paths.indexed) {
      if (i < done) {
        canvas.drawPath(path, strokePaint(ink));
      } else if (revealed || i == hint) {
        canvas.drawPath(path, faint);
      }
    }
    Path line(List<StrokePoint> points) {
      final path = Path()..moveTo(points.first.x, points.first.y);
      for (final (:x, :y) in points.skip(1)) {
        path.lineTo(x, y);
      }
      return path;
    }

    if (rejected case final rejected? when rejected.isNotEmpty) {
      canvas.drawPath(line(rejected), strokePaint(wrong));
    }
    if (writing case final writing? when writing.isNotEmpty) {
      canvas.drawPath(line(writing), strokePaint(ink));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WritingPainter oldDelegate) =>
      oldDelegate.done != done ||
      oldDelegate.hint != hint ||
      oldDelegate.revealed != revealed ||
      !identical(oldDelegate.writing, writing) ||
      !identical(oldDelegate.rejected, rejected) ||
      !identical(oldDelegate.paths, paths) ||
      oldDelegate.ink != ink ||
      oldDelegate.hintColor != hintColor ||
      oldDelegate.wrong != wrong ||
      oldDelegate.guide != guide;
}
