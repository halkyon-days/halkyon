import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_paths.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note_fields.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/row_spaces.dart';
import 'package:halkyone_myrmex_flutter/src/core/widget/menu_entry.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/widget/attachments.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/widget/task_comments.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/data/label_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/model/label.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/widget/location_picker.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/stored_project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_icon.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/widget/reminder_picker.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/widget/assignees.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/widget/view_only_note.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/quick_add_parser.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/date_picker.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/quick_add_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/repeat_picker.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_drag.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_pickers.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_tile.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/title_tokens.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/model/forecast.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/widget/weather_widgets.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/pane_widths.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/side_pane.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the task [id]'s sheet (ADR 0033, D8): where it is on top (its
/// project, an icon once tasks are above it, and the tasks above it, each
/// opening what it names), its menu (when it was added, Duplicate, hiding
/// its done sub-tasks, deleting it after asking), its title and
/// description to edit, a row for each of its date, deadline, priority,
/// project and labels, and its sub-tasks with one more to add.
///
/// Under the tabs' [TaskPane] it opens through the route (D41): `?task=`
/// on the screen showing, in the form the window's class has; elsewhere
/// as a sheet of its own.
Future<void> openTaskSheet(BuildContext context, String id) async {
  if (TaskPane.maybeOf(context) case final pane?) {
    pane.open(id);
    return;
  }
  await _showModal(
    context,
    asDialog: sheetShowsAsDialog(context),
    host: _TaskSheetHost(current: ValueNotifier(id)),
  );
}

/// Shows [host] as a dialog where [asDialog], else as the phone's sheet:
/// partway up, as high as its content (at most 65 % of the window), and
/// dragged up to the whole window, as Todoist's (the developer's review,
/// 3 Nov 2026).
Future<void> _showModal(
  BuildContext context, {
  required bool asDialog,
  required Widget host,
}) {
  if (asDialog) {
    return showAdaptiveSheet<void>(
      context,
      asDialog: true,
      builder: (context) => host,
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    builder: (context) => _DraggableSheet(
      builder: (scroll) => _SheetScroll(controller: scroll, child: host),
    ),
  );
}

/// The key of the handle atop a task's sheet on a phone.
const taskSheetHandleKey = ValueKey('task-sheet-handle');

/// The key of the title's field in a task's sheet and pane.
const taskTitleFieldKey = ValueKey('task-title-field');

/// A task's sheet on a phone: partway up as high as its content, at most
/// [_partway] of the window, and up to the whole window dragged.
class const _DraggableSheet({
  required final Widget Function(ScrollController scroll) builder,
}) extends StatefulWidget {
  /// How far up it opens at most.
  static const _partway = 0.65;

  @override
  State<_DraggableSheet> createState() => _DraggableSheetState();
}

class _DraggableSheetState() extends State<_DraggableSheet> {
  final _sheet = DraggableScrollableController();
  ScrollController? _scroll;

  @override
  void initState() {
    super.initState();
    // Once laid out, down to its content's height where that is less.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final scroll = _scroll;
      if (!mounted || scroll == null || !scroll.hasClients) {
        return;
      }
      final position = scroll.position;
      final window = MediaQuery.sizeOf(context).height;
      final content = position.maxScrollExtent + position.viewportDimension;
      final size = (content / window).clamp(0.25, _DraggableSheet._partway);
      if (_sheet.isAttached && size < _sheet.size) {
        _sheet.jumpTo(size);
      }
    });
  }

  @override
  void dispose() {
    _sheet.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
    controller: _sheet,
    expand: false,
    initialChildSize: _DraggableSheet._partway,
    minChildSize: 0.2,
    snap: true,
    builder: (context, scroll) {
      _scroll = scroll;
      return Material(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: widget.builder(scroll),
      );
    },
  );
}

/// The scrolling of a [_DraggableSheet] for the task's sheet inside it,
/// whose whole content scrolls with it so that dragging it drags the sheet.
class const _SheetScroll({
  required final ScrollController controller,
  required super.child,
}) extends InheritedWidget {
  static ScrollController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SheetScroll>()?.controller;

  @override
  bool updateShouldNotify(_SheetScroll oldWidget) =>
      controller != oldWidget.controller;
}

/// A sheet's task, [current], which a step of its path or a sub-task
/// replaces in place (the developer's review, 4 Nov 2026: a sub-task had
/// opened a sheet over the sheet). Under a [TaskPane] the route holds it
/// and the pane the tasks shown before, so the system's back returns to
/// the last; every other way of closing it (a tap beside it, a swipe down,
/// Escape) closes it whole.
class const _TaskSheetHost({
  required final ValueNotifier<String?> current,
  final TaskPaneController? pane,
}) extends StatefulWidget {
  @override
  State<_TaskSheetHost> createState() => _TaskSheetHostState();
}

class _TaskSheetHostState() extends State<_TaskSheetHost> {
  /// The tasks shown before, the last most recently, where no pane keeps
  /// them.
  final _history = <String>[];

  /// Shows [id] in the sheet's place.
  void _show(String id) {
    if (widget.pane case final pane?) {
      pane.open(id, within: true);
      return;
    }
    final current = widget.current.value;
    if (id == current || current == null) {
      return;
    }
    final before = _history.indexOf(id);
    if (before >= 0) {
      _history.removeRange(before, _history.length);
    } else {
      _history.add(current);
    }
    widget.current.value = id;
  }

  /// Shows [id] in place of the task shown, the same task under a new ID.
  void _follow(String id) {
    if (widget.pane case final pane?) {
      pane.follow(id);
    } else {
      widget.current.value = id;
    }
  }

