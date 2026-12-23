import 'package:equatable/equatable.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';

/// A reminder the device is to show (ADR 0033, D5): of the task [taskId]
/// titled [title], due at [time] (minutes after midnight, its wall clock;
/// none for a task without a time), [minutesBefore] it (none for one at a
/// time of its own, D18), at [at] (local time); [id] the same on every
/// plan, so that the system's notification is replaced, not doubled.
final class const PlannedReminder({
  required final int id,
  required final String taskId,
  required final DateTime at,
  required final String title,
  final int? minutesBefore,
  final int? time,
}) with Equatable {
  @override
  List<Object?> get props => [id, taskId, at, minutesBefore, title, time];
}

/// The reminders to schedule [now] (D5): every reminder of each open task
/// that has a time on its date, and each at a time of its own (D18) of any
/// open task, the nearest first, those still ahead within
/// [horizon], no more than [limit] (iOS keeps 64 pending; a recurring
/// task's later times are planned once it moves on). A task's time is its
/// wall clock, so the reminder is at that time wherever the device is now.
List<PlannedReminder> planReminders(
  List<StoredTask> tasks, {
  required DateTime now,
  Duration horizon = const Duration(days: 30),
  int limit = 48,
}) {
  final end = now.add(horizon);
  bool ahead(DateTime at) => at.isAfter(now) && !at.isAfter(end);
  final plan = [
    for (final StoredTask(:id, :content) in tasks)
      if (content case TaskContent(
        completed: false,
        :final reminderTimes,
        :final title,
        :final date,
      ))
        for (final at in reminderTimes.toSet())
          if (ahead(at.at))
            PlannedReminder(
              id: reminderId(id, 'at ${at.day} ${at.time}'),
              taskId: id,
              at: at.at,
              title: title,
              time: date?.time,
            ),
    for (final StoredTask(:id, :content) in tasks)
      if (content case TaskContent(
        completed: false,
        date: TaskDate(:final day, time: final time?),
        :final reminders,
        :final title,
      ))
        for (final before in reminders.toSet())
          if (DateTime(
                day.year,
                day.month,
                day.day,
                0,
                time - before,
              )
              case final at when ahead(at))
            PlannedReminder(
              id: reminderId(id, before),
              taskId: id,
              at: at,
              minutesBefore: before,
              title: title,
              time: time,
            ),
  ]..sort((a, b) => a.at.compareTo(b.at));
  return plan.take(limit).toList();
}

/// The system's notification ID of the task [taskId]'s reminder [which]:
/// so many minutes ahead, or at a time of its own (D18); 31 bits of an
/// FNV-1a hash, the same in every run (Dart's `hashCode` of a string
/// isn't).
int reminderId(String taskId, Object which) {
  var hash = 0x811c9dc5;
  for (final unit in '$taskId/$which'.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}
