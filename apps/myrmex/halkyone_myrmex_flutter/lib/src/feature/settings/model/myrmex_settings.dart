import 'package:equatable/equatable.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_view.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';

/// How Upcoming lays out its days (ADR 0033, D17, as Todoist's).
enum UpcomingLayout() {
  /// Day under day, as a list.
  agenda,

  /// Three days side by side, their hours down the screen.
  threeDay,
}

/// What a task's block in the 3-day grid is coloured by (D17).
enum TaskColoring() {
  priority,
  label,
  project,
}

/// Upcoming's Display (D17): its [layout], what the 3-day grid colours
/// tasks by, and the rest as a project's ([filters]: done tasks, future
/// occurrences, sorting, and the filters by deadline, priority and label;
/// its date filter, grouping and layout unused, the days being Upcoming's).
final class const UpcomingView({
  final UpcomingLayout layout = UpcomingLayout.agenda,
  final TaskColoring coloring = TaskColoring.priority,
  final ProjectView filters = const ProjectView(),
}) with Equatable {
  /// Whether nothing is changed from how Upcoming shows at first.
  bool get isDefault => this == const UpcomingView();

  UpcomingView copyWith({
    UpcomingLayout? layout,
    TaskColoring? coloring,
    ProjectView? filters,
  }) => UpcomingView(
    layout: layout ?? this.layout,
    coloring: coloring ?? this.coloring,
    filters: filters ?? this.filters,
  );

  @override
  List<Object?> get props => [layout, coloring, filters];
}

/// How Today lays out its tasks (ADR 0033, D30, as Todoist's).
enum TodayLayout() {
  /// What is overdue, then today's, as a list.
  list,

  /// Today's hours, its timed tasks as blocks, beside the Plan.
  calendar,
}

/// Today's Display (D30): its [layout], and whether its Plan stands beside
/// the day where the window is wide enough ([plan]; a phone's opens as a
/// sheet when asked).
final class const TodayView({
  final TodayLayout layout = TodayLayout.list,
  final bool plan = true,

  /// Whose tasks it and its Plan keep (ADR 0052, D9); none chosen: the
  /// person's and nobody's.
  final AssigneeFilter? assignees,
}) with Equatable {
  /// Whether its Display is as at first: the Plan beside it doesn't count,
  /// being shown or hidden from Today's app bar.
  bool get isDefault => layout == TodayLayout.list && assignees == null;

  TodayView copyWith({
    TodayLayout? layout,
    bool? plan,
    AssigneeFilter? assignees,
  }) => TodayView(
    layout: layout ?? this.layout,
    plan: plan ?? this.plan,
    assignees: assignees ?? this.assignees,
  );

  @override
  List<Object?> get props => [layout, plan, assignees];
}

/// The person's settings of tasks (ADR 0033, D4).
final class const TaskSettings({
  /// The weekday weeks start on (`DateTime.monday` to `sunday`); none: the
  /// language's.
  final int? weekStart,

  /// Whether a recurring task done opens its sub-tasks again, as Todoist's.
  final bool resetSubTasks = true,
}) with Equatable {
  TaskSettings copyWith({int? Function()? weekStart, bool? resetSubTasks}) =>
      TaskSettings(
        weekStart: weekStart == null ? this.weekStart : weekStart(),
        resetSubTasks: resetSubTasks ?? this.resetSubTasks,
      );

  @override
  List<Object?> get props => [weekStart, resetSubTasks];
}

/// The person's settings of reminders (D4, D5).
final class const ReminderSettings({
  /// How many minutes before its time a task given a time is reminded of
  /// (0: at the time), where it has no reminder of its own; none: never.
  final int? automatic,

  /// How many minutes a reminder snoozed comes back after.
  final int snooze = 15,
}) with Equatable {
  ReminderSettings copyWith({int? Function()? automatic, int? snooze}) =>
      ReminderSettings(
        automatic: automatic == null ? this.automatic : automatic(),
        snooze: snooze ?? this.snooze,
      );

  @override
  List<Object?> get props => [automatic, snooze];
}

/// A time away (D36): from a day, to one once it ended.
final class const Vacation(final Day from, [final Day? to]) with Equatable {
  /// Whether [day] falls in it.
  bool holds(Day day) =>
      day.compareTo(from) >= 0 && (to == null || day.compareTo(to!) <= 0);

  @override
  List<Object?> get props => [from, to];
}

/// The person's goals (D36): tasks a day and a week, the weekdays off
/// (`DateTime.monday` to `sunday`), their vacations, which stay kept so a
/// streak over one still holds afterwards, and the day whose goal was last
/// marked (Today's card, shown once a day).
final class const GoalSettings({
  final int daily = 5,
  final int weekly = 30,
  final Set<int> daysOff = const {DateTime.saturday, DateTime.sunday},
  final List<Vacation> vacations = const [],
  final Day? celebrated,
}) with Equatable {
  /// Whether the person is away now.
  bool get onVacation =>
      vacations.lastOrNull?.to == null && vacations.isNotEmpty;

  /// Whether no goal is asked on [day].
  bool isRestDay(Day day) =>
      daysOff.contains(day.weekday) ||
      vacations.any((vacation) => vacation.holds(day));

  /// Vacation started on [today], or the one running ended the day before
  /// (the same day: as if it had not been).
  GoalSettings withVacation({required bool on, required Day today}) {
    if (on == onVacation) {
      return this;
    }
    final earlier = [...vacations];
    if (on) {
      return copyWith(vacations: [...earlier, Vacation(today)]);
    }
    final running = earlier.removeLast();
    return copyWith(
      vacations: running.from == today
          ? earlier
          : [...earlier, Vacation(running.from, today.plus(-1))],
    );
  }

  GoalSettings copyWith({
    int? daily,
    int? weekly,
    Set<int>? daysOff,
    List<Vacation>? vacations,
    Day? celebrated,
  }) => GoalSettings(
    daily: daily ?? this.daily,
    weekly: weekly ?? this.weekly,
    daysOff: daysOff ?? this.daysOff,
    vacations: vacations ?? this.vacations,
    celebrated: celebrated ?? this.celebrated,
  );

  @override
  List<Object?> get props => [daily, weekly, daysOff, vacations, celebrated];
}

/// The person's settings of Todo's (D4, D17): one sealed row of theirs,
/// synced to every device (`todo_settings`): [upcoming]'s and [today]'s
/// Displays, the settings of [tasks] and [reminders], their [goals], and
/// the place their forecast is for ([weatherPlace], D40; none: each task's
/// own).
final class const MyrmexSettings({
  final UpcomingView upcoming = const UpcomingView(),
  final TodayView today = const TodayView(),
  final TaskSettings tasks = const TaskSettings(),
  final ReminderSettings reminders = const ReminderSettings(),
  final GoalSettings goals = const GoalSettings(),
  final TaskLocation? weatherPlace,
}) with Equatable {
  MyrmexSettings copyWith({
    UpcomingView? upcoming,
    TodayView? today,
    TaskSettings? tasks,
    ReminderSettings? reminders,
    GoalSettings? goals,
    TaskLocation? Function()? weatherPlace,
  }) => MyrmexSettings(
    upcoming: upcoming ?? this.upcoming,
    today: today ?? this.today,
    tasks: tasks ?? this.tasks,
    reminders: reminders ?? this.reminders,
    goals: goals ?? this.goals,
    weatherPlace: weatherPlace == null ? this.weatherPlace : weatherPlace(),
  );

  @override
  List<Object?> get props => [
    upcoming,
    today,
    tasks,
    reminders,
    goals,
    weatherPlace,
  ];
}
