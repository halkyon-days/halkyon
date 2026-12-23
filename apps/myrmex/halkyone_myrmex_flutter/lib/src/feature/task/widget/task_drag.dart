import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/quick_add_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_selection.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_writes.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A task's row being dragged (ADR 0033, D16), and where the pointer went
/// down, so that how far it moved right says whether it is to become a
/// sub-task.
final class TaskDrag(final String id) {
  /// Where the pointer went down, across the screen.
  double startX = 0;

  /// How far below a 3-day grid's block's top the pointer went down (D17),
  /// so that the block keeps its place under it as it is dropped.
  double grabY = 0;
}

/// Moves the task [id] to [day], which can be undone for a moment: its
/// time, duration and recurrence kept, but where [time] is given, at
/// [time] (minutes after midnight), and where [allDay], without a time or
/// duration (D16, D17). Nothing where it is there already.
Future<void> moveTask(
  BuildContext context,
  String id,
  Day day, {
  int? time,
  bool allDay = false,
}) async {
  final l10n = AppLocalizations.of(context);
  final tasks = PersonScope.of<MyrmexPerson>(context).tasks;
  final task = context
      .read<MyrmexCubit>()
      .state
      .tasks
      .where((task) => task.id == id)
      .firstOrNull;
  if (task == null) {
    return;
  }
  final content = task.content;
  final date = content.date;
  final to = switch ((time, allDay)) {
    (final time?, _) => TaskDate(
      day,
      time: time,
      duration: date?.duration,
      repeat: date?.repeat,
    ),
    (null, true) => TaskDate(day, repeat: date?.repeat),
    (null, false) => date?.on(day) ?? TaskDate(day),
  };
  if (to == date) {
    return;
  }
  final moved = content.copyWith(date: () => to);
  // Taken now: the row dragged may have left by the time the write ends.
  final messenger = ScaffoldMessenger.of(context);
  final dayName = dayText(context, day, Day.of(clock.now()));
  final timeName = switch (to.time) {
    final time? => timeText(context, time),
    null => null,
  };
  // There at once; back, with a snack bar, where not kept.
  final written = await writeTasks(
    context,
    change: (all) => withChanges(all, {id: moved}),
    write: () async {
      await tasks.update(id, moved);
      return true;
    },
  );
  if (written != null) {
    showUndoSnackBarOn(
      messenger,
      message: l10n.taskMovedTo(
        switch (timeName) {
          final time? => '$dayName, $time',
          null => dayName,
        },
      ),
      onUndo: () => unawaited(tasks.update(id, content)),
    );
  }
}

/// The add button being dragged onto a list (D16).
final class const NewTaskDrag();

/// How far right a dragged row goes to become the sub-task of the row it
/// is dropped below.
const indentReach = 48.0;

/// Where a task dropped in a project's list goes: into [sectionId], under
/// [parentId] where given, between the siblings at [after] and [before].
final class const DropSpot({
  required final String? sectionId,
  final String? parentId,
  final double? after,
  final double? before,
}) {
  /// The position between [after] and [before].
  double get position => switch ((after, before)) {
    (null, null) => 0,
    (final after?, null) => after + 1,
    (null, final before?) => before - 1,
    (final after?, final before?) => (after + before) / 2,
  };
}