  /// Back from the system: the task shown before, while there is one and
  /// nothing is open over the sheet (a picker, which back closes first).
  Future<bool> _back() async {
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) {
      return false;
    }
    if (widget.pane case final pane?) {
      return pane.back();
    }
    if (_history.isEmpty) {
      return false;
    }
    widget.current.value = _history.removeLast();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final sheet = ValueListenableBuilder(
      valueListenable: widget.current,
      builder: (context, id, _) => switch (id) {
        final id? => _TaskSheet(
          key: ValueKey(id),
          id: id,
          onOpen: _show,
          onFollow: _follow,
        ),
        // Closing, the route no longer naming it.
        null => const SizedBox.shrink(),
      },
    );
    final scoped = switch (widget.pane) {
      final pane? => _TaskPaneScope(controller: pane, child: sheet),
      null => sheet,
    };
    // Not a PopScope: that would hold back a tap beside the sheet and
    // Escape too, which close it whole. Back alone goes through the router.
    return Router.maybeOf(context) == null
        ? scoped
        : BackButtonListener(onBackButtonPressed: _back, child: scoped);
  }
}

/// What a [TaskPane] offers the screens and sheets below it: the task
/// open, opening another, closing it, and what was typed into a task's
/// title as its sheet moved to another form.
abstract interface class TaskPaneController() {
  /// The task open, as the route names it; none for none.
  String? get id;

  /// Opens [id], [within] the sheet showing (a sub-task, a step of its
  /// path), so that back returns to the one shown before.
  void open(String id, {bool within = false});

  /// Shows [id] in place of the task open, as the same task under the ID
  /// a move across spaces gave it (ADR 0052, D18): back skips nothing.
  void follow(String id);

  /// Back to the task shown before in the sheet; false where none was.
  bool back();

  /// Closes the task.
  void close();

  /// What was typed into each task's title and not yet saved, kept as its
  /// sheet goes to another form.
  Map<String, String> get drafts;
}

/// A task's modal sheet or dialog shown by a [TaskPane], in its [form].
class _Modal(final _Form form) {
  /// Its route, once built.
  ModalRoute<Object?>? route;

  /// Whether the pane closed it, not the person.
  bool dismissed = false;

  /// Closes it, and whatever stands over it (a picker).
  void dismiss() {
    dismissed = true;
    final route = this.route;
    if (route == null || !route.isActive) {
      return;
    }
    route.navigator?.popUntil((other) => other == route);
    route.navigator?.pop();
  }
}

/// The window's classes' forms of a task (D41).
enum _Form() {
  sheet,
  dialog,
  pane,
}

