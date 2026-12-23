import 'dart:async';
import 'dart:collection';

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/row_spaces.dart';
import 'package:halkyone_myrmex_flutter/src/core/widget/menu_entry.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/stored_project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/widget/assignees.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/date_picker.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_pickers.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_writes.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The tasks chosen to act on together (the developer's, 1 Nov, ADR 0033,
/// D14, as Todoist's): a row swiped right, or held, starts choosing, a tap
/// then choosing more or fewer, until back or the bar's arrow ends it. One
/// for the whole frame, so choosing ends as another tab is chosen.
class TaskSelection() extends ChangeNotifier {
  var _active = false;
  final _ids = <String>{};

  /// Whether tasks are being chosen.
  bool get active => _active;

  /// The tasks chosen.
  Set<String> get ids => UnmodifiableSetView(_ids);

  /// Starts choosing, none chosen yet (a menu's Select tasks).
  void start() {
    if (!_active) {
      _active = true;
      notifyListeners();
    }
  }

  /// Chooses the task [id], or lets it go where it was chosen.
  void toggle(String id) {
    _active = true;
    if (!_ids.remove(id)) {
      _ids.add(id);
    }
    notifyListeners();
  }

  /// Stops choosing.
  void end() {
    if (_active) {
      _active = false;
      _ids.clear();
      notifyListeners();
    }
  }

  /// Keeps only the chosen tasks that still exist among [existing].
  void keepOnly(Set<String> existing) {
    if (_ids.any((id) => !existing.contains(id))) {
      _ids.retainAll(existing);
      notifyListeners();
    }
  }
}

/// Hands the frame's [TaskSelection] down to its screens.
class const TaskSelectionScope({
  required TaskSelection super.notifier,
  required super.child,
  super.key,
}) extends InheritedNotifier<TaskSelection> {
  /// The selection above [context], where there is one: not in a sheet,
  /// which is above the frame.
  static TaskSelection? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<TaskSelectionScope>()
      ?.notifier;
}

/// The bar at the foot while tasks are chosen, in the navigation bar's
/// place: their date, moving them, their labels, their priority, and more
/// (deleting, duplicating, completing them, their deadline), as Todoist's.
class const TaskSelectionBar({
  required final TaskSelection selection,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final none = selection.ids.isEmpty;
    final actions = _SelectionActions(context, selection);
    Widget button(String tooltip, IconData icon, VoidCallback onPressed) =>
        IconButton(
          tooltip: tooltip,
          icon: Icon(icon),
          onPressed: none ? null : onPressed,
        );
    return BottomAppBar(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          button(l10n.selectionDate, LucideIcons.calendar, actions.date),
          button(l10n.selectionMove, LucideIcons.folderInput, actions.move),
          button(l10n.selectionLabels, LucideIcons.tag, actions.labels),
          button(l10n.selectionPriority, LucideIcons.flag, actions.priority),
          PopupMenuButton<VoidCallback>(
            tooltip: l10n.selectionMore,
            enabled: !none,
            icon: const Icon(LucideIcons.ellipsisVertical),
            onSelected: (action) => action(),
            itemBuilder: (context) {
              final count = selection.ids.length;
              return [
                PopupMenuItem(
                  value: actions.complete,
                  child: MenuEntry(
                    LucideIcons.circleCheck,
                    l10n.selectionComplete(count),
                  ),
                ),
                PopupMenuItem(
                  value: actions.duplicate,
                  child: MenuEntry(
                    LucideIcons.copyPlus,
                    l10n.selectionDuplicate(count),
                  ),
                ),
                PopupMenuItem(
                  value: actions.deadline,
                  child: MenuEntry(LucideIcons.target, l10n.selectionDeadline),
                ),
                // Where every one is in the same shared project (ADR
                // 0052, D7).
                if (actions.assignable)
                  PopupMenuItem(
                    key: selectionAssignKey,
                    value: actions.assign,
                    child: MenuEntry(LucideIcons.userPlus, l10n.taskAssign),
                  ),
                const PopupMenuDivider(),
                PopupMenuItem(
                  value: actions.delete,
                  child: MenuEntry(
                    LucideIcons.trash2,
                    l10n.selectionDelete(count),
                    destructive: true,
                  ),
                ),
              ];
            },
          ),
        ],
      ),
    );
  }
}

/// The key of the selection's *Assign* entry.
const selectionAssignKey = ValueKey('selection-assign');

