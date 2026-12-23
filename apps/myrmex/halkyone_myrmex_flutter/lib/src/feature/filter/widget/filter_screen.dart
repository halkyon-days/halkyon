import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_paths.dart';
import 'package:halkyone_myrmex_flutter/src/core/widget/menu_entry.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/bloc/calendar_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/widget/event_tile.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/model/filter_events.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/model/filter_query.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/model/saved_filter.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/widget/filter_editor.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/model/label.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_dialogs.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/quick_add_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_drag.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_refresh.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_tile.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/day_agenda.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/tab_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What filters need of [state] to answer, today being as the device says;
/// who is who in shared projects from [faces], the members the device
/// keeps (ADR 0052, D9).
FilterWorld filterWorldOf(MyrmexState state, {SpaceFaces? faces}) {
  final shared = {
    for (final project in state.projects)
      if (project.sharedIn case final space?)
        project.id: faces?.of(space) ?? const <SpaceFace>[],
  };
  return FilterWorld(
    today: Day.of(DateTime.now()),
    membership: {
      for (final MapEntry(key: id, value: faces) in shared.entries)
        if (faces.where((face) => face.you).firstOrNull case final me?)
          id: me.member,
    },
    members: {
      for (final MapEntry(key: id, value: faces) in shared.entries)
        id: {
          for (final face in faces)
            face.member: (handle: face.handle, name: face.name),
        },
    },
    projects: {
      for (final project in state.projects)
        if (project.content case final content?)
          project.id: (name: content.name, parentId: content.parentId),
    },
    sections: {
      for (final section in state.sections) section.id: section.content!.name,
    },
    labels: {
      for (final label in state.labels) label.id: label.content!.name,
    },
  );
}

/// The tasks of a filter or a label, each saying its project; [nothing]
/// where there are none, with [description] above them.
class const _TaskList({
  required final List<OpenTask> tasks,
  required final String nothing,
  final RichContent? description,

  /// The calendars' events a filter takes, each on its day (D39), above
  /// the tasks.
  final List<(FeedEvent, Day)> events = const [],
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return TaskRefresh(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              12,
              8,
              12,
              96 + FlushNavigationBar.coverOf(context),
            ),
            children: [
              if (description case final description? when !description.isBlank)
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                  child: RichContentView(content: description),
                ),
              ...taskGroup([
                for (final (event, day) in events)
                  (position) =>
                      EventTile(entry: event, day: day, position: position),
              ]),
              if (events.isNotEmpty) const SizedBox(height: 8),
              if (tasks.isEmpty && events.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    nothing,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted),
                  ),
                ),
              for (final task in tasks) TaskTile(task: task, showProject: true),
            ],
          ),
        ),
      ),
    );
  }
}

/// The tasks a filter finds (ADR 0033, D35), with a menu to edit it, favour
/// it or delete it.
class const FilterScreen({required final String filterId, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final stored = state.filters
        .where((filter) => filter.id == filterId)
        .firstOrNull;
    final content = stored?.content;
    if (content == null) {
      return TabScreen(title: l10n.filtersTitle, body: const SizedBox.shrink());
    }
    final myrmex = PersonScope.of<MyrmexPerson>(context);
    final world = filterWorldOf(
      state,
      faces: PersonScope.of<MyrmexPerson>(context).spaceFaces,
    );
    final parsed = FilterQuery.parse(content.query);
    final tasks = switch (parsed) {
      FilterRead(:final query) => tasksOfFilter(query, state.tasks, world),
      FilterUnread() => const <OpenTask>[],
    };
    // The calendars' events of the next four weeks its days take (D39).
    final events = switch (parsed) {
      FilterRead(:final query) => eventsOfFilter(
        query,
        eventsFrom(context, world.today, upcomingDays),
        world.today,
        world,
      ),
      FilterUnread() => const <(FeedEvent, Day)>[],
    };
    return TabScreen(
      title: content.name,
      actions: [
        PopupMenuButton<VoidCallback>(
          tooltip: l10n.filterMenu,
          onSelected: (action) => action(),
          itemBuilder: (context) => [
            PopupMenuItem(
              value: () async {
                final edited = await editFilter(
                  context,
                  tasks: state.tasks,
                  world: world,
                  current: content,
                );
                if (edited != null) {
                  await myrmex.filters.update(filterId, edited);
                }
              },
              child: MenuEntry(LucideIcons.pencil, l10n.filterEdit),
            ),
            PopupMenuItem(
              value: () => myrmex.filters.update(
                filterId,
                content.copyWith(favorite: !content.favorite),
              ),
              child: MenuEntry(
                LucideIcons.heart,
                content.favorite ? l10n.filterUnfavorite : l10n.filterFavorite,
              ),
            ),
            PopupMenuItem(
              value: () async {
                if (await confirmDestructiveAction(
                  context,
                  title: l10n.filterDeleteTitle,
                  message: content.name,
                  confirmLabel: l10n.filterDelete,
                )) {
                  await myrmex.filters.delete(filterId);
                  if (context.mounted) {
                    context.pop();
                  }
                }
              },
              child: MenuEntry(LucideIcons.trash2, l10n.filterDelete),
            ),
          ],
        ),
      ],
      floatingActionButton: AddTaskButton(
        onPressed: () => showQuickAdd(context),
      ),
      body: _TaskList(
        tasks: tasks,
        events: events,
        nothing: l10n.filterNothing,
        description: content.description,
      ),
    );
  }
}

