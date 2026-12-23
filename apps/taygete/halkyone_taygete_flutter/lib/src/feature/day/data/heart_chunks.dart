import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';

/// How much of a day's heart rate one chunk holds: a `day_series` row on
/// Serverpod's engine.
const heartChunkHours = 3;

/// [runs] in time order.
List<HeartRun> heartInOrder(Iterable<HeartRun> runs) =>
    [...runs]..sort((a, b) => a.at.compareTo(b.at));

/// [runs] in time order, by the chunk each falls in.
Map<int, List<HeartRun>> heartChunks(List<HeartRun> runs) {
  final chunks = <int, List<HeartRun>>{};
  for (final run in heartInOrder(runs)) {
    (chunks[run.at.inHours ~/ heartChunkHours] ??= []).add(run);
  }
  return chunks;
}