/// The menu of the task [task], opened by a right click at [position]
/// (the developer's review, 9 Nov 2026): what the selection bar does, for
/// it alone, without choosing it.
Future<void> showTaskMenu(
  BuildContext context,
  OpenTask task,
  Offset position,
) async {
  final l10n = AppLocalizations.of(context);
  final actions = _SelectionActions(
    context,
    TaskSelection()..toggle(task.id),
    one: true,
  );
  final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
  final action = await showMenu<Future<void> Function()>(
    context: context,
    position: RelativeRect.fromRect(
      position & Size.zero,
      Offset.zero & overlay.size,
    ),
    items: [
      if (!task.content.completed)
        PopupMenuItem(
          value: actions.complete,
          child: MenuEntry(LucideIcons.circleCheck, l10n.taskComplete),
        ),
      PopupMenuItem(
        value: actions.date,
        child: MenuEntry(LucideIcons.calendar, l10n.selectionDate),
      ),
      PopupMenuItem(
        value: actions.move,
        child: MenuEntry(LucideIcons.folderInput, l10n.selectionMove),
      ),
      PopupMenuItem(
        value: actions.labels,
        child: MenuEntry(LucideIcons.tag, l10n.selectionLabels),
      ),
      PopupMenuItem(
        value: actions.priority,
        child: MenuEntry(LucideIcons.flag, l10n.selectionPriority),
      ),
      PopupMenuItem(
        value: actions.deadline,
        child: MenuEntry(LucideIcons.target, l10n.selectionDeadline),
      ),
      PopupMenuItem(
        value: actions.duplicate,
        child: MenuEntry(LucideIcons.copyPlus, l10n.taskDuplicate),
      ),
      if (actions.assignable)
        PopupMenuItem(
          value: actions.assign,
          child: MenuEntry(LucideIcons.userPlus, l10n.taskAssign),
        ),
      const PopupMenuDivider(),
      PopupMenuItem(
        value: actions.delete,
        child: MenuEntry(
          LucideIcons.trash2,
          l10n.taskDelete,
          destructive: true,
        ),
      ),
    ],
  );
  if (action != null && context.mounted) {
    await action();
  }
}

