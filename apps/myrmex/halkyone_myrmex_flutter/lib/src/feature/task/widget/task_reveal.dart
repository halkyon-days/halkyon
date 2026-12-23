import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// The task quick add has just added, brought into view where a list shows
/// it, just above quick add's bar while that is open, as Todoist's (the
/// developer's review, 10 Nov 2026).
class TaskReveal() extends ChangeNotifier {
  String? _pending;

  /// The task to be brought into view, until a row of it has been.
  String? get pending => _pending;

  /// How much of the window's foot quick add's bar and the keyboard cover,
  /// from the first task it added on until it closes: the lists' ends
  /// leave room for it, so that their last task can stand above the bar.
  double get cover => _cover;
  double _cover = 0;

  /// The top of quick add's bar in the window as it added the task; none
  /// for a dialog, which stands beside the list.
  double? get barTop => _barTop;
  double? _barTop;

  /// Quick add added the task [id], its bar's top at [barTop] in a window
  /// [height] high where it is a sheet.
  void added(String id, {double? barTop, double height = 0}) {
    _pending = id;
    _barTop = barTop;
    _cover = barTop == null ? 0 : max(_cover, height - barTop);
    notifyListeners();
  }

  /// Takes the task [id] to bring into view, once: true where it was the
  /// one pending.
  bool claim(String id) {
    if (_pending != id) {
      return false;
    }
    _pending = null;
    return true;
  }

  /// Quick add closed: the lists' ends as they were.
  void closed() {
    if (_pending == null && _cover == 0 && _barTop == null) {
      return;
    }
    _pending = null;
    _cover = 0;
    _barTop = null;
    notifyListeners();
  }
}

/// Holds the person's [TaskReveal] for their lists and quick add, above the
/// navigators, as quick add opens on the root one.
class const TaskRevealScope({
  required TaskReveal super.notifier,
  required super.child,
  super.key,
}) extends InheritedNotifier<TaskReveal> {
  /// The [TaskReveal] above [context], which rebuilds as it changes; none
  /// outside a person's app.
  static TaskReveal? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TaskRevealScope>()?.notifier;

  /// The [TaskReveal] above [context], without depending on it.
  static TaskReveal? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<TaskRevealScope>()?.notifier;
}

/// Brings [context], a row of the task just added, into view in its list:
/// just above quick add's bar, or within the list where it is a dialog.
void revealRow(BuildContext context, TaskReveal reveal) {
  final row = context.findRenderObject();
  final scrollable = Scrollable.maybeOf(context, axis: Axis.vertical);
  final view = scrollable?.context.findRenderObject();
  if (row is! RenderBox ||
      !row.hasSize ||
      scrollable == null ||
      view is! RenderBox) {
    return;
  }
  final rect = row.localToGlobal(Offset.zero) & row.size;
  final shown = view.localToGlobal(Offset.zero) & view.size;
  final foot = min(
    shown.bottom - MediaQuery.paddingOf(scrollable.context).bottom,
    reveal.barTop ?? double.infinity,
  );
  const gap = 8.0;
  final position = scrollable.position;
  final by = rect.bottom > foot - gap
      ? rect.bottom - (foot - gap)
      : rect.top < shown.top
      ? rect.top - shown.top
      : 0.0;
  if (by == 0) {
    return;
  }
  final to = (position.pixels + by).clamp(
    position.minScrollExtent,
    position.maxScrollExtent,
  );
  if (to != position.pixels) {
    unawaited(
      position.animateTo(
        to,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      ),
    );
  }
}

/// [child], a screen's tasks, leaving room at their end for quick add's
/// bar while it is open, and scrolling on down, a screenful at a time,
/// while the task just added has no row built yet to bring itself into
/// view: a long list builds those near its view alone.
class const TaskRevealRoom({required final Widget child, super.key})
    extends StatefulWidget {
  @override
  State<TaskRevealRoom> createState() => _TaskRevealRoomState();
}

class _TaskRevealRoomState() extends State<TaskRevealRoom> {
  TaskReveal? _reveal;
  String? _seeking;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reveal = TaskRevealScope.maybeOf(context);
    _reveal = reveal;
    final pending = reveal?.pending;
    if (pending != null && pending != _seeking) {
      _seeking = pending;
      _seek(pending, 0);
    }
  }

  /// Looks for the task [id] after a frame, [steps] screenfuls down so far.
  void _seek(String id, int steps) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final reveal = _reveal;
      if (!mounted ||
          reveal == null ||
          reveal.pending != id ||
          !TickerMode.valuesOf(context).enabled ||
          steps > 40) {
        _seeking = null;
        return;
      }
      final position = _listOf(context)?.position;
      if (position == null || position.pixels >= position.maxScrollExtent) {
        _seeking = null;
        return;
      }
      position.jumpTo(
        min(
          position.pixels + position.viewportDimension * 0.8,
          position.maxScrollExtent,
        ),
      );
      _seek(id, steps + 1);
    });
  }

  /// The first list going down in [context].
  static ScrollableState? _listOf(BuildContext context) {
    ScrollableState? found;
    void visit(Element element) {
      if (found != null) {
        return;
      }
      if (element
          case StatefulElement(
            :final ScrollableState state,
          )
          when state.position.axis == Axis.vertical) {
        found = state;
        return;
      }
      element.visitChildren(visit);
    }

    context.visitChildElements(visit);
    return found;
  }

  @override
  Widget build(BuildContext context) {
    final cover = _reveal?.cover ?? 0;
    if (cover == 0) {
      return widget.child;
    }
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        padding: media.padding.copyWith(
          bottom: max(media.padding.bottom, cover),
        ),
      ),
      child: widget.child,
    );
  }
}