/// A task open over the tabs, as the route names it (`?task=`, ADR 0033,
/// D41, the developer's, 16 Nov 2026), in the form of the window's class:
/// below medium windows the phone's sheet (a dialog on the desktop, D11),
/// in medium ones a dialog, and from expanded windows on a pane beside the
/// list (D2, Material's list–detail layout), [child] the list. Resized, an
/// open task moves to the other form, what was typed kept; closed (back, a
/// tap beside it, its close), the route no longer names it, and the screen
/// beneath stays as it was. [location] is where the router is.
class const TaskPane({
  required final Uri location,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  /// How wide the pane is until the person chooses (D33).
  static const width = 420.0;

  /// The pane above [context], where there is one.
  static TaskPaneController? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_TaskPaneScope>()?.controller;

  @override
  State<TaskPane> createState() => _TaskPaneState();
}

class _TaskPaneState() extends State<TaskPane> implements TaskPaneController {
  /// The task the modal sheet or dialog shows, following the route after
  /// each frame: set while building, it would rebuild the modal's own
  /// subtree then.
  late final _current = ValueNotifier<String?>(_taskOf(widget.location));

  /// The tasks shown before in the sheet, the last most recently.
  final _history = <String>[];

  @override
  final drafts = <String, String>{};

  /// The modal sheet or dialog showing, if any.
  _Modal? _modal;

  static String? _taskOf(Uri location) => location.queryParameters['task'];

  @override
  String? get id => _taskOf(widget.location);

  /// Where the router is, naming [task], or none.
  String _at(String? task) {
    final location = widget.location;
    final query = {...location.queryParameters}..remove('task');
    if (task != null) {
      query['task'] = task;
    }
    return Uri(
      path: location.path,
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }

  @override
  void open(String id, {bool within = false}) {
    final current = this.id;
    if (within && current != null && current != id) {
      final before = _history.indexOf(id);
      if (before >= 0) {
        _history.removeRange(before, _history.length);
      } else {
        _history.add(current);
      }
    } else if (!within) {
      _history.clear();
    }
    GoRouter.of(context).go(_at(id));
  }

  @override
  void follow(String id) => GoRouter.of(context).go(_at(id));

  @override
  bool back() {
    if (_history.isEmpty) {
      return false;
    }
    GoRouter.of(context).go(_at(_history.removeLast()));
    return true;
  }

  @override
  void close() {
    _history.clear();
    GoRouter.of(context).go(_at(null));
  }

  @override
  void didUpdateWidget(TaskPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (id == null) {
      _history.clear();
    }
  }

  @override
  void dispose() {
    // A modal shown goes with the pane (the person signing out).
    _modal?.dismiss();
    _current.dispose();
    super.dispose();
  }

  /// How wide the room beside the rail or sidebar is, as last laid out:
  /// the pane needs [paneRoom] of it.
  double _room = double.infinity;

  /// The room the pane needs beside the rail or sidebar, list and task
  /// together (the developer's, 17 Nov 2026: by the window alone, a
  /// 918 dp window with the sidebar open squeezed the list).
  static const paneRoom = 840.0;

  _Form _formOf(BuildContext context) => switch (context.windowSize) {
    final size when size.isAtLeastMedium =>
      _room >= paneRoom ? _Form.pane : _Form.dialog,
    // A dialog on the desktop at every width (D11).
    _ when sheetShowsAsDialog(context) => _Form.dialog,
    _ => _Form.sheet,
  };

  /// Brings the modal sheet or dialog in line with the task open and the
  /// window's class, after the frame.
  void _sync() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) {
      return;
    }
    _current.value = id;
    final form = id == null ? null : _formOf(context);
    final modal = _modal;
    if (modal != null && modal.form == form) {
      return;
    }
    if (modal != null) {
      // Moving to another form, or the route no longer naming a task.
      _modal = null;
      modal.dismiss();
    }
    if (form == null || form == _Form.pane) {
      return;
    }
    _present(form);
  });

  void _present(_Form form) {
    final shown = _current.value;
    final modal = _modal = _Modal(form);
    final closed = _showModal(
      context,
      asDialog: form == _Form.dialog,
      host: Builder(
        builder: (context) {
          // The modal's route, to close it by when it moves.
          modal.route ??= ModalRoute.of(context);
          return _TaskSheetHost(current: _current, pane: this);
        },
      ),
    );
    unawaited(
      closed.then((_) {
        if (identical(_modal, modal)) {
          _modal = null;
        }
        // Closed by the person (back, a tap beside it, its close): the
        // route no longer names it, where it still does.
        if (mounted && !modal.dismissed && id != null && id == shown) {
          close();
        }
      }),
    );
  }

  /// Back from the system on the pane: the task before, else closing it.
  Future<bool> _paneBack() async {
    if (id == null || !(ModalRoute.of(context)?.isCurrent ?? true)) {
      return false;
    }
    if (!back()) {
      close();
    }
    return true;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    // The room it has decides, beside the rail or the sidebar, open or
    // not, as it changes.
    builder: (context, constraints) {
      _room = constraints.maxWidth;
      return _built(context);
    },
  );

  Widget _built(BuildContext context) {
    _sync();
    final list = widget.child;
    // Where a task opens as a pane, the list stands in the pane's frame
    // with none open too, so that a task opened or closed comes in and
    // goes beside it (the developer's, 17 Nov 2026). Moving to a dialog,
    // the pane goes at once, what was typed taken along.
    final roomy = _formOf(context) == _Form.pane;
    return _TaskPaneScope(
      controller: this,
      child: roomy
          ? BackButtonListener(
              onBackButtonPressed: _paneBack,
              child: SidePane(
                kind: SidePaneKind.task,
                widths: PersonScope.of<MyrmexPerson>(context).paneWidths,
                fallback: TaskPane.width,
                main: list,
                pane: switch (id) {
                  final id? => Material(
                    color: Theme.of(context).colorScheme.surfaceContainerLow,
                    // Another task opened is another state: what was typed
                    // into the last is kept as it goes.
                    child: _TaskSheet(key: ValueKey(id), id: id, inPane: true),
                  ),
                  null => null,
                },
              ),
            )
          : list,
    );
  }
}

class const _TaskPaneScope({
  required final TaskPaneController controller,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_TaskPaneScope oldWidget) =>
      controller != oldWidget.controller;
}

class const _TaskSheet({
  required final String id,
  final bool inPane = false,

  /// Opens another task in the sheet's place; in the pane, the pane does.
  final ValueChanged<String>? onOpen,

  /// Shows the task under its new ID, moved across spaces; in the pane,
  /// the pane does.
  final ValueChanged<String>? onFollow,
  super.key,
}) extends StatefulWidget {
  @override
  State<_TaskSheet> createState() => _TaskSheetState();
}

class _TaskSheetState() extends State<_TaskSheet> {
  /// The title, what it says highlighted as quick add's (the developer's
  /// review, 10 Nov 2026).
  final _title = TitleController();

  /// What the title says, read as it changes: [dispose] can't read it any
  /// more.
  ParsedTask? _parsed;
  late final TaskRepository _tasks;
  late final LabelRepository _labels;

  /// Both read in [initState], as [dispose] can't look them up any more.
  late final MyrmexCubit _myrmex;

  @override
  void initState() {
    super.initState();
    _myrmex = context.read<MyrmexCubit>();
    final person = PersonScope.of<MyrmexPerson>(context);
    _tasks = person.tasks;
    _labels = person.labels;
    final content = _myrmex.state.taskOf(widget.id)?.content;
    _pane = TaskPane.maybeOf(context);
    _title
      // What was typed as the sheet was in another form (D41).
      ..text = _pane?.drafts[widget.id] ?? content?.title ?? ''
      ..addListener(_retitled);
  }

  /// The pane above, keeping what was typed as the sheet changes form.
  TaskPaneController? _pane;

  void _retitled() {
    // Kept for the sheet taking this one's place in another form (D41),
    // which builds before this one goes.
    _pane?.drafts[widget.id] = _title.text;
    setState(_parse);
  }

  /// Reads the title, its tokens highlighted; none as long as it is the
  /// task's title as stored, which may hold words once kept as text.
  void _parse() {
    if (_title.text.trim() == _content?.title) {
      _parsed = null;
      _title.tokens = const [];
    } else {
      final parsed = parseTitle(
        context,
        _myrmex.state,
        _title.text,
        kept: _title.kept,
      );
      _parsed = parsed;
      _title.tokens = parsed.tokens;
    }
    _title.tokensText = _title.text;
  }

