import 'dart:math';

import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_calendar.dart';

/// A block in a day of the 3-day grid (ADR 0033, D17), a timed task's or a
/// calendar's event's (D39): from `start` to `end` (minutes after
/// midnight), in `lane` of the `lanes` its overlapping blocks share the
/// day's width with.
typedef GridBlock<T> = ({
  T entry,
  int start,
  int end,
  int lane,
  int lanes,
});

/// The shortest a block is drawn: a task without a duration is half an
/// hour, as the slot a long press picks.
const minBlockMinutes = 30;

/// A day's [entries] as the grid shows them: those without a time
/// `allDay`, in their order; the rest as `blocks` by when they start
/// (longer first on a tie), each lasting its duration, half an hour at
/// least, until midnight at most. Blocks that overlap, directly or through
/// others, share the width: each takes the first lane free when it starts.
({List<CalendarEntry> allDay, List<GridBlock<CalendarEntry>> blocks}) layOutDay(
  List<CalendarEntry> entries,
) => layOutItems(entries, taskSpan);

/// When [entry]'s task starts and ends on its day, minutes after midnight;
/// none for one without a time.
(int, int)? taskSpan(CalendarEntry entry) {
  final date = entry.task.content.date;
  return switch (date?.time) {
    final time? => (time, time + (date!.duration?.inMinutes ?? 0)),
    null => null,
  };
}

/// [items] laid out as [layOutDay] lays out tasks, [span] saying when each
/// starts and ends on the day (minutes after midnight), none for one of
/// all day.
({List<T> allDay, List<GridBlock<T>> blocks}) layOutItems<T>(
  List<T> items,
  (int, int)? Function(T) span,
) {
  final allDay = <T>[];
  final timed = <(T, int, int)>[];
  for (final item in items) {
    if (span(item) case (final start, final end)) {
      timed.add((
        item,
        start,
        min(max(end, start + minBlockMinutes), 24 * 60),
      ));
    } else {
      allDay.add(item);
    }
  }
  timed.sort((a, b) {
    final byStart = a.$2.compareTo(b.$2);
    return byStart != 0 ? byStart : (b.$3 - b.$2).compareTo(a.$3 - a.$2);
  });
  final blocks = <GridBlock<T>>[];
  // The blocks of the cluster being laid out, and where each lane ends.
  var cluster = <(T, int, int, int)>[];
  var laneEnds = <int>[];
  var clusterEnd = -1;
  void close() {
    for (final (entry, start, end, lane) in cluster) {
      blocks.add((
        entry: entry,
        start: start,
        end: end,
        lane: lane,
        lanes: laneEnds.length,
      ));
    }
    cluster = [];
    laneEnds = [];
  }

  for (final (entry, start, end) in timed) {
    if (start >= clusterEnd) {
      close();
    }
    var lane = laneEnds.indexWhere((laneEnd) => laneEnd <= start);
    if (lane == -1) {
      lane = laneEnds.length;
      laneEnds.add(end);
    } else {
      laneEnds[lane] = end;
    }
    cluster.add((entry, start, end, lane));
    clusterEnd = max(clusterEnd, end);
  }
  close();
  return (allDay: allDay, blocks: blocks);
}