/// Drops what is dragged at [spot] in [projectId]: a task placed there with
/// its sub-tasks, which can be undone for a moment; the add button opens
/// quick add there.
Future<void> dropAt(
  BuildContext context,
  Object data,
  String projectId,
  DropSpot spot,
) async {
  switch (data) {
    case NewTaskDrag():
      await showQuickAdd(
        context,
        projectId: projectId,
        sectionId: spot.sectionId,
        parentId: spot.parentId,
        spot: spot,
      );
    case TaskDrag(:final id):
      final l10n = AppLocalizations.of(context);
      final tasks = PersonScope.of<MyrmexPerson>(context).tasks;
      final open = context.read<MyrmexCubit>().state.tasks;
      if (spot.parentId case final parent?
          when withSubTasks({id}, open).contains(parent)) {
        return;
      }
      final messenger = ScaffoldMessenger.of(context);
      // There at once; back, with a snack bar, where not kept.
      final before = await writeTasks(
        context,
        change: (all) => withChanges(
          all,
          placedAt(
            all,
            id,
            sectionId: spot.sectionId,
            parentId: spot.parentId,
            position: spot.position,
          ),
        ),
        write: () => tasks.place(
          id,
          sectionId: spot.sectionId,
          parentId: spot.parentId,
          position: spot.position,
        ),
      );
      if (before != null && before.isNotEmpty) {
        showUndoSnackBarOn(
          messenger,
          message: l10n.orderChanged,
          onUndo: () => unawaited(tasks.restore(before)),
        );
      }
  }
}

/// Where over a row a drop lands.
enum _Where() {
  above,
  below,
  under,
}

/// A row of a project's list a task or the add button can be dropped on
/// (D16): its upper half puts it at [above], its lower half at [below],
/// and a task dragged [indentReach] to the right there at [under], the
/// row's sub-task, where given. A line shows where, indented for a
/// sub-task. The row [excluded] (the one dragged) takes no drop.
class const TaskDropTarget({
  required final String projectId,
  required final DropSpot above,
  required final DropSpot below,
  required final Widget child,
  final DropSpot? under,
  final String? excluded,
  super.key,
}) extends StatefulWidget {
  @override
  State<TaskDropTarget> createState() => _TaskDropTargetState();
}

class _TaskDropTargetState() extends State<TaskDropTarget> {
  _Where? _hover;

  _Where _where(DragTargetDetails<Object> details) {
    final box = context.findRenderObject()! as RenderBox;
    final local = box.globalToLocal(details.offset);
    if (local.dy < box.size.height / 2) {
      return _Where.above;
    }
    if (details.data case TaskDrag(:final startX)
        when widget.under != null &&
            details.offset.dx - startX >= indentReach) {
      return _Where.under;
    }
    return _Where.below;
  }

  void _show(_Where? where) {
    if (where != _hover) {
      setState(() => _hover = where);
    }
  }

