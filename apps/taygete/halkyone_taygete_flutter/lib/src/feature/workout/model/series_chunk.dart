import 'package:equatable/equatable.dart';

/// What a series holds (ADR 0030, D14): each kind's columns and their units
/// are its own. Stored by name, so a kind this app doesn't know is skipped.
enum SeriesKind() {
  /// Where the person was: `lat` and `lon` in 1e-7 degrees, `alt` and `acc`
  /// (the fix's accuracy) in centimetres.
  position,

  /// The heart's rate, `bpm`.
  heartRate,

  /// Paused and going on again (D16): `paused` 1 or 0, `auto` 1 where Taygete
  /// paused by itself.
  pauses,

  /// The rower's frames (D28): `rate2` the stroke rate in half strokes a
  /// minute, `strokes` and `metres` since the first frame, `watts`.
  rowing,

  /// The steps' cadence (D48): `spm`, the steps a minute over the 10 s
  /// before each sample, taken while moving.
  cadence,

  /// The air's pressure from the barometer (D49): `dpa`, in tenths of a
  /// pascal, every few seconds.
  pressure,

  /// The bike's wheel (D49): `revs`, its revolutions since the first frame.
  wheel,

  /// The crank's cadence (D49): `rpm`, as each new turn says it.
  pedalling,

  /// The power meter's (D49): `watts`.
  power,
}

/// How long a chunk runs at most: a 3-hour ride is 18 chunks of a few KB
/// each, rather than one row of several hundred.
const maxChunkLength = Duration(minutes: 10);

/// A chunk of one of a workout's series (D14): up to [maxChunkLength] of
/// samples, as columns of whole numbers beside their times, each value
/// possibly missing (`null`). Never changed once written.
final class const SeriesChunk({
  /// What it holds.
  required final SeriesKind kind,

  /// When its first sample was taken, in UTC.
  required final DateTime start,

  /// Each sample's time, in milliseconds after [start].
  required final List<int> times,

  /// Each column by its name, one value per sample.
  required final Map<String, List<int?>> columns,
}) with Equatable {
  /// Each sample's time.
  List<DateTime> get absoluteTimes => [
    for (final t in times) start.add(Duration(milliseconds: t)),
  ];

  @override
  List<Object?> get props => [kind, start, times, columns];
}

/// A series of [kind] cut into chunks of at most [maxChunkLength], each
/// starting at its first sample: [times] in milliseconds after [start], in
/// order, and [columns] one value per time.
List<SeriesChunk> chunksOf(
  SeriesKind kind, {
  required DateTime start,
  required List<int> times,
  required Map<String, List<int?>> columns,
}) {
  final chunks = <SeriesChunk>[];
  var from = 0;
  while (from < times.length) {
    final first = times[from];
    var to = from;
    while (to < times.length &&
        times[to] - first < maxChunkLength.inMilliseconds) {
      to++;
    }
    chunks.add(
      SeriesChunk(
        kind: kind,
        start: start.add(Duration(milliseconds: first)),
        times: [for (var i = from; i < to; i++) times[i] - first],
        columns: {
          for (final MapEntry(:key, :value) in columns.entries)
            key: value.sublist(from, to),
        },
      ),
    );
    from = to;
  }
  return chunks;
}
