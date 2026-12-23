import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_tasks.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/model/section.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/quick_add_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_drag.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_tile.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A column of a project's board: its heading, the section it shows (none:
/// the tasks in no section, or a group, D17), and its tasks in their order.
typedef BoardColumn = ({
  String title,
  StoredSection? section,
  String? sectionId,
  List<OpenTask> tasks,
});

/// A project's tasks as a board (ADR 0033, D17, as Todoist's): a column a
/// section, the tasks in none first, each task a card; on a phone one
/// column at a time, paged, the next peeking in and dots below saying
/// where; from a medium width on side by side, scrolled across. Where
/// [reorder], cards are dragged within and between columns, the board
/// scrolling at its edges; a column takes a card or the add button dropped
/// below its cards, last in it. Each column ends with Add task; after them,
/// where [addSection], a column adds a section.
class const ProjectBoard({
  required final String projectId,
  required final List<BoardColumn> columns,
  required final bool reorder,
  required final bool addSection,
  super.key,
}) extends StatefulWidget {
  /// The key of the dots below the paged columns.
  static const dotsKey = ValueKey('board-dots');

  @override
  State<ProjectBoard> createState() => _ProjectBoardState();
}

class _ProjectBoardState() extends State<ProjectBoard> {
  final _pages = PageController(viewportFraction: 0.88);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// Settles on the nearest column once a drag has scrolled the pages
  /// partway.
  void _snap() {
    if (!_pages.hasClients) {
      return;
    }
    if (_pages.page case final page? when (page - page.round()).abs() > 0.01) {
      _pages.animateToPage(
        page.round(),
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final count = widget.columns.length + (widget.addSection ? 1 : 0);
    Widget column(int index) => index < widget.columns.length
        ? _Column(
            projectId: widget.projectId,
            column: widget.columns[index],
            reorder: widget.reorder,
          )
        : Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: OutlinedButton.icon(
                icon: const Icon(LucideIcons.listPlus),
                label: Text(l10n.sectionAdd),
                onPressed: () => addSection(context, widget.projectId),
              ),
            ),
          );
    return LayoutBuilder(
      builder: (context, constraints) =>
          WindowSize.fromWidth(constraints.maxWidth).isAtLeastMedium
          ? _wide(count, column)
          : _paged(context, count, column),
    );
  }

  Widget _wide(int count, Widget Function(int index) column) =>
      ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: count,
        separatorBuilder: (context, index) => const SizedBox(width: 12),
        itemBuilder: (context, index) =>
            SizedBox(width: 320, child: column(index)),
      );

  Widget _paged(
    BuildContext context,
    int count,
    Widget Function(int index) column,
  ) {
    return Column(
      children: [
        Expanded(
          child: Listener(
            onPointerUp: (_) => _snap(),
            child: PageView.builder(
              controller: _pages,
              padEnds: false,
              itemCount: count,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(left: 12),
                child: column(index),
              ),
            ),
          ),
        ),
        ListenableBuilder(
          listenable: _pages,
          builder: (context, _) {
            final current = _pages.hasClients
                ? (_pages.page ?? 0).round()
                : _pages.initialPage;
            final scheme = Theme.of(context).colorScheme;
            return Padding(
              key: ProjectBoard.dotsKey,
              padding: EdgeInsets.only(
                top: 8,
                bottom: 8 + FlushNavigationBar.coverOf(context),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var index = 0; index < count; index++)
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: index == current
                            ? scheme.onSurface
                            : scheme.onSurface.withValues(alpha: 0.3),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class const _Column({
  required final String projectId,
  required final BoardColumn column,
  required final bool reorder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final tasks = column.tasks;
    final section = column.section;
    // A drop goes last in the column, below the task placed last.
    final last = tasks.isEmpty
        ? null
        : tasks.map((t) => t.content.position).reduce((a, b) => a > b ? a : b);
    Widget card(int index) {
      final tile = Card.outlined(
        margin: const EdgeInsets.symmetric(vertical: 4),
        clipBehavior: Clip.antiAlias,
        child: TaskTile(task: tasks[index]),
      );
      return reorder
          ? placedTaskRow(
              state: state,
              projectId: projectId,
              sectionId: column.sectionId,
              tasks: tasks,
              index: index,
              child: tile,
            )
          : tile;
    }

    return DragTarget<Object>(
      onWillAcceptWithDetails: (details) =>
          details.data is NewTaskDrag || (reorder && details.data is TaskDrag),
      onAcceptWithDetails: (details) => unawaited(
        dropAt(
          context,
          details.data,
          projectId,
          DropSpot(sectionId: column.sectionId, after: last),
        ),
      ),
      builder: (context, candidates, _) => DecoratedBox(
        decoration: BoxDecoration(
          color: candidates.isEmpty
              ? Colors.transparent
              : theme.colorScheme.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              contentPadding: const EdgeInsets.only(left: 4),
              title: Text(
                '${column.title}  '
                '${tasks.where((t) => !t.content.completed).length}',
                style: theme.textTheme.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: switch (section) {
                final section? => SectionMenu(
                  projectId: projectId,
                  section: section,
                ),
                null => null,
              },
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 96),
                children: [
                  for (var index = 0; index < tasks.length; index++)
                    card(index),
                  TextButton.icon(
                    icon: const Icon(LucideIcons.plus),
                    label: Text(l10n.taskAddTitle),
                    onPressed: () => showQuickAdd(
                      context,
                      projectId: projectId,
                      sectionId: column.sectionId,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
