import 'package:go_router/go_router.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_paths.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/widget/filter_screen.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/folded_projects.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_tree.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/stored_project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_icon.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The person's projects, the Inbox left out (it is a tab of its own).
List<StoredProject> listedProjects(MyrmexState state) => [
  for (final project in state.projects)
    if (!project.inbox && project.content != null) project,
];

/// Whether anything is marked favourite: a project, a filter or a label.
bool hasFavorites(MyrmexState state) =>
    listedProjects(state).any((project) => project.content!.favorite) ||
    state.filters.any((filter) => filter.content!.favorite) ||
    state.labels.any((label) => label.content!.favorite);

/// The names the sidebar's folding sections are kept by on the device
/// (`Look.foldedSidebarSections`; the developer's, 17 Nov 2026).
abstract final class SidebarSections() {
  /// The favourites.
  static const favorites = 'favorites';

  /// The projects.
  static const projects = 'projects';
}

/// Whether the screen at [location] is [path]'s, or one inside it: the
/// sidebar's and the rail's row for it shows as the one open (the
/// developer's, 17 Nov 2026).
bool shows(Uri? location, String path) =>
    location != null &&
    (location.path == path || location.path.startsWith('$path/'));

/// The favourites as Todoist lists them (ADR 0033, D28): the projects, then
/// the filters, then the labels marked favourite; [dense] in the sidebar,
/// the one shown at [location] highlighted there.
List<Widget> favoriteRows(
  BuildContext context,
  MyrmexState state, {
  bool dense = false,
  Uri? location,
}) => [
  for (final project in listedProjects(state))
    if (project.content!.favorite)
      _ProjectRow(
        state: state,
        project: project,
        dense: dense,
        selected: shows(location, MyrmexPaths.project(project.id)),
      ),
  for (final filter in state.filters)
    if (filter.content!.favorite)
      filterRow(
        context,
        filter,
        dense: dense,
        selected: shows(location, MyrmexPaths.filter(filter.id)),
      ),
  for (final label in state.labels)
    if (label.content!.favorite)
      labelRow(
        context,
        label,
        dense: dense,
        selected: shows(location, MyrmexPaths.label(label.id)),
      ),
];

/// The favourites on the closed rail, in [favoriteRows]' order, each its
/// icon in its colour (the developer's, 16 Nov 2026), the one shown at
/// [location] highlighted (17 Nov 2026).
List<Widget> favoriteRailItems(
  BuildContext context,
  MyrmexState state, {
  Uri? location,
}) {
  Color? tone(PaletteColor? color) =>
      color == null ? null : paletteText(context, color);
  RailItem item(String label, IconData icon, PaletteColor? color, String to) =>
      RailItem(
        label: label,
        icon: Icon(icon, color: tone(color)),
        selected: shows(location, to),
        onTap: () => context.go(to),
      );
  return [
    for (final project in listedProjects(state))
      if (project.content!.favorite)
        item(
          project.content!.name,
          projectIconOf(project),
          state.colorOf(project.id),
          MyrmexPaths.project(project.id),
        ),
    for (final filter in state.filters)
      if (filter.content!.favorite)
        item(
          filter.content!.name,
          LucideIcons.listFilter,
          filter.content!.color,
          MyrmexPaths.filter(filter.id),
        ),
    for (final label in state.labels)
      if (label.content!.favorite)
        item(
          label.content!.name,
          LucideIcons.tag,
          label.content!.color,
          MyrmexPaths.label(label.id),
        ),
  ];
}

/// The projects as a tree (D28), each sub-project indented under its
/// parent, those under a project [folded] away left out; [dense] in the
/// sidebar, the one shown at [location] highlighted there. Browse and the
/// sidebar fold alike, as the device keeps it (decided by the developer,
/// 10 Nov 2026).
List<Widget> projectTreeRows(
  MyrmexState state,
  FoldedProjects folded, {
  bool dense = false,
  Uri? location,
}) {
  final hidden = {
    for (final node in projectTree(state.projects))
      if (folded.isFolded(node.project.id))
        ...descendantsOf(state.projects, node.project.id),
  };
  return [
    for (final node in projectTree(state.projects))
      if (!hidden.contains(node.project.id))
        _ProjectRow(
          state: state,
          project: node.project,
          depth: node.depth,
          dense: dense,
          folds: node.hasChildren ? folded : null,
          selected: shows(location, MyrmexPaths.project(node.project.id)),
        ),
  ];
}

/// A project's row: its colour, its name, how many of its tasks are open,
/// the chevron folding its sub-projects where [folds] is given, and opening
/// it; [selected] while its screen shows. In the sidebar ([dense]),
/// halkyone_ui's [SidebarItem], the one open outlined (the developer's, 17
/// Nov 2026).
class const _ProjectRow({
  required final MyrmexState state,
  required final StoredProject project,
  final int depth = 0,
  final bool dense = false,
  final FoldedProjects? folds,
  final bool selected = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final folded = folds?.isFolded(project.id);
    const start = 16.0;
    final icon = Icon(
      projectIconOf(project),
      color: switch (state.colorOf(project.id)) {
        final color? => paletteText(context, color),
        null => null,
      },
    );
    final title = Text(
      project.content!.name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    final count = openCountIn(state.tasks, project.id);
    final trailing = count == 0 && folded == null
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (count > 0)
                Padding(
                  // Alone at the row's end, as far in as the icon at its
                  // start (16, the row keeping 4); beside the fold button,
                  // whose own padding keeps it off the edge, apart from it
                  // (the developer's review, 17 Nov 2026); Browse's tiles
                  // keep their own.
                  padding: EdgeInsetsDirectional.only(
                    end: dense && folded == null ? 12 : 0,
                  ),
                  child: Text('$count'),
                ),
              if (folded != null)
                IconButton(
                  tooltip: folded
                      ? l10n.projectSubProjectsShow
                      : l10n.projectSubProjectsHide,
                  icon: Icon(
                    folded ? LucideIcons.chevronRight : LucideIcons.chevronDown,
                  ),
                  onPressed: () => folds!.toggle(project.id),
                ),
            ],
          );
    void open() => context.go(MyrmexPaths.project(project.id));
    if (dense) {
      return SidebarItem(
        selected: selected,
        indent: 16.0 * depth,
        icon: icon,
        title: title,
        trailing: trailing,
        onTap: open,
      );
    }
    return ListTile(
      selected: selected,
      contentPadding: EdgeInsetsDirectional.only(
        start: start + 24.0 * depth,
        end: folded == null ? start : 4,
      ),
      leading: icon,
      title: title,
      trailing: trailing,
      onTap: open,
    );
  }
}