  @override
  void dispose() {
    // What was typed is kept as the sheet closes; saved, it is no draft.
    if (_pane case final pane? when pane.drafts[widget.id] == _title.text) {
      pane.drafts.remove(widget.id);
    }
    unawaited(_saveText());
    _title
      ..removeListener(_retitled)
      ..dispose();
    super.dispose();
  }

  TaskContent? get _content => _myrmex.state.taskOf(widget.id)?.content;

  /// Where the task happens (D32): each place with its own ⋮, then a way to
  /// add one; several are alternatives.
  /// Its places; a Viewer of its project (ADR 0052, D12) chooses alone
  /// whether and how each reminds them, which is their own (D5, D10).
  Widget _where(
    BuildContext context,
    TaskContent content, {
    required bool viewOnly,
  }) {
    final l10n = AppLocalizations.of(context);
    final myrmex = PersonScope.of<MyrmexPerson>(context);
    final several = content.locations.length > 1;
    Future<void> remind(TaskLocation at, LocationTrigger trigger) async {
      await _change(
        (c) => c.copyWith(
          locations: [
            for (final other in c.locations)
              if (other.key == at.key) other.reminding(trigger) else other,
          ],
        ),
      );
      if (trigger != LocationTrigger.none && context.mounted) {
        await askLocationAccess(context, myrmex.locationAccess);
      }
    }

    String remindText(LocationTrigger trigger) => switch (trigger) {
      LocationTrigger.none => l10n.locationRemindNone,
      LocationTrigger.arrive => l10n.locationRemindArrive,
      LocationTrigger.leave => l10n.locationRemindLeave,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final at in content.locations)
          ListTile(
            leading: const Icon(LucideIcons.mapPin),
            title: Text(at.name),
            subtitle: Text(
              [
                if (at.address.isNotEmpty) at.address,
                remindText(at.trigger),
              ].join(' · '),
            ),
            trailing: PopupMenuButton<Future<void> Function()>(
              tooltip: l10n.locationTitle,
              icon: const Icon(LucideIcons.ellipsisVertical),
              onSelected: (action) => unawaited(action()),
              itemBuilder: (context) => [
                if (myrmex.locationAccess.available)
                  for (final trigger in LocationTrigger.values)
                    if (trigger != at.trigger)
                      PopupMenuItem(
                        value: () => remind(at, trigger),
                        child: MenuEntry(
                          switch (trigger) {
                            LocationTrigger.none => LucideIcons.bellOff,
                            _ => LucideIcons.bell,
                          },
                          remindText(trigger),
                        ),
                      ),
                if (!viewOnly)
                  PopupMenuItem(
                    value: () => _change(
                      (c) => c.copyWith(
                        locations: [
                          for (final other in c.locations)
                            if (other.key != at.key) other,
                        ],
                      ),
                    ),
                    child: MenuEntry(LucideIcons.trash2, l10n.locationRemove),
                  ),
              ],
            ),
          ),
        if (!viewOnly)
          ListTile(
            leading: Icon(
              content.locations.isEmpty ? LucideIcons.mapPin : LucideIcons.plus,
            ),
            title: Text(l10n.locationAdd),
            subtitle: several ? Text(l10n.locationAnyOf) : null,
            onTap: () async {
              final added = await showLocationPicker(context);
              if (added != null) {
                await _change(
                  (c) =>
                      c.copyWith(locations: withLocation(c.locations, added)),
                );
              }
            },
          ),
      ],
    );
  }

  /// The weather the task needs (D40) and what its forecast says of it: a
  /// mark and what it misses where it doesn't fit.
  Widget _weather(
    BuildContext context,
    TaskContent content, {
    required bool viewOnly,
  }) {
    final l10n = AppLocalizations.of(context);
    final needs = content.weather;
    final missed = weatherMisses(context, content);
    final misfit = missed != null && missed.isNotEmpty;
    final error = Theme.of(context).colorScheme.error;
    return ListTile(
      leading: Icon(
        misfit ? LucideIcons.cloudAlert : LucideIcons.cloudSun,
        color: misfit ? error : null,
      ),
      title: Text(
        needs == null ? l10n.weatherTitle : weatherNeedsText(context, needs),
      ),
      subtitle: switch (missed) {
        null => null,
        final missed when missed.isEmpty => Text(l10n.weatherFits),
        final missed => Text(
          weatherMissesText(context, missed),
          style: TextStyle(color: error),
        ),
      },
      trailing: needs == null
          ? null
          : IconButton(
              tooltip: l10n.clear,
              icon: const Icon(LucideIcons.x),
              onPressed: viewOnly
                  ? null
                  : () => _change((c) => c.copyWith(weather: () => null)),
            ),
      onTap: viewOnly ? null : () => _pickWeather(context, needs),
    );
  }

  /// Asks what weather the task needs, starting from [needs].
  Future<void> _pickWeather(BuildContext context, WeatherNeeds? needs) async {
    final picked = await pickWeatherNeeds(context, needs);
    if (picked != null) {
      await _change(
        (c) => c.copyWith(weather: () => picked.isEmpty ? null : picked),
      );
    }
  }

  Future<void> _assign(String? member) async {
    try {
      await _tasks.assign([widget.id], member);
    } on KeysMissing {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).keysMissing)),
        );
      }
    } on ViewOnly {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).projectViewOnly)),
        );
      }
    }
  }

  Future<void> _change(TaskContent Function(TaskContent content) change) async {
    final content = _content;
    if (content == null) {
      return;
    }
    try {
      await _tasks.update(widget.id, change(content));
    } on KeysMissing {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).keysMissing)),
        );
      }
    } on ViewOnly {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).projectViewOnly)),
        );
      }
    }
  }

  /// Saves the title, setting what its words say as quick add does (the
  /// developer's review, 10 Nov 2026): the date with its recurrence, the
  /// priority, the deadline, labels, reminders and places added, and the
  /// project the task moves to.
  Future<void> _saveText() async {
    final content = _content;
    final parsed = _parsed;
    final title = (parsed?.title ?? _title.text).trim();
    if (content == null || title.isEmpty) {
      return;
    }
    if (parsed == null || parsed.tokens.isEmpty) {
      if (title != content.title) {
        await _write(content.copyWith(title: title));
      }
      return;
    }
    final state = _myrmex.state;
    final made = <String>[
      for (final (index, name) in parsed.newLabels.indexed)
        await _labels.add(
          LabelContent(name: name, position: _lastLabel(state) + 1 + index),
        ),
    ];
    final recent = {for (final place in recentsOf(state)) place.key: place};
    await _write(
      content.copyWith(
        title: title,
        date: () => parsed.date ?? content.date,
        priority: parsed.priority ?? content.priority,
        deadline: () => parsed.deadline ?? content.deadline,
        labelIds: {
          ...content.labelIds,
          ...parsed.labelIds,
          ...made,
        }.toList(),
        reminders: {...content.reminders, ...parsed.reminders}.toList(),
        reminderTimes: [...content.reminderTimes, ...parsed.reminderTimes],
        locations: [
          ...content.locations,
          for (final id in parsed.locationIds)
            if (recent[id] case final place?
                when !content.locations.any((other) => other.key == id))
              place,
        ],
      ),
    );
    if (parsed.projectId case final projectId?
        when projectId != content.projectId) {
      await _move(projectId);
    }
    if (mounted) {
      _title
        ..kept = const []
        ..text = title;
    }
  }

  /// Line breaks, pasted, as spaces: the title is one line, wrapped.
  static final _oneLine = TextInputFormatter.withFunction(
    (old, next) => next.text.contains('\n')
        ? next.copyWith(text: next.text.replaceAll('\n', ' '))
        : next,
  );

  static double _lastLabel(MyrmexState state) => state.labels.fold<double>(
    0,
    (position, label) => switch (label.content?.position) {
      final at? when at > position => at,
      _ => position,
    },
  );

  Future<void> _write(TaskContent content) async {
    try {
      await _tasks.update(widget.id, content);
    } on KeysMissing {
      // Nothing is written on a device without the keys.
    }
  }

  Future<void> _saveDescription(RichContent description) async {
    final content = _content;
    if (content == null) {
      return;
    }
    try {
      await _tasks.update(
        widget.id,
        content.copyWith(description: description),
      );
    } on KeysMissing {
      // Nothing is written on a device without the keys.
    }
  }

  /// Moves the task, with its sub-tasks, to the project [projectId].
  Future<void> _move(String projectId) async {
    try {
      await _tasks.move([widget.id], projectId);
      // Into or out of a shared project, it is a copy under a new ID now
      // (ADR 0052, D18), which the sheet follows.
      final now = _tasks.idNow(widget.id);
      if (now != widget.id && mounted) {
        if (widget.inPane) {
          TaskPane.maybeOf(context)?.follow(now);
        } else {
          widget.onFollow?.call(now);
        }
      }
    } on KeysMissing {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).keysMissing)),
        );
      }
    } on ViewOnly {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).projectViewOnly)),
        );
      }
    } on AttachmentFileMissing {
      // Into or out of a shared project, its files go along (D18).
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).taskMoveFileMissing),
          ),
        );
      }
    }
  }

  /// Opens the task [id] in this one's place.
  void _open(BuildContext context, String id) {
    if (widget.inPane) {
      TaskPane.maybeOf(context)?.open(id, within: true);
    } else {
      widget.onOpen?.call(id);
    }
  }

  /// What closes it: the pane's close, or the sheet's route.
  VoidCallback _closer(BuildContext context) {
    if (widget.inPane) {
      final pane = TaskPane.maybeOf(context);
      return () => pane?.close();
    }
    final sheet = Navigator.of(context);
    return sheet.pop;
  }

  /// Its frame: the sheet's, or the pane's, its [heading] (else its
  /// title) and [action] on top and the rest scrolling below. With an
  /// action, the action's menu closes it, not a close button of its own.
  Widget _frame(
    BuildContext context, {
    required String title,
    required Widget body,
    Widget? heading,
    Widget? action,
    Widget? footer,
  }) {
    if (_SheetScroll.maybeOf(context) case final scroll? when !widget.inPane) {
      final scheme = Theme.of(context).colorScheme;
      return ScaffoldMessenger(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          bottomNavigationBar: footer,
          body: ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
            children: [
              Center(
                key: taskSheetHandleKey,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  width: 32,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child:
                        heading ??
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                  ),
                  ?action,
                ],
              ),
              const SizedBox(height: 8),
              body,
            ],
          ),
        ),
      );
    }
    if (!widget.inPane) {
      return SheetScaffold(
        title: title,
        heading: heading,
        closeButton: action == null,
        hasSnackBars: true,
        action: action,
        body: body,
        footer: footer,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(
            children: [
              Expanded(
                child:
                    heading ??
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
              ),
              ?action,
              // Beside the menu in the pane, so closing it is a click (the
              // developer's review, 9 Nov 2026).
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                icon: const Icon(LucideIcons.x),
                onPressed: _closer(context),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: body,
          ),
        ),
        ?footer,
      ],
    );
  }

  /// The task's menu (the developer's, 1 Nov, in place of the close
  /// button, which the pane shows beside it since 9 Nov): when it was
  /// added, Duplicate, hiding or showing its done sub-tasks, and deleting
  /// it, which asks first.
  Widget _menu(BuildContext context, OpenTask task, List<OpenTask> subTasks) {
    final l10n = AppLocalizations.of(context);
    final content = task.content;
    final added = addedAt(task.id);
    final material = MaterialLocalizations.of(context);
    return PopupMenuButton<Future<void> Function()>(
      tooltip: l10n.taskMore,
      icon: const Icon(LucideIcons.ellipsisVertical),
      onSelected: (action) => unawaited(action()),
      itemBuilder: (context) => [
        if (added != null) ...[
          PopupMenuItem(
            enabled: false,
            child: Text(
              l10n.taskAddedOn(
                '${material.formatMediumDate(added)} · '
                '${material.formatTimeOfDay(
                  TimeOfDay.fromDateTime(added),
                  alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
                )}',
              ),
            ),
          ),
          const PopupMenuDivider(),
        ],
        PopupMenuItem(
          value: () async {
            final messenger = ScaffoldMessenger.of(context);
            try {
              await _tasks.duplicate(task.id);
              messenger.showSnackBar(
                SnackBar(content: Text(l10n.taskDuplicated)),
              );
            } on KeysMissing {
              messenger.showSnackBar(
                SnackBar(content: Text(l10n.keysMissing)),
              );
            }
          },
          child: MenuEntry(LucideIcons.copyPlus, l10n.taskDuplicate),
        ),
        if (subTasks.any((sub) => sub.content.completed) ||
            content.hideDoneSubTasks)
          PopupMenuItem(
            value: () => _change(
              (c) => c.copyWith(hideDoneSubTasks: !c.hideDoneSubTasks),
            ),
            child: MenuEntry(
              content.hideDoneSubTasks
                  ? LucideIcons.circleCheck
                  : LucideIcons.eyeOff,
              content.hideDoneSubTasks
                  ? l10n.subTasksShowDone
                  : l10n.subTasksHideDone,
            ),
          ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: () async {
            final close = _closer(context);
            if (await confirmDestructiveAction(
              context,
              title: l10n.taskDeleteTitle,
              message: subTasks.isEmpty
                  ? l10n.taskDeleteMessage(content.title)
                  : l10n.taskDeleteWithSubTasks(
                      content.title,
                      subTasks.length,
                    ),
              confirmLabel: l10n.taskDelete,
            )) {
              await _tasks.delete(task.id);
              close();
            }
          },
          child: MenuEntry(
            LucideIcons.trash2,
            l10n.taskDelete,
            destructive: true,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final task = state.taskOf(widget.id);
    if (task == null) {
      // Deleted here or on another device.
      return _frame(context, title: l10n.taskTitle, body: Text(l10n.taskGone));
    }
    final content = task.content;
    _title
      ..highlight = theme.colorScheme.primaryContainer
      ..onHighlight = theme.colorScheme.onPrimaryContainer;
    final today = Day.of(clock.now());
    final project = state.projectOf(content.projectId);
    // A Viewer of its project changes nothing (ADR 0052, D12): what writes
    // is greyed or gone.
    final viewOnly = project?.viewOnly ?? false;
    T? editable<T>(T action) => viewOnly ? null : action;
    final subTasks = subTasksOf(state.tasks, task.id);
    final shownSubTasks = [
      for (final sub in subTasks)
        if (!(content.hideDoneSubTasks && sub.content.completed)) sub,
    ];
    final labels = {
      for (final label in state.labels) label.id: label.content!.name,
    };
    final muted = theme.colorScheme.onSurfaceVariant;
    Widget clear(VoidCallback onPressed) => IconButton(
      tooltip: l10n.clear,
      icon: const Icon(LucideIcons.x),
      onPressed: onPressed,
    );
    return _frame(
      context,
      title: switch (project) {
        final project? when !project.inbox => project.content!.name,
        _ => l10n.shellTabInbox,
      },
      heading: _TaskPath(
        task: task,
        onOpen: (id) => _open(context, id),
        onProject: (project) {
          final router = GoRouter.of(context);
          if (!widget.inPane) {
            _closer(context)();
          }
          router.go(
            project.inbox ? MyrmexPaths.inbox : MyrmexPaths.project(project.id),
          );
        },
      ),
      action: _menu(context, task, subTasks),
      footer: viewOnly ? null : AddCommentBar(taskId: task.id),
      // Its parts in rounded boxes, as Todoist's (the developer's review,
      // 3 Nov 2026): the title, the description, the date, the reminders,
      // then the priority, labels, deadline and project as chips, and the
      // sub-tasks with one more to add.
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (viewOnly)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: ViewOnlyNote(text: l10n.projectViewOnly),
            ),
          _Box(
            child: Row(
              children: [
                TaskCheck(task: task),
                Expanded(
                  child: TextField(
                    key: taskTitleFieldKey,
                    controller: _title,
                    readOnly: viewOnly,
                    style: theme.textTheme.titleLarge,
                    // Wrapping, as Todoist's (the developer's review, 10 Nov
                    // 2026); Enter still saves, a line break pasted a space.
                    maxLines: null,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [_title.backspaceKeeps, _oneLine],
                    onTap: _title.keepTapped,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      hintText: l10n.taskTitleHint,
                    ),
                    onSubmitted: (_) => _saveText(),
                    onTapOutside: (_) => unawaited(_saveText()),
                  ),
                ),
              ],
            ),
          ),
          // The icon stays by the first line however long the
          // description grows (the developer's, 1 Nov); the files attached
          // in a row below it, the paperclip beside it (Halkyon's ADR 0043,
          // D8).
          _Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(12, 12, 12, 0),
                      child: Icon(LucideIcons.text),
                    ),
                    Expanded(
                      child: NoteField(
                        note: content.description,
                        hint: l10n.taskDescriptionHint,
                        title: l10n.taskDescription,
                        onChanged: editable(
                          (note) => unawaited(_saveDescription(note)),
                        ),
                      ),
                    ),
                    // Level with the icon, 12 + 24 + 12 high, whatever the
                    // window's density makes of the button (the
                    // developer's, 17 Nov 2026: 4 dp higher on the desktop).
                    if (!viewOnly)
                      SizedBox(
                        height: 48,
                        child: Center(
                          child: TaskAttachButton(taskId: task.id),
                        ),
                      ),
                  ],
                ),
                TaskAttachments(taskId: task.id),
              ],
            ),
          ),
          _Box(
            child: ListTile(
              leading: Icon(
                LucideIcons.calendar,
                color: switch (content.date) {
                  final date? => dateColor(context, date.day, today),
                  null => null,
                },
              ),
              title: Text(switch (content.date) {
                final date? => dateText(context, date, today),
                null => l10n.dateNoneYet,
              }),
              subtitle: switch (content.date) {
                TaskDate(:final day, repeat: final repeat?) => Text(
                  repeatText(context, repeat, day),
                ),
                _ => null,
              },
              trailing: content.date == null || viewOnly
                  ? null
                  : clear(() => _change((c) => c.copyWith(date: () => null))),
              onTap: viewOnly
                  ? null
                  : () async {
                      // The days the weather fits, where it needs any (D40).
                      final forecast = forecastOfTask(
                        context,
                        content,
                        listen: false,
                      );
                      final needs = content.weather;
                      if (await pickTaskDate(
                            context,
                            current: content.date,
                            fitting: needs == null || forecast == null
                                ? null
                                : fittingDays(
                                    needs,
                                    content.date,
                                    forecast,
                                    today,
                                  ),
                          )
                          case (:final date)) {
                        await _change((c) => c.copyWith(date: () => date));
                      }
                    },
            ),
          ),
          _Box(
            child: ListTile(
              leading: const Icon(LucideIcons.bell),
              title: Text(remindersText(context, content, today)),
              // The person's own, a Viewer's too (ADR 0052, D10).
              onTap: () => _pickReminders(context, content),
            ),
          ),
          if (!viewOnly || content.locations.isNotEmpty)
            _Box(child: _where(context, content, viewOnly: viewOnly)),
          // Once it needs weather (D40); until then a chip below.
          if (content.weather != null)
            _Box(child: _weather(context, content, viewOnly: viewOnly)),
          _Box(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(12),
              child: Row(
                spacing: 8,
                children: [
                  ActionChip(
                    avatar: Icon(
                      LucideIcons.flag,
                      color: priorityColor(context, content.priority),
                    ),
                    label: Text(
                      content.priority == Priority.none
                          ? l10n.priorityTitle
                          : priorityText(l10n, content.priority),
                    ),
                    onPressed: viewOnly
                        ? null
                        : () async {
                            if (await pickPriority(context, content.priority)
                                case final priority?) {
                              await _change(
                                (c) => c.copyWith(priority: priority),
                              );
                            }
                          },
                  ),
                  ActionChip(
                    avatar: const Icon(LucideIcons.tag),
                    label: Text(
                      content.labelIds.isEmpty
                          ? l10n.labelsTitle
                          : [
                              for (final id in content.labelIds) ?labels[id],
                            ].join(', '),
                    ),
                    // Each member's own, a Viewer's too (D5).
                    onPressed: () async {
                      if (await pickLabels(context, content.labelIds)
                          case final chosen?) {
                        await _change(
                          (c) => c.copyWith(labelIds: chosen),
                        );
                      }
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(LucideIcons.target),
                    label: Text(switch (content.deadline) {
                      final day? => l10n.deadlineOn(
                        dayText(context, day, today),
                      ),
                      null => l10n.deadlineTitle,
                    }),
                    onPressed: viewOnly
                        ? null
                        : () async {
                            if (await pickDeadline(
                                  context,
                                  current: content.deadline,
                                )
                                case (:final day)) {
                              await _change(
                                (c) => c.copyWith(deadline: () => day),
                              );
                            }
                          },
                  ),
                  // Whom it is assigned to, in a shared project (ADR 0052,
                  // D7): a Viewer sees it, assigns nobody.
                  if (project?.isShared ?? false)
                    ActionChip(
                      key: assignChipKey,
                      avatar: switch (assigneeOf(context, project, content)) {
                        final face? => MemberFace(face: face, size: 18),
                        null => const Icon(LucideIcons.userPlus),
                      },
                      label: Text(switch (assigneeOf(
                        context,
                        project,
                        content,
                      )) {
                        final face? => memberNameOf(face),
                        null => l10n.taskAssign,
                      }),
                      onPressed: viewOnly
                          ? null
                          : () async {
                              if (await pickAssignee(
                                    context,
                                    assignableIn(context, project),
                                    content.assigneeId,
                                  )
                                  case (:final member)) {
                                await _assign(member);
                              }
                            },
                    ),
                  // The weather it needs (D40): a row of its own once set.
                  if (content.weather == null && !viewOnly)
                    ActionChip(
                      avatar: const Icon(LucideIcons.cloudSun),
                      label: Text(l10n.weatherTitle),
                      onPressed: () => _pickWeather(context, null),
                    ),
                  if (content.parentId == null)
                    ActionChip(
                      avatar: Icon(
                        projectIconOf(project),
                      ),
                      label: Text(switch (project) {
                        final project? when !project.inbox =>
                          project.content!.name,
                        _ => l10n.shellTabInbox,
                      }),
                      onPressed: viewOnly
                          ? null
                          : () async {
                              if (await pickProject(context, content.projectId)
                                  case final id? when id != content.projectId) {
                                await _move(id);
                              }
                            },
                    ),
                ],
              ),
            ),
          ),
          _Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (subTasks.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text(
                      l10n.subTasksDone(
                        subTasks.where((t) => t.content.completed).length,
                        subTasks.length,
                      ),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: muted,
                      ),
                    ),
                  ),
                  for (final (index, sub) in shownSubTasks.indexed)
                    _placedSubTask(
                      task,
                      shownSubTasks,
                      index,
                      TaskTile(
                        task: sub,
                        selectable: false,
                        onOpen: (id) => _open(context, id),
                      ),
                    ),
                ],
                if (!viewOnly)
                  TextButton.icon(
                    icon: const Icon(LucideIcons.plus),
                    label: Text(l10n.subTaskAdd),
                    onPressed: () => showQuickAdd(
                      context,
                      projectId: content.projectId,
                      sectionId: content.sectionId,
                      parentId: task.id,
                    ),
                  ),
              ],
            ),
          ),
          CommentsPreview(taskId: task.id),
        ],
      ),
    );
  }

  /// The [index]th of [task]'s [subTasks] shown, as [child], held to be
  /// dragged to another place among them and taking a drop above or below
  /// it, staying [task]'s sub-task (the developer's review, 10 Nov 2026).
  static Widget _placedSubTask(
    OpenTask task,
    List<OpenTask> subTasks,
    int index,
    Widget child,
  ) {
    final sub = subTasks[index];
    final sectionId = sub.content.sectionId;
    return TaskDropTarget(
      key: ValueKey('drop-${sub.id}'),
      projectId: sub.content.projectId,
      excluded: sub.id,
      above: DropSpot(
        sectionId: sectionId,
        parentId: task.id,
        after: index > 0 ? subTasks[index - 1].content.position : null,
        before: sub.content.position,
      ),
      below: DropSpot(
        sectionId: sectionId,
        parentId: task.id,
        after: sub.content.position,
        before: index + 1 < subTasks.length
            ? subTasks[index + 1].content.position
            : null,
      ),
      child: DraggableTask(task: sub, child: child),
    );
  }

  /// Asks for the task's reminders and writes them, asking first to
  /// remind where nothing was to be reminded of before.
  Future<void> _pickReminders(BuildContext context, TaskContent content) async {
    final l10n = AppLocalizations.of(context);
    final timed = content.date?.time != null;
    final chosen = await pickReminders(
      context,
      before: content.reminders,
      at: content.reminderTimes,
      timed: timed,
      day: content.date?.day,
    );
    if (chosen == null || !context.mounted) {
      return;
    }
    // Asked once there is something to remind of, not before.
    final had =
        (timed && content.reminders.isNotEmpty) ||
        content.reminderTimes.isNotEmpty;
    if (!had && (chosen.before.isNotEmpty || chosen.at.isNotEmpty)) {
      // Through the device's ask (D31), so that the plan's doesn't follow.
      final notifications = PersonScope.of<MyrmexPerson>(context).notifications;
      final messenger = ScaffoldMessenger.of(context);
      if (!await notifications.ask()) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.remindersNotAllowed)),
        );
      }
    }
    await _change(
      (c) => c.copyWith(reminders: chosen.before, reminderTimes: chosen.at),
    );
  }
}

