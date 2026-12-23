import 'package:equatable/equatable.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/repeat.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/model/weather_needs.dart';

/// A day of the calendar, as a task's date and deadline name it (ADR 0033,
/// D6): the person's own, the same wherever they are.
final class const Day(final int year, final int month, final int day)
    with Equatable
    implements Comparable<Day> {
  /// The day [at] falls on, where it is.
  factory of(DateTime at) => Day(at.year, at.month, at.day);

  /// The day as `YYYY-MM-DD`; null for anything else.
  static Day? tryParse(String text) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
    if (match == null) {
      return null;
    }
    final day = Day(
      int.parse(match[1]!),
      int.parse(match[2]!),
      int.parse(match[3]!),
    );
    // No 31 February: the day must be one.
    final date = day.toDate();
    return date.month == day.month && date.day == day.day ? day : null;
  }

  /// The day's start, local time.
  DateTime toDate() => DateTime(year, month, day);

  /// The day [days] later (or earlier, below zero).
  Day plus(int days) => Day.of(DateTime(year, month, day + days));

  /// Its weekday, `DateTime.monday` (1) to `sunday` (7).
  int get weekday => toDate().weekday;

  /// The Monday of its week.
  Day get weekStart => plus(1 - weekday);

  /// How many days its month has.
  int get daysInMonth => DateTime(year, month + 1, 0).day;

  /// Which of its month's weekdays like it it is: 1 for the first.
  int get weekOfMonth => (day - 1) ~/ 7 + 1;

  /// Whether it is the last of its month's weekdays like it.
  bool get lastWeekOfMonth => day + 7 > daysInMonth;

  /// How many days [other] comes after this one.
  int daysUntil(Day other) => DateTime.utc(
    other.year,
    other.month,
    other.day,
  ).difference(DateTime.utc(year, month, day)).inDays;

  @override
  int compareTo(Day other) => daysUntil(other).sign * -1;

  bool operator <(Day other) => compareTo(other) < 0;

  bool operator >(Day other) => compareTo(other) > 0;

  @override
  String toString() =>
      '${'$year'.padLeft(4, '0')}-${'$month'.padLeft(2, '0')}-'
      '${'$day'.padLeft(2, '0')}';

  @override
  List<Object?> get props => [year, month, day];
}

/// When a task is to be done (ADR 0033, D6): a [day], and on it a [time]
/// (minutes after midnight, the person's wall clock) with a [duration]
/// where one is given, and how it recurs, if it does ([repeat], D7). A time
/// without its zone means the same hour wherever the person is, as a paper
/// diary has it; reminders (step 4) may add the zone.
final class const TaskDate(
  final Day day, {
  final int? time,
  final Duration? duration,
  final Repeat? repeat,
}) with Equatable {
  /// The same on [day].
  TaskDate on(Day day) =>
      TaskDate(day, time: time, duration: duration, repeat: repeat);

  /// The same, recurring as [repeat] (none: not).
  TaskDate repeating(Repeat? repeat) =>
      TaskDate(day, time: time, duration: duration, repeat: repeat);

  @override
  List<Object?> get props => [day, time, duration, repeat];
}

/// A reminder at a moment of its own (ADR 0033, D18): on [day] at [time]
/// (minutes after midnight), the person's wall clock as [TaskDate]'s, so
/// it comes at that hour wherever the device is; apart from the task's
/// date, which it neither needs nor follows.
final class const ReminderTime(final Day day, final int time)
    with Equatable
    implements Comparable<ReminderTime> {
  /// The moment it comes, in the device's local time.
  DateTime get at => DateTime(day.year, day.month, day.day, 0, time);

  @override
  int compareTo(ReminderTime other) => switch (day.compareTo(other.day)) {
    0 => time.compareTo(other.time),
    final order => order,
  };

  @override
  List<Object?> get props => [day, time];
}

/// How urgent a task is (D6): [p1] the most, [none] not marked.
enum Priority() {
  p1,
  p2,
  p3,
  none;

  /// The priority numbered [number] (1 to 4); none for any other.
  static Priority ofNumber(int? number) => switch (number) {
    1 => p1,
    2 => p2,
    3 => p3,
    _ => none,
  };

  /// Its number, 1 to 4.
  int get number => index + 1;
}

