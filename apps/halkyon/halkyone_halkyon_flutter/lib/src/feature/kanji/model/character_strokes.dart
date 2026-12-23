import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:path_parsing/path_parsing.dart';

/// A point in the square KanjiVG draws in ([CharacterStrokes.box]).
typedef StrokePoint = ({double x, double y});

/// How a character, a kanji or a kana, is written as KanjiVG draws it: its
/// strokes in the order they are written, each the SVG path data of a line
/// through a [box] × [box] square, and the characters it is built from (語:
/// 言, 吾) as KanjiVG first splits it.
final class const CharacterStrokes({
  required final String character,

  /// The strokes, in order: SVG path data (`M52.75,10.5c0.11,0.98…`).
  required final List<String> paths,

  /// The characters it is built from; empty for one KanjiVG doesn't split.
  final List<String> components = const [],
}) with Equatable {
  /// The side of the square KanjiVG draws in.
  static const box = 109.0;

  /// Its strokes as lines of points, each point at most [step] from the
  /// one before (curves flattened).
  List<List<StrokePoint>> polylines({double step = 1}) => [
    for (final path in paths) strokePolyline(path, step: step),
  ];

  @override
  List<Object?> get props => [character, paths, components];
}

/// The stroke whose SVG path data is [data] as points along it, each at
/// most [step] from the one before: its curves flattened, its lines cut.
List<StrokePoint> strokePolyline(String data, {double step = 1}) {
  final flattener = _Flattener(step);
  writeSvgPathDataToPath(data, flattener);
  return flattener.points;
}

/// Collects a path's points as it is written: each segment cut into parts
/// at most a step long.
class _Flattener(final double _step) implements PathProxy {
  final points = <StrokePoint>[];
  var _x = 0.0;
  var _y = 0.0;

  @override
  void moveTo(double x, double y) {
    points.add((x: x, y: y));
    _x = x;
    _y = y;
  }

  @override
  void lineTo(double x, double y) {
    final parts = math.max(1, (_distance(_x, _y, x, y) / _step).ceil());
    for (var i = 1; i <= parts; i++) {
      final t = i / parts;
      points.add((x: _x + (x - _x) * t, y: _y + (y - _y) * t));
    }
    _x = x;
    _y = y;
  }

  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) {
    // The control polygon is never shorter than the curve: cut by it, no
    // part is longer than a step.
    final length =
        _distance(_x, _y, x1, y1) +
        _distance(x1, y1, x2, y2) +
        _distance(x2, y2, x3, y3);
    final parts = math.max(1, (length / _step).ceil());
    for (var i = 1; i <= parts; i++) {
      final t = i / parts;
      final u = 1 - t;
      final a = u * u * u;
      final b = 3 * u * u * t;
      final c = 3 * u * t * t;
      final d = t * t * t;
      points.add((
        x: a * _x + b * x1 + c * x2 + d * x3,
        y: a * _y + b * y1 + c * y2 + d * y3,
      ));
    }
    _x = x3;
    _y = y3;
  }

  @override
  void close() {}
}

double _distance(double x1, double y1, double x2, double y2) =>
    math.sqrt((x2 - x1) * (x2 - x1) + (y2 - y1) * (y2 - y1));