/// One part of a task's sheet in its rounded box (the developer's review,
/// 3 Nov 2026, as Todoist's).
class const _Box({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: child,
    ),
  );
}

/// The key of the path atop a task's sheet, for tests to find it by.
const taskPathKey = ValueKey('task-path');

/// Where [task] is (the developer's, 1 Nov, as Learn's path through a
/// studyset): its project, named while it is a task of its own and an icon
/// once tasks are above it, then each task above it, the nearest last; a
/// tap on the project goes to its list ([onProject]), on a task opens it
/// in the sheet's place ([onOpen]).
class const _TaskPath({
  required final OpenTask task,
  required final ValueChanged<String> onOpen,
  required final ValueChanged<StoredProject> onProject,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final above = <OpenTask>[];
    final seen = {task.id};
    var parent = task.content.parentId;
    while (parent != null && seen.add(parent)) {
      final next = state.taskOf(parent);
      if (next == null) {
        break;
      }
      above.insert(0, next);
      parent = next.content.parentId;
    }
    final project = state.projectOf(task.content.projectId);
    final style = theme.textTheme.titleSmall;
    final muted = theme.colorScheme.onSurfaceVariant;
    Widget step({required Widget child, required VoidCallback onTap}) =>
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: child,
          ),
        );
    const chevron = Icon(LucideIcons.chevronRight, size: 16);
    return Semantics(
      key: taskPathKey,
      label: l10n.taskPath,
      container: true,
      child: Row(
        children: [
          if (project != null)
            step(
              onTap: () => onProject(project),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    projectIconOf(project),
                    size: 18,
                    color: switch (state.colorOf(project.id)) {
                      final color? => paletteText(context, color),
                      null => muted,
                    },
                  ),
                  if (above.isEmpty) ...[
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        project.inbox
                            ? l10n.shellTabInbox
                            : project.content!.name,
                        style: style,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          for (final step_ in above) ...[
            chevron,
            Flexible(
              child: step(
                onTap: () => onOpen(step_.id),
                child: Text(
                  step_.content.title,
                  style: style,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