/// What a task is (ADR 0033, D6), as its sealed payload holds it.
final class const TaskContent({
  /// What is to be done.
  required final String title,

  /// The project it is in.
  required final String projectId,
  final RichContent? description,

  /// The project's section it is in; none: above the sections.
  final String? sectionId,

  /// The task it is a sub-task of; none: a task of its own.
  final String? parentId,

  /// Its place among its siblings, smaller first.
  final double position = 0,

  /// When it is to be done; none: some time.
  final TaskDate? date,

  /// The day it must be done by, apart from [date] (as Todoist's).
  final Day? deadline,
  final Priority priority = Priority.none,

  /// Its labels' IDs.
  final List<String> labelIds = const [],

  /// Its reminders, each so many minutes before the time on its [date]
  /// (D5); none for a date without a time.
  final List<int> reminders = const [],

  /// Its reminders at moments of their own (D18), the earliest first,
  /// whatever its date.
  final List<ReminderTime> reminderTimes = const [],

  /// Where it happens (D32): several are alternatives, each reminding of
  /// it on arriving or leaving where it says so.
  final List<TaskLocation> locations = const [],

  /// The weather it needs (D40), its forecast judged by; none: any.
  final WeatherNeeds? weather,

  /// When it was done; none: not yet.
  final DateTime? completedAt,

  /// When a recurring task's past times were done, the oldest first (D6),
  /// for Reporting to count.
  final List<DateTime> completions = const [],

  /// Whether its sheet leaves out its sub-tasks that are done (the
  /// developer's, 1 Nov: its menu's Hide completed sub-tasks, as Todoist
  /// keeps it per task, on every device).
  final bool hideDoneSubTasks = false,

  /// Who in its shared project is to do it (ADR 0052, D7), by their
  /// membership's ID; none: nobody.
  final String? assigneeId,

  /// Who assigned it, by their membership's ID (D9's `assigned by`).
  final String? assignedBy,

  /// Who in its shared project did it (D8), by their membership's ID, while
  /// it is [completed]; none where nobody said, as an older version or a
  /// project of the person's own.
  final String? completedBy,

  /// Who did each of its [completions] (D8), by when; one an older version
  /// added names nobody.
  final Map<DateTime, String> completers = const {},

  /// Whether the person's automatic reminder was given it as its assignee
  /// (D10), so that one they took off stays off; theirs alone, kept with
  /// their reminders, never in the shared task's payload.
  final bool automaticGiven = false,

  /// What its payload holds that this version doesn't know (D18): written
  /// back as it was, so that a task changed here keeps what a newer version
  /// gave it.
  final Map<String, Object?> unknown = const {},
}) with Equatable {
  /// Whether it is done.
  bool get completed => completedAt != null;

  TaskContent copyWith({
    String? title,
    String? projectId,
    RichContent? description,
    String? Function()? sectionId,
    String? Function()? parentId,
    double? position,
    TaskDate? Function()? date,
    Day? Function()? deadline,
    Priority? priority,
    List<String>? labelIds,
    List<int>? reminders,
    List<ReminderTime>? reminderTimes,
    List<TaskLocation>? locations,
    WeatherNeeds? Function()? weather,
    DateTime? Function()? completedAt,
    List<DateTime>? completions,
    bool? hideDoneSubTasks,
    String? Function()? assigneeId,
    String? Function()? assignedBy,
    String? Function()? completedBy,
    Map<DateTime, String>? completers,
    bool? automaticGiven,
  }) => TaskContent(
    title: title ?? this.title,
    projectId: projectId ?? this.projectId,
    description: description ?? this.description,
    sectionId: sectionId == null ? this.sectionId : sectionId(),
    parentId: parentId == null ? this.parentId : parentId(),
    position: position ?? this.position,
    date: date == null ? this.date : date(),
    deadline: deadline == null ? this.deadline : deadline(),
    priority: priority ?? this.priority,
    labelIds: labelIds ?? this.labelIds,
    reminders: reminders ?? this.reminders,
    reminderTimes: reminderTimes ?? this.reminderTimes,
    locations: locations ?? this.locations,
    weather: weather == null ? this.weather : weather(),
    completedAt: completedAt == null ? this.completedAt : completedAt(),
    completions: completions ?? this.completions,
    hideDoneSubTasks: hideDoneSubTasks ?? this.hideDoneSubTasks,
    assigneeId: assigneeId == null ? this.assigneeId : assigneeId(),
    assignedBy: assignedBy == null ? this.assignedBy : assignedBy(),
    completedBy: completedBy == null ? this.completedBy : completedBy(),
    completers: completers ?? this.completers,
    automaticGiven: automaticGiven ?? this.automaticGiven,
    unknown: unknown,
  );

  @override
  List<Object?> get props => [
    title,
    projectId,
    description,
    sectionId,
    parentId,
    position,
    date,
    deadline,
    priority,
    labelIds,
    reminders,
    reminderTimes,
    locations,
    weather,
    completedAt,
    completions,
    hideDoneSubTasks,
    assigneeId,
    assignedBy,
    completedBy,
    completers,
    automaticGiven,
    unknown,
  ];
}

/// A task as the person's devices keep it: its [id] and what it is, or
/// [content] null where it doesn't open here: shown as locked, never half.
final class const StoredTask(final String id, final TaskContent? content)
    with Equatable {
  @override
  List<Object?> get props => [id, content];
}
