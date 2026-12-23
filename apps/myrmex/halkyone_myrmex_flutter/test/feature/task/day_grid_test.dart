import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_calendar.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/day_grid.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';

/// A day of the 3-day grid (ADR 0033, D17): its timed tasks as blocks, side
/// by side where they overlap.
void main() {
  const day = Day(2026, 11, 2);

  CalendarEntry entry(String id, {int? time, Duration? duration}) => (
    task: (
      id: id,
      content: TaskContent(
        title: id,
        projectId: 'p',
        date: TaskDate(day, time: time, duration: duration),
      ),
    ),
    occurrence: false,
  );

  String laid(List<GridBlock<CalendarEntry>> blocks) => [
    for (final b in blocks)
      '${b.entry.task.id} ${b.start}-${b.end} ${b.lane}/${b.lanes}',
  ].join('; ');

  test('a task without a time is all day, not a block', () {
    final (:allDay, :blocks) = layOutDay([
      entry('Shop'),
      entry('Call', time: 9 * 60),
    ]);
    expect([for (final e in allDay) e.task.id], ['Shop']);
    expect(laid(blocks), 'Call 540-570 0/1');
  });

  test('a block lasts its duration, half an hour at least', () {
    final (:allDay, :blocks) = layOutDay([
      entry('Run', time: 7 * 60, duration: const Duration(minutes: 90)),
      entry('Pills', time: 12 * 60, duration: const Duration(minutes: 5)),
    ]);
    expect(laid(blocks), 'Run 420-510 0/1; Pills 720-750 0/1');
  });

  test('overlapping blocks share their width; one after them has it all', () {
    final (:allDay, :blocks) = layOutDay([
      entry('B', time: 9 * 60 + 30),
      entry('A', time: 9 * 60, duration: const Duration(hours: 1)),
      entry('C', time: 9 * 60 + 30),
      entry('D', time: 10 * 60 + 15),
      entry('E', time: 11 * 60),
    ]);
    expect(
      laid(blocks),
      'A 540-600 0/3; B 570-600 1/3; C 570-600 2/3; '
      'D 615-645 0/1; E 660-690 0/1',
    );
  });

  test('a lane freed is taken again within the same cluster', () {
    final (:allDay, :blocks) = layOutDay([
      entry('Long', time: 9 * 60, duration: const Duration(hours: 2)),
      entry('First', time: 9 * 60),
      entry('Second', time: 10 * 60),
    ]);
    expect(
      laid(blocks),
      'Long 540-660 0/2; First 540-570 1/2; Second 600-630 1/2',
    );
  });

  test('a block running past midnight ends at it', () {
    final (:allDay, :blocks) = layOutDay([
      entry('Late', time: 23 * 60 + 30, duration: const Duration(hours: 2)),
    ]);
    expect(laid(blocks), 'Late 1410-1440 0/1');
  });
}