/// What the bar does to the chosen tasks, written through the person's
/// [TaskRepository] together: shown at once, as choosing ends, and shown
/// as they were again, with a snack bar, where writing fails; for a task's
/// own menu ([one]), a selection of it alone that nobody sees.
class _SelectionActions(
  final BuildContext _context,
  final TaskSelection _selection, {
  final bool one = false,
}) {
  AppLocalizations get _l10n => AppLocalizations.of(_context);

  TaskRepository get _tasks => PersonScope.of<MyrmexPerson>(_context).tasks;

  /// The chosen tasks as they are now.
  List<OpenTask> get _chosen {
    final ids = _selection.ids;
    return [
      for (final task in _context.read<MyrmexCubit>().state.tasks)
        if (ids.contains(task.id)) task,
    ];
  }

  /// Writes [change] into each chosen task, shown at once.
  Future<void> _each(TaskContent Function(TaskContent content) change) {
    final contents = {
      for (final task in _chosen) task.id: change(task.content),
    };
    return _write(
      (tasks) => withChanges(tasks, contents),
      () => _tasks.updateAll(contents),
    );
  }

  /// Shows [change] at once while [write] makes it ([writeTasks]), and
  /// stops choosing.
  Future<T?> _write<T>(TaskChange change, Future<T> Function() write) {
    final written = writeTasks(_context, change: change, write: write);
    _selection.end();
    return written;
  }

  Future<void> _guard(Future<void> Function() write) async {
    final messenger = ScaffoldMessenger.of(_context);
    final keysMissing = _l10n.keysMissing;
    final viewOnly = _l10n.projectViewOnly;
    try {
      await write();
      _selection.end();
    } on KeysMissing {
      messenger.showSnackBar(SnackBar(content: Text(keysMissing)));
    } on ViewOnly {
      messenger.showSnackBar(SnackBar(content: Text(viewOnly)));
    }
  }

  /// The value every chosen task shares, or null where they differ.
  T? _shared<T>(T Function(TaskContent content) of) {
    final values = {for (final task in _chosen) of(task.content)};
    return values.length == 1 ? values.single : null;
  }

  Future<void> date() async {
    if (await pickTaskDate(
          _context,
          current: _shared<TaskDate?>((content) => content.date),
        )
        case (:final date)) {
      await _each((content) => content.copyWith(date: () => date));
    }
  }

  Future<void> move() async {
    if (await pickProject(
          _context,
          _shared((content) => content.projectId),
        )
        case final projectId?) {
      final ids = _selection.ids.toList();
      final tasks = _tasks;
      await _write(
        (all) => withChanges(all, movedTo(all, ids, projectId)),
        () => tasks.move(ids, projectId),
      );
    }
  }

  /// Ticked are the labels every chosen task has; the labels ticked are
  /// added to each, and those every one had and are no longer ticked are
  /// taken off, the others each has kept.
  Future<void> labels() async {
    final chosen = _chosen;
    final common = chosen
        .map((task) => task.content.labelIds.toSet())
        .reduce((a, b) => a.intersection(b));
    if (await pickLabels(_context, [...common]) case final picked?) {
      final ticked = picked.toSet();
      final dropped = common.difference(ticked);
      await _each(
        (content) => content.copyWith(
          labelIds: {
            ...content.labelIds.where((id) => !dropped.contains(id)),
            ...ticked,
          }.toList(),
        ),
      );
    }
  }

  Future<void> priority() async {
    if (await pickPriority(
          _context,
          _shared((content) => content.priority) ?? Priority.none,
        )
        case final priority?) {
      await _each((content) => content.copyWith(priority: priority));
    }
  }

  Future<void> deadline() async {
    if (await pickDeadline(
          _context,
          current: _shared<Day?>((content) => content.deadline),
        )
        case (:final day)) {
      await _each((content) => content.copyWith(deadline: () => day));
    }
  }

  /// The shared project every chosen task is in, where they are all in
  /// one and the person changes it; none otherwise.
  StoredProject? get _assignedIn {
    final state = _context.read<MyrmexCubit>().state;
    final projects = {for (final task in _chosen) task.content.projectId};
    if (projects.length != 1) {
      return null;
    }
    return switch (state.projectOf(projects.single)) {
      final project? when project.isShared && !project.viewOnly => project,
      _ => null,
    };
  }

  /// Whether the chosen tasks can be assigned together (ADR 0052, D7).
  bool get assignable => _assignedIn != null;

  /// Assigns the chosen tasks to one of their project's Owner and Editors,
  /// or to nobody.
  Future<void> assign() async {
    final project = _assignedIn;
    if (project == null) {
      return;
    }
    if (await pickAssignee(
          _context,
          assignableIn(_context, project),
          _shared<String?>((content) => content.assigneeId),
        )
        case (:final member)) {
      final ids = _selection.ids.toList();
      final tasks = _tasks;
      await _write(
        (all) => withChanges(all, {
          for (final task in all)
            if (ids.contains(task.id))
              task.id: task.content.copyWith(assigneeId: () => member),
        }),
        () => tasks.assign(ids, member),
      );
    }
  }

  Future<void> duplicate() => _guard(() async {
    for (final task in _chosen) {
      await _tasks.duplicate(task.id);
    }
  });

  /// Marks each done (a recurring one moving on), with an Undo for all.
  Future<void> complete() async {
    final l10n = _l10n;
    final context = _context;
    final tasks = _tasks;
    final chosen = _chosen.where((task) => !task.content.completed).toList();
    if (chosen.isNotEmpty) {
      // Once for them all.
      unawaited(
        PersonScope.of<MyrmexPerson>(context).completionFeedback.completed(),
      );
    }
    final reopen = context
        .read<MyrmexCubit>()
        .state
        .settings
        .tasks
        .resetSubTasks;
    final now = clock.now();
    // Taken now: the bar and the rows go as choosing ends.
    final messenger = ScaffoldMessenger.of(context);
    final before = await _write(
      (all) => withChanges(all, {
        for (final task in chosen)
          task.id: completedContent(task.content, now: now),
      }),
      () => tasks.completeAll([
        for (final task in chosen) StoredTask(task.id, task.content),
      ], reopenSubTasks: reopen),
    );
    if (before != null && before.isNotEmpty) {
      showUndoSnackBarOn(
        messenger,
        message: l10n.tasksCompleted(chosen.length),
        onUndo: () => unawaited(tasks.restore(before)),
      );
    }
  }

  Future<void> delete() async {
    final l10n = _l10n;
    final count = _selection.ids.length;
    final single = switch (_chosen) {
      [final task] when one => task,
      _ => null,
    };
    if (await confirmDestructiveAction(
      _context,
      title: single == null ? l10n.selectionDeleteTitle : l10n.taskDeleteTitle,
      message: switch (single) {
        final task? => l10n.taskDeleteMessage(task.content.title),
        null => l10n.selectionDeleteMessage(count),
      },
      confirmLabel: single == null
          ? l10n.selectionDelete(count)
          : l10n.taskDelete,
    )) {
      final ids = _selection.ids.toList();
      final tasks = _tasks;
      await _write((all) {
        final gone = withSubTasks({...ids}, all);
        return [
          for (final task in all)
            if (!gone.contains(task.id)) task,
        ];
      }, () => tasks.deleteAll(ids));
    }
  }
}
