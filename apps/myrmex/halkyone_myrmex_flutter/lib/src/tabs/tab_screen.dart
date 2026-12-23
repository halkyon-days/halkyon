import 'dart:async';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/core/widget/menu_entry.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/search_screen.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_reveal.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_selection.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_writes.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A tab's screen (ADR 0033, D3): its [title] in a transparent app bar over
/// Todo's wash from the top ([TopGradient], in the strawberry the app's
/// [ScreenColor] gives), as Taygete's tabs wash in carrot and Learn's in
/// cobalt. While tasks are being chosen (D14), the app bar counts them and
/// the bar of what to do with them stands at the foot.
class const TabScreen({
  /// The tab's name, in the app bar.
  required final String title,

  /// A line under [title], such as how many tasks the tab holds (Today's,
  /// as Todoist's); hidden while tasks are being chosen.
  final String? subtitle,

  /// The tab's content.
  required final Widget body,

  /// The app bar's actions, after search.
  final List<Widget> actions = const [],

  /// The app bar's actions before search, the tab's own beside the ones
  /// every tab has (Today's and Upcoming's Plan, the developer's review, 7
  /// Nov 2026).
  final List<Widget> leadingActions = const [],

  /// The screen's button, above the navigation bar.
  final Widget? floatingActionButton,

  /// Whether its app bar carries search (D2), as every tab's does.
  final bool search = true,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selection = TaskSelectionScope.maybeOf(context);
    // Tasks being chosen (D14): their count in the title, an arrow ending
    // it, as back does, and the bar of what to do with them at the foot.
    final choosing = selection != null && selection.active;
    return PopScope(
      canPop: !choosing,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) {
          selection?.end();
        }
      },
      child: TopGradient(
        background: Theme.of(context).colorScheme.surface,
        // The add button stays where it is while the tasks scroll, their
        // lists ending with room for it (the developer's, 19 Dec 2026, as
        // Halkyon's; it slid away as they scrolled on down from 7 Nov).
        child: Scaffold(
          backgroundColor: Colors.transparent,
          // Quick add's bar and the keyboard float over the tasks, which
          // stay where they are (the developer's review, 7 Nov 2026: they
          // jumped up by the keyboard's height behind the bar); a field of
          // the screen's own is in a sheet or a screen of its own.
          resizeToAvoidBottomInset: false,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            systemOverlayStyle: TopGradient.overlayStyle(context),
            leading: choosing
                ? IconButton(
                    tooltip: l10n.selectionEnd,
                    icon: const Icon(LucideIcons.arrowLeft),
                    onPressed: selection.end,
                  )
                : null,
            title: switch (subtitle) {
              final subtitle? when !choosing => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              _ => Text(
                choosing ? l10n.selectionCount(selection.ids.length) : title,
              ),
            },
            actions: choosing
                ? const []
                : [
                    ...leadingActions,
                    if (search) const SearchButton(),
                    ...actions,
                    const SizedBox(width: 4),
                  ],
          ),
          // Room at the tasks' end for quick add's bar, and the task it
          // added brought into view (the developer's review, 10 Nov 2026).
          body: TaskRevealRoom(child: body),
          // On a phone the button stands over the fade above the
          // navigation bar, which the screen paints beneath it, the tasks
          // running on beneath both (the developer's review, 9 Nov 2026);
          // while tasks are chosen, the bar of what to do with them.
          extendBody: !choosing,
          bottomNavigationBar: choosing
              ? TaskSelectionBar(selection: selection)
              : const FrameFade(),
          floatingActionButtonLocation: FrameFade.buttonLocation(context),
          floatingActionButton: choosing ? null : floatingActionButton,
        ),
      ),
    );
  }
}

/// A list's ⋮ holding Select tasks (D14) and Delete completed tasks for
/// its [completed] ones, for a tab with no menu of its own; a menu of its
/// own adds [selectTasksEntry] and [deleteCompletedEntry].
class const SelectTasksMenu({
  final List<OpenTask> completed = const [],
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PopupMenuButton<VoidCallback>(
    tooltip: AppLocalizations.of(context).tasksMenu,
    icon: const Icon(LucideIcons.ellipsisVertical),
    onSelected: (action) => action(),
    itemBuilder: (context) => [
      selectTasksEntry(context),
      ?deleteCompletedEntry(context, completed),
    ],
  );
}

/// The menu entry deleting a list's [done] tasks (the developer's review,
/// 9 Nov 2026), none while there are none (20 Nov 2026, in place of a
/// greyed entry): they go from the list at once, and are deleted, with
/// their sub-tasks, once the snack bar's Undo has gone.
PopupMenuItem<VoidCallback>? deleteCompletedEntry(
  BuildContext context,
  List<OpenTask> done,
) => done.isEmpty
    ? null
    : PopupMenuItem(
        value: () => unawaited(_deleteCompleted(context, done)),
        child: MenuEntry(
          LucideIcons.trash2,
          AppLocalizations.of(context).tasksDeleteCompleted,
          destructive: true,
        ),
      );

Future<void> _deleteCompleted(BuildContext context, List<OpenTask> done) {
  final tasks = PersonScope.of<MyrmexPerson>(context).tasks;
  final ids = {for (final task in done) task.id};
  final undone = Completer<bool>();
  showUndoSnackBar(
    context,
    message: AppLocalizations.of(context).tasksCompletedDeleted(ids.length),
    onUndo: () => undone.complete(true),
    onKept: () => undone.complete(false),
  );
  return writeTasks(
    context,
    change: (all) {
      final gone = withSubTasks({...ids}, all);
      return [
        for (final task in all)
          if (!gone.contains(task.id)) task,
      ];
    },
    write: () async {
      if (!await undone.future) {
        await tasks.deleteAll(ids);
      }
    },
  );
}

/// The menu entry starting to choose tasks (D14).
PopupMenuItem<VoidCallback> selectTasksEntry(BuildContext context) {
  final selection = TaskSelectionScope.maybeOf(context);
  return PopupMenuItem(
    enabled: selection != null,
    value: () => selection?.start(),
    child: MenuEntry(
      LucideIcons.squareCheck,
      AppLocalizations.of(context).selectTasks,
    ),
  );
}