/// A label's open tasks (D35), with a menu to edit it, favour it or delete
/// it.
class const LabelScreen({required final String labelId, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final LabelContent? content = state.labels
        .where((label) => label.id == labelId)
        .firstOrNull
        ?.content;
    if (content == null) {
      return TabScreen(title: l10n.labelsTitle, body: const SizedBox.shrink());
    }
    final myrmex = PersonScope.of<MyrmexPerson>(context);
    final tasks = [
      for (final task in state.tasks)
        if (!task.content.completed && task.content.labelIds.contains(labelId))
          task,
    ]..sort(byTime);
    return TabScreen(
      title: content.name,
      actions: [
        PopupMenuButton<VoidCallback>(
          tooltip: l10n.labelMenu,
          onSelected: (action) => action(),
          itemBuilder: (context) => [
            PopupMenuItem(
              value: () async {
                final edited = await editLabel(context, current: content);
                if (edited != null) {
                  await myrmex.labels.update(labelId, edited);
                }
              },
              child: MenuEntry(LucideIcons.pencil, l10n.labelEditEntry),
            ),
            PopupMenuItem(
              value: () => myrmex.labels.update(
                labelId,
                content.favoured(favorite: !content.favorite),
              ),
              child: MenuEntry(
                LucideIcons.heart,
                content.favorite ? l10n.filterUnfavorite : l10n.filterFavorite,
              ),
            ),
            PopupMenuItem(
              value: () async {
                if (await confirmDestructiveAction(
                  context,
                  title: l10n.labelDeleteTitle,
                  message: l10n.labelDeleteMessage(content.name),
                  confirmLabel: l10n.labelDelete,
                )) {
                  await myrmex.labels.delete(labelId);
                  if (context.mounted) {
                    context.pop();
                  }
                }
              },
              child: MenuEntry(LucideIcons.trash2, l10n.labelDelete),
            ),
          ],
        ),
      ],
      floatingActionButton: AddTaskButton(
        onPressed: () => showQuickAdd(context),
      ),
      body: _TaskList(tasks: tasks, nothing: l10n.labelNothing),
    );
  }
}

/// A filter as a row: its colour, its name, and opening it; [selected]
/// while its screen shows, outlined in the sidebar ([dense]).
Widget filterRow(
  BuildContext context,
  StoredFilter filter, {
  bool dense = false,
  bool selected = false,
}) => _namedRow(
  icon: Icon(
    LucideIcons.listFilter,
    color: switch (filter.content!.color) {
      final color? => paletteText(context, color),
      null => null,
    },
  ),
  name: filter.content!.name,
  dense: dense,
  selected: selected,
  onTap: () => context.go(MyrmexPaths.filter(filter.id)),
);

/// A label as a row: its colour, its name, and opening it; [selected]
/// while its screen shows, outlined in the sidebar ([dense]).
Widget labelRow(
  BuildContext context,
  StoredLabel label, {
  bool dense = false,
  bool selected = false,
}) => _namedRow(
  icon: Icon(
    LucideIcons.tag,
    color: switch (label.content!.color) {
      final color? => paletteText(context, color),
      null => null,
    },
  ),
  name: label.content!.name,
  dense: dense,
  selected: selected,
  onTap: () => context.go(MyrmexPaths.label(label.id)),
);

/// A filter's or a label's row: in the sidebar ([dense]) halkyone_ui's
/// [SidebarItem], the one open outlined as on the rail (the developer's,
/// 17 Nov 2026); elsewhere a `ListTile`.
Widget _namedRow({
  required Widget icon,
  required String name,
  required bool dense,
  required bool selected,
  required VoidCallback onTap,
}) => dense
    ? SidebarItem(
        icon: icon,
        title: Text(name),
        selected: selected,
        onTap: onTap,
      )
    : ListTile(
        selected: selected,
        leading: icon,
        title: Text(name),
        onTap: onTap,
      );
