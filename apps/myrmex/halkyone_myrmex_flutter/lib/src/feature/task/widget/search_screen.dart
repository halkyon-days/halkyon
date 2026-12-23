import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_paths.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_icon.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_search.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_tile.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Opens search over the current tab (ADR 0033, D2), in its own stack, so
/// that back returns to it and a task found opens beside the list where
/// the window is wide.
Future<void> openSearch(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (context) => const SearchScreen()));

/// Search (ADR 0033, D2): a field in the app bar, and as it is typed in
/// the projects whose name holds it, then the tasks every word is found in
/// ([searchTasks]), open ones first, each with its project; all on the
/// device, as the instance reads no task (D5).
class const SearchScreen({super.key}) extends StatefulWidget {
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState() extends State<SearchScreen> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final query = _query.text;
    final words = folded(query).trim();
    final tasks = searchTasks(
      state.tasks,
      query,
      labelNames: {
        for (final label in state.labels)
          if (label.content case final content?) label.id: content.name,
      },
    );
    final projects = words.isEmpty
        ? const <({String id, String name})>[]
        : [
            for (final project in state.projects)
              if (project.content case final content?)
                if ((
                      id: project.id,
                      name: project.inbox ? l10n.shellTabInbox : content.name,
                    )
                    case final found when folded(found.name).contains(words))
                  found,
          ];
    final muted = theme.colorScheme.onSurfaceVariant;
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(color: muted),
      ),
    );
    Widget message(String text) => Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: muted),
      ),
    );
    return TopGradient(
      background: theme.colorScheme.surface,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          systemOverlayStyle: TopGradient.overlayStyle(context),
          title: TextField(
            controller: _query,
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.searchHint,
              border: InputBorder.none,
            ),
            onChanged: (_) => setState(() {}),
          ),
          actions: [
            if (query.isNotEmpty)
              IconButton(
                tooltip: l10n.clear,
                icon: const Icon(LucideIcons.x),
                onPressed: () => setState(_query.clear),
              ),
            const SizedBox(width: 4),
          ],
        ),
        body: ListView(
          padding: EdgeInsets.only(
            bottom: 16 + FlushNavigationBar.coverOf(context),
          ),
          children: [
            if (words.isEmpty)
              message(l10n.searchEmpty)
            else if (projects.isEmpty && tasks.isEmpty)
              message(l10n.searchNone(query.trim()))
            else ...[
              if (projects.isNotEmpty) ...[
                heading(l10n.searchProjects),
                for (final project in projects)
                  ListTile(
                    leading: Icon(
                      projectIconOf(state.projectOf(project.id)),
                    ),
                    title: Text(project.name),
                    onTap: () => context.go(
                      project.id == state.inboxId
                          ? MyrmexPaths.inbox
                          : MyrmexPaths.project(project.id),
                    ),
                  ),
              ],
              if (tasks.isNotEmpty) ...[
                heading(l10n.searchTasks),
                for (final task in tasks)
                  TaskTile(task: task, showProject: true, selectable: false),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// The search button every tab's app bar carries (D2).
class const SearchButton({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context).searchTitle,
    icon: const Icon(LucideIcons.search),
    onPressed: () => openSearch(context),
  );
}
