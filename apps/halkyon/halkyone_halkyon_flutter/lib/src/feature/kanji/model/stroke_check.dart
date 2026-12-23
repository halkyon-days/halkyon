import 'dart:math' as math;

import 'package:halkyone_halkyon_flutter/src/feature/kanji/model/character_strokes.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';

/// How many points two strokes are compared at, each resampled to as many
/// evenly along its length.
const strokeSamples = 22;

/// The most a stroke written by hand may differ from the one it should be
/// ([strokeError]) and still count as it.
const strokeTolerance = 1.5;

/// How far the stroke written by hand ([written]) is from [expected], both
/// as points in KanjiVG's square in the order they were drawn: 0 for the
/// same stroke, about 1 for one written loosely but recognisably, more the
/// further off. Four things count, each against what a loose hand strays
/// by: its shape, compared point by point once both are centred; where it
/// lies; how long it is; and which way it goes, from its start to its end,
/// so even a short stroke written the other way round is far off (but a
/// dot, which goes no way to speak of).
double strokeError(List<StrokePoint> written, List<StrokePoint> expected) {
  if (written.isEmpty || expected.isEmpty) {
    return double.infinity;
  }
  final a = resampled(written, strokeSamples);
  final b = resampled(expected, strokeSamples);
  final centreA = _centre(a);
  final centreB = _centre(b);
  var shape = 0.0;
  for (var i = 0; i < strokeSamples; i++) {
    shape += _distance(
      (x: a[i].x - centreA.x, y: a[i].y - centreA.y),
      (x: b[i].x - centreB.x, y: b[i].y - centreB.y),
    );
  }
  shape /= strokeSamples;
  final position = _distance(centreA, centreB);
  final expectedLength = lengthOf(expected);
  final lengthOff = (lengthOf(written) - expectedLength).abs();
  final way = (x: b.last.x - b.first.x, y: b.last.y - b.first.y);
  final wayWritten = (x: a.last.x - a.first.x, y: a.last.y - a.first.y);
  final turned = _distance(way, (x: 0, y: 0)) < _dot
      ? 0.0
      : _angle(wayWritten, way);
  return shape / 10 +
      position / 15 +
      lengthOff / math.max(20, expectedLength / 2) +
      turned / (math.pi / 2) * 0.75;
}

/// How long a stroke's way from start to end is at least to count: a dot
/// goes no way to speak of.
const _dot = 8.0;

/// The angle between [a] and [b], from 0 to π; 0 for a vector of no
/// length.
double _angle(StrokePoint a, StrokePoint b) {
  final lengths = _distance(a, (x: 0, y: 0)) * _distance(b, (x: 0, y: 0));
  if (lengths == 0) {
    return 0;
  }
  return math.acos(((a.x * b.x + a.y * b.y) / lengths).clamp(-1.0, 1.0));
}

/// What a stroke written by hand turned out to be.
enum StrokeVerdict() {
  /// The stroke that comes next: it counts.
  right,

  /// A stroke still to come, written before its turn.
  wrongOrder,

  /// None of the strokes to come.
  wrong,
}

/// Checks the stroke written by hand ([written]) against [strokes], the
/// character's strokes as points, those before [next] written already. It
/// is the next one when it is close enough to it ([strokeTolerance]) and
/// no closer to another stroke still to come; closer to one of those, it
/// was written out of order.
StrokeVerdict checkStroke(
  List<StrokePoint> written,
  List<List<StrokePoint>> strokes,
  int next,
) {
  final errors = [
    for (var i = next; i < strokes.length; i++)
      strokeError(written, strokes[i]),
  ];
  final best = errors.reduce(math.min);
  if (best > strokeTolerance) {
    return StrokeVerdict.wrong;
  }
  return errors.first <= best ? StrokeVerdict.right : StrokeVerdict.wrongOrder;
}

/// How far [written] lies from [expected], from the middle of one to the
/// middle of the other: a hand writing the whole character off the middle
/// is off by about as much in every stroke, which the strokes after it are
/// forgiven.
StrokePoint strokeOffset(
  List<StrokePoint> written,
  List<StrokePoint> expected,
) {
  final a = _centre(resampled(written, strokeSamples));
  final b = _centre(resampled(expected, strokeSamples));
  return (x: a.x - b.x, y: a.y - b.y);
}

/// The rating writing a card with [mistakes] suggests: none Good, one or
/// two Hard, more Again (decided 2026-10-09). Easy is the person's to give.
Rating suggestedRating(int mistakes) => switch (mistakes) {
  0 => Rating.good,
  <= 2 => Rating.hard,
  _ => Rating.again,
};

/// [points] as [count] points evenly along the line through them, its ends
/// kept; all at the first for a line of no length.
List<StrokePoint> resampled(List<StrokePoint> points, int count) {
  final total = lengthOf(points);
  if (points.length < 2 || total == 0) {
    return List.filled(count, points.first);
  }
  final step = total / (count - 1);
  final result = [points.first];
  var travelled = 0.0;
  var target = step;
  for (var i = 1; i < points.length && result.length < count - 1; i++) {
    final from = points[i - 1];
    final to = points[i];
    final segment = _distance(from, to);
    while (segment > 0 &&
        travelled + segment >= target &&
        result.length < count - 1) {
      final t = (target - travelled) / segment;
      result.add((
        x: from.x + (to.x - from.x) * t,
        y: from.y + (to.y - from.y) * t,
      ));
      target += step;
    }
    travelled += segment;
  }
  while (result.length < count) {
    result.add(points.last);
  }
  return result;
}

/// The length of the line through [points].
double lengthOf(List<StrokePoint> points) {
  var length = 0.0;
  for (var i = 1; i < points.length; i++) {
    length += _distance(points[i - 1], points[i]);
  }
  return length;
}

StrokePoint _centre(List<StrokePoint> points) {
  var x = 0.0;
  var y = 0.0;
  for (final point in points) {
    x += point.x;
    y += point.y;
  }
  return (x: x / points.length, y: y / points.length);
}

double _distance(StrokePoint a, StrokePoint b) =>
    math.sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y));
