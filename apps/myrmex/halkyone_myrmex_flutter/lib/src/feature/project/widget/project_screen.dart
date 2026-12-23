import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/core/widget/menu_entry.dart';
import 'package:halkyone_myrmex_flutter/src/feature/archive/widget/project_archive_actions.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/project_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_tree.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/display_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_editor.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_tasks.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/widget/share_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/widget/view_only_note.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_drag.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_refresh.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/tab_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The screen of the project [projectId] (the Inbox's too): its tasks, a
/// button to add one there, its Display (D17: its done tasks, grouping,
/// sorting, filters), and a menu to add a section and, but for the Inbox,
/// edit or delete the project.
class const ProjectScreenBody({
  required final String title,
  required final String? projectId,
  final List<PopupMenuEntry<VoidCallback>> Function(BuildContext context)? menu,

  /// What leads its actions: a shared project's members' faces.
  final Widget? lead,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // A Viewer of a shared project adds and changes nothing there (ADR
    // 0052, D12): told so above its tasks, the buttons that write gone.
    final viewOnly = context.select<MyrmexCubit, bool>(
      (cubit) => switch (projectId) {
        final id? => cubit.state.projectOf(id)?.viewOnly ?? false,
        null => false,
      },
    );
    return TabScreen(
      title: title,
      actions: [
        ?lead,
        if (projectId case final projectId?) ...[
          DisplayButton(target: projectDisplay(projectId)),
          PopupMenuButton<VoidCallback>(
            tooltip: l10n.projectMenu,
            onSelected: (action) => action(),
            itemBuilder: (context) => [
              if (!viewOnly) ...[
                PopupMenuItem(
                  value: () => addSection(context, projectId),
                  child: MenuEntry(LucideIcons.listPlus, l10n.sectionAdd),
                ),
                selectTasksEntry(context),
                ?deleteCompletedEntry(
                  context,
                  completedIn(
                    context.read<MyrmexCubit>().state.tasks,
                    projectId: projectId,
                  ),
                ),
              ],
              ...?menu?.call(context),
            ],
          ),
        ],
      ],
      floatingActionButton: switch (projectId) {
        _ when viewOnly => null,
        final id? => AddTaskButton(
          onPressed: () => showQuickAddIn(context, id),
        ),
        null => null,
      },
      body: Column(
        children: [
          if (viewOnly)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
              child: ViewOnlyNote(text: l10n.projectViewOnly),
            ),
          Expanded(
            child: switch (projectId) {
              final id? => TaskRefresh(child: ProjectTasks(projectId: id)),
              // No Inbox yet: made by the first device holding the
              // account's keys, or still on its way here.
              null
                  when context.select<MyrmexCubit, bool>(
                    (cubit) => cubit.state.loaded,
                  ) =>
                Center(
                  child: EmptyListMessage(
                    icon: LucideIcons.inbox,
                    title: l10n.inboxMissingTitle,
                    hint: l10n.inboxMissingHint,
                  ),
                ),
              null => const Center(child: AppLoadingIndicator()),
            },
          ),
        ],
      ),
    );
  }
}

/// A project of the person's own, from Browse (ADR 0033, D2): its tasks as
/// the Inbox's, and in its menu editing its name and colour and deleting it
/// with its sections and tasks, which asks first. A project gone (deleted
/// on another device) goes back.
class const ProjectScreen({required final String projectId, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final project = state.projectOf(projectId);
    if (project == null) {
      return TabScreen(
        title: '',
        body: Center(child: Text(state.loaded ? l10n.projectGone : '')),
      );
    }
    final content = project.content!;
    final myrmex = PersonScope.of<MyrmexPerson>(context);
    Future<void> share() =>
        showProjectShare(context, project: project, all: state.projects);
    // Washed in its own colour, as a studyset's screens in Learn (the
    // developer's review, 3 Nov 2026); without one, in Todo's.
    final body = ProjectScreenBody(
      title: project.inbox ? l10n.shellTabInbox : content.name,
      projectId: projectId,
      // Who it is shared with (ADR 0052, D14), opening its Share sheet.
      lead: switch (project.sharedIn) {
        final space? => MemberFaces(space: space, onTap: share),
        null => null,
      },
      menu: project.inbox
          ? null
          : (context) => [
              // Not by a Viewer, whose project it is to view (ADR 0052, D12).
              if (!project.viewOnly)
                PopupMenuItem(
                  value: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    if (await editProject(
                          context,
                          projects: state.projects,
                          id: projectId,
                          current: content,
                        )
                        case final edited?) {
                      try {
                        await myrmex.projects.update(projectId, edited);
                      } on ProjectMoveRefused catch (refused) {
                        // Into or out of a shared project (ADR 0052, D18).
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(switch (refused.reason) {
                              ProjectMoveRefusal.intoShared =>
                                l10n.projectMoveIntoShared,
                              ProjectMoveRefusal.outOfShared =>
                                l10n.projectMoveOutOfShared,
                            }),
                          ),
                        );
                      }
                    }
                  },
                  child: MenuEntry(LucideIcons.pencil, l10n.projectEdit),
                ),
              // Shared with people, or the people it is shared with (ADR
              // 0052, D14), where the instance shares.
              if (myrmex.sharesProjects)
                PopupMenuItem(
                  value: () => unawaited(share()),
                  child: MenuEntry(LucideIcons.userPlus, l10n.projectShare),
                ),
              // Written out as a .zip, a backup or a way to another
              // account (ADR 0052, D17).
              PopupMenuItem(
                value: () => unawaited(
                  exportProject(
                    context,
                    projectId: projectId,
                    name: content.name,
                  ),
                ),
                child: MenuEntry(LucideIcons.fileOutput, l10n.projectExport),
              ),
              // A shared project goes for everyone from its Share sheet,
              // by its Owner (ADR 0044, D2), not row by row from here.
              if (!project.isShared)
                PopupMenuItem(
                  value: () async {
                    final router = GoRouter.of(context);
                    if (await confirmDestructiveAction(
                      context,
                      title: l10n.projectDeleteTitle,
                      // Its sub-projects go with it, as Todoist's (D28),
                      // named here first.
                      message: switch ([
                        for (final node in projectTree(state.projects))
                          if (descendantsOf(
                            state.projects,
                            projectId,
                          ).contains(node.project.id))
                            node.project.content!.name,
                      ]) {
                        [] => l10n.projectDeleteMessage(content.name),
                        final names => l10n.projectDeleteWithSubProjects(
                          content.name,
                          names.join(', '),
                        ),
                      },
                      confirmLabel: l10n.projectDelete,
                    )) {
                      await myrmex.deleteProject(projectId);
                      router.pop();
                    }
                  },
                  child: MenuEntry(
                    LucideIcons.trash2,
                    l10n.projectDelete,
                    destructive: true,
                  ),
                ),
            ],
    );
    // Opened, a project newly shared with the person is new no longer
    // (Halkyon's ADR 0044, D40).
    final seen = MarksShareSeen(space: project.sharedIn, child: body);
    return switch (state.colorOf(projectId)) {
      final color? => ScreenColor(color: color.background, child: seen),
      null => seen,
    };
  }
}