  @override
  Widget build(BuildContext context) {
    final line = Theme.of(context).colorScheme.primary;
    return DragTarget<Object>(
      onWillAcceptWithDetails: (details) => switch (details.data) {
        NewTaskDrag() => true,
        TaskDrag(:final id) => id != widget.excluded,
        _ => false,
      },
      onMove: (details) => _show(_where(details)),
      onLeave: (_) => _show(null),
      onAcceptWithDetails: (details) {
        final where = _where(details);
        _show(null);
        final spot = switch (where) {
          _Where.above => widget.above,
          _Where.below => widget.below,
          _Where.under => widget.under!,
        };
        unawaited(dropAt(context, details.data, widget.projectId, spot));
      },
      builder: (context, _, _) => Stack(
        children: [
          widget.child,
          if (_hover case final where?)
            Positioned(
              left: where == _Where.under ? 56 : 16,
              right: 16,
              top: where == _Where.above ? 0 : null,
              bottom: where == _Where.above ? null : 0,
              child: IgnorePointer(
                child: Container(
                  key: const ValueKey('drop-line'),
                  height: 2,
                  color: line,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A task's row dragged after a long press (D16), or with a mouse as soon
/// as it moves (the developer's, 16 Nov 2026: a mouse held still for the
/// long press moved a pixel or two, and the row's swipe took it), into
/// another place in its project, or a little to the right to become a sub-task, the list
/// scrolling at its edges, and a board's columns too at theirs (D17); not
/// while tasks are being chosen. [onDragging] hears when its drag starts
/// (true) and ends (false), as Today's Plan on a phone steps aside (D30).
class const DraggableTask({
  required final OpenTask task,
  required final Widget child,
  final ValueChanged<bool>? onDragging,
  super.key,
}) extends StatefulWidget {
  @override
  State<DraggableTask> createState() => _DraggableTaskState();
}

class _DraggableTaskState() extends State<DraggableTask> {
  late final _drag = TaskDrag(widget.task.id);

  /// One for each scrollable the row is in, innermost first.
  var _scrollers = <EdgeDraggingAutoScroller>[];

  /// Whether a drag is under way: the pointer leaving the row meanwhile
  /// keeps the draggable it started with.
  var _dragging = false;

  /// The row's own, kept as the mouse coming or going swaps the draggable
  /// around it, so the row (its own [UnderMouse]) isn't built anew.
  final _row = GlobalKey();

  void _stop() {
    for (final scroller in _scrollers) {
      scroller.stopAutoScroll();
    }
    _scrollers = [];
    widget.onDragging?.call(false);
    if (mounted) {
      setState(() => _dragging = false);
    }
  }

  @override
  void dispose() {
    for (final scroller in _scrollers) {
      scroller.stopAutoScroll();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selection = TaskSelectionScope.maybeOf(context);
    if (selection != null && selection.active) {
      return widget.child;
    }
    final theme = Theme.of(context);
    return UnderMouse(
      keep: _dragging,
      builder: (context, mouse) => Listener(
        onPointerDown: (event) => _drag.startX = event.position.dx,
        child: _draggable(theme, held: !mouse),
      ),
    );
  }

  /// The row's draggable: after a long press where [held], at once
  /// otherwise; the same in all else.
  Draggable<TaskDrag> _draggable(ThemeData theme, {required bool held}) {
    final make = held
        ? LongPressDraggable<TaskDrag>.new
        : Draggable<TaskDrag>.new;
    return make(
      data: _drag,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      onDragStarted: () {
        setState(() => _dragging = true);
        widget.onDragging?.call(true);
        _scrollers = [
          for (
            var scrollable = Scrollable.maybeOf(context);
            scrollable != null;
            scrollable = Scrollable.maybeOf(scrollable.context)
          )
            EdgeDraggingAutoScroller(scrollable, velocityScalar: 20),
        ];
      },
      onDragUpdate: (details) {
        for (final scroller in _scrollers) {
          scroller.startAutoScrollIfNecessary(
            Rect.fromCenter(
              center: details.globalPosition,
              width: 1,
              height: 64,
            ),
          );
        }
      },
      onDragEnd: (_) => _stop(),
      onDraggableCanceled: (_, _) => _stop(),
      onDragCompleted: _stop,
      feedback: Transform.translate(
        offset: const Offset(-24, -28),
        child: Material(
          elevation: 6,
          color: theme.colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              child: Text(
                widget.task.content.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge,
              ),
            ),
          ),
        ),
      ),
      childWhenDragging: Opacity(
        opacity: 0.4,
        child: KeyedSubtree(key: _row, child: widget.child),
      ),
      child: KeyedSubtree(key: _row, child: widget.child),
    );
  }
}

/// Builds [builder] with whether a mouse is over it, as a finger never
/// is: under a mouse a row drags at once and isn't swiped (the
/// developer's, 16 Nov 2026), a finger holding it and swiping it as
/// before. While [keep], it stays as it is, as a drag under way leaves
/// the row.
class const UnderMouse({
  required final Widget Function(BuildContext context, bool mouse) builder,
  final bool keep = false,
  super.key,
}) extends StatefulWidget {
  @override
  State<UnderMouse> createState() => _UnderMouseState();
}

class _UnderMouseState() extends State<UnderMouse> {
  var _mouse = false;

  /// Whether the pointer left while [UnderMouse.keep] held.
  var _left = false;

  void _set(bool mouse) {
    if (mouse != _mouse) {
      setState(() => _mouse = mouse);
    }
  }

  @override
  void didUpdateWidget(UnderMouse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.keep && !widget.keep && _left) {
      _left = false;
      _mouse = false;
    }
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (event) {
      _left = false;
      _set(event.kind == PointerDeviceKind.mouse);
    },
    onHover: (event) => _set(event.kind == PointerDeviceKind.mouse),
    onExit: (_) {
      if (widget.keep) {
        _left = true;
      } else {
        _set(false);
      }
    },
    child: widget.builder(context, _mouse),
  );
}

/// A day of Upcoming or a project's Calendar (D16, D17): the add button
/// dropped on it adds a task for [day], in [projectId] where given; a
/// task's row moves there ([moveTask]), its time, duration and recurrence
/// kept, which can be undone for a moment. Tinted while either is over it.
class const DayDropArea({
  required final Day day,
  required final Widget child,
  final String? projectId,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DragTarget<Object>(
    onWillAcceptWithDetails: (details) =>
        details.data is NewTaskDrag || details.data is TaskDrag,
    onAcceptWithDetails: (details) => switch (details.data) {
      TaskDrag(:final id) => unawaited(moveTask(context, id, day)),
      _ => unawaited(showQuickAdd(context, projectId: projectId, day: day)),
    },
    // Laid over the rows beside them, not around them: the rows paint on
    // the Material beneath.
    builder: (context, candidates, _) => Stack(
      children: [
        child,
        if (candidates.isNotEmpty)
          Positioned.fill(
            child: IgnorePointer(
              child: ColoredBox(
                color: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.08),
              ),
            ),
          ),
      ],
    ),
  );
}

/// A list's area the add button can be dropped on (D16), [onDrop] opening
/// quick add for it; tinted while the button is over it.
class const NewTaskDropArea({
  required final VoidCallback onDrop,
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DragTarget<NewTaskDrag>(
    onAcceptWithDetails: (_) => onDrop(),
    // Laid over the rows beside them, not around them: the rows paint on
    // the Material beneath.
    builder: (context, candidates, _) => Stack(
      children: [
        child,
        if (candidates.isNotEmpty)
          Positioned.fill(
            child: IgnorePointer(
              child: ColoredBox(
                color: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.08),
              ),
            ),
          ),
      ],
    ),
  );
}

/// The button adding a task, above the navigation bar (ADR 0033, D2); it
/// can be dragged onto the list to add the task there (D16), its place
/// meanwhile a larger × where dropping it gives up. Not [draggable] over
/// the hours of a day, where a tap or a stretch dragged says when instead
/// (the developer's review, 10 Nov 2026).
class const AddTaskButton({
  required final VoidCallback onPressed,
  final bool draggable = true,
  super.key,
}) extends StatelessWidget {
  /// The key of the × left in the button's place while it is dragged.
  static const cancelKey = ValueKey('add-task-cancel');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final button = FloatingActionButton(
      // Every tab keeps its own, alive beside the others: no hero flies.
      heroTag: null,
      tooltip: l10n.taskAddTitle,
      onPressed: onPressed,
      child: const Icon(LucideIcons.plus),
    );
    if (!draggable) {
      return button;
    }
    return Draggable<NewTaskDrag>(
      data: const NewTaskDrag(),
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: Transform.translate(
        offset: const Offset(-28, -28),
        child: Material(
          elevation: 8,
          shape: const CircleBorder(),
          color: scheme.primaryContainer,
          child: SizedBox.square(
            dimension: 56,
            child: Icon(LucideIcons.plus, color: scheme.onPrimaryContainer),
          ),
        ),
      ),
      childWhenDragging: DragTarget<NewTaskDrag>(
        // Taken, to do nothing: the drag given up.
        onAcceptWithDetails: (_) {},
        builder: (context, candidates, _) => Semantics(
          label: l10n.addTaskCancel,
          child: AnimatedContainer(
            key: cancelKey,
            duration: const Duration(milliseconds: 120),
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: candidates.isEmpty
                  ? scheme.surfaceContainerHighest
                  : scheme.errorContainer,
            ),
            child: Icon(
              LucideIcons.x,
              color: candidates.isEmpty
                  ? scheme.onSurfaceVariant
                  : scheme.onErrorContainer,
            ),
          ),
        ),
      ),
      child: button,
    );
  }
}
