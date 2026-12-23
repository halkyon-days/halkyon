import 'package:equatable/equatable.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_view.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';

/// What a member keeps of a shared project or task for themselves (ADR
/// 0052, D5), in a row of their own space (`OwnSettingRepository`); laid
/// over what every member shares of it as it is read, and split from it as
/// it is written.
sealed class const OwnSetting() with Equatable {
  /// The project's or task's ID.
  String get itemId;
}

/// A member's own of a shared project: its place among their projects,
/// whether it is a favourite, its Display and a calendar's address, whose
/// feed is a secret of theirs.
final class const ProjectOwn({
  required final String projectId,
  final double position = 0,
  final String? parentId,
  final bool favorite = false,
  final ProjectView view = const ProjectView(),
  final String? calendarUrl,
}) extends OwnSetting {
  /// What of [content] is a member's own, for the project [projectId].
  factory of(String projectId, ProjectContent content) => ProjectOwn(
    projectId: projectId,
    position: content.position,
    parentId: content.parentId,
    favorite: content.favorite,
    view: content.view,
    calendarUrl: content.calendarUrl,
  );

  @override
  String get itemId => projectId;

  /// [shared] as this member has it: under their own parent where they
  /// keep one (a shared project at the top of its space, on Serverpod's
  /// engine), else under the one every member shares (the core's).
  ProjectContent applyTo(ProjectContent shared) => shared.copyWith(
    position: position,
    parentId: () => parentId ?? shared.parentId,
    favorite: favorite,
    view: view,
    calendarUrl: () => calendarUrl,
  );

  @override
  List<Object?> get props => [
    projectId,
    position,
    parentId,
    favorite,
    view,
    calendarUrl,
  ];
}

/// What every member shares of [content]: what is a member's own
/// ([ProjectOwn]) as at first, its Display at its default.
ProjectContent sharedProjectOf(ProjectContent content) => content.copyWith(
  position: 0,
  parentId: () => null,
  favorite: false,
  view: content.defaultView,
  calendarUrl: () => null,
);

/// A member's own of a task in a shared project: its labels (each person's,
/// as Todoist's), its reminders, which of its places remind and how (by
/// their [TaskLocation.key]), and whether its done sub-tasks are hidden.
final class const TaskOwn({
  required final String taskId,
  final List<String> labelIds = const [],
  final List<int> reminders = const [],
  final List<ReminderTime> reminderTimes = const [],
  final Map<String, LocationTrigger> triggers = const {},
  final bool hideDoneSubTasks = false,

  /// Whether their automatic reminder was given it as its assignee (ADR
  /// 0052, D10).
  final bool automaticGiven = false,
}) extends OwnSetting {
  /// What of [content] is a member's own, for the task [taskId].
  factory of(String taskId, TaskContent content) => TaskOwn(
    taskId: taskId,
    labelIds: content.labelIds,
    reminders: content.reminders,
    reminderTimes: content.reminderTimes,
    triggers: {
      for (final place in content.locations)
        if (place.trigger != LocationTrigger.none) place.key: place.trigger,
    },
    hideDoneSubTasks: content.hideDoneSubTasks,
    automaticGiven: content.automaticGiven,
  );

  @override
  String get itemId => taskId;

  /// [shared] as this member has it.
  TaskContent applyTo(TaskContent shared) => shared.copyWith(
    labelIds: labelIds,
    reminders: reminders,
    reminderTimes: reminderTimes,
    locations: [
      for (final place in shared.locations)
        place.reminding(triggers[place.key] ?? LocationTrigger.none),
    ],
    hideDoneSubTasks: hideDoneSubTasks,
    automaticGiven: automaticGiven,
  );

  @override
  List<Object?> get props => [
    taskId,
    automaticGiven,
    labelIds,
    reminders,
    reminderTimes,
    triggers,
    hideDoneSubTasks,
  ];
}

/// What every member shares of [content]: what is a member's own
/// ([TaskOwn]) as at first, its places reminding nobody.
TaskContent sharedTaskOf(TaskContent content) => content.copyWith(
  labelIds: const [],
  reminders: const [],
  reminderTimes: const [],
  locations: [
    for (final place in content.locations)
      place.reminding(LocationTrigger.none),
  ],
  hideDoneSubTasks: false,
  automaticGiven: false,
);
