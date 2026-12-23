import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_lists.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// What Todo's open sidebar lists below the tabs, as Todoist's (decided by
/// the developer, 10 Nov 2026): the favourites, then the projects as a tree
/// with their open counts, sub-projects folding as in Browse, the folds kept
/// on the device. Nothing until the person's data is read.
///
/// The row of what shows at [location] is highlighted, among the favourites
/// and the projects alike, and both sections fold from their headings, as
/// the device keeps it (`Look.foldedSidebarSections`; the developer's, 17
/// Nov 2026).
class const MyrmexSidebarSections({
  /// Where the router is.
  required final Uri location,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final folded = PersonScope.of<MyrmexPerson>(context).foldedProjects;
    final sections = context.select<LookCubit, Set<String>>(
      (look) => look.state.foldedSidebarSections,
    );
    if (!state.loaded) {
      return const SizedBox.shrink();
    }
    Widget section(String name, String title, List<Widget> rows) =>
        SidebarSection(
          title: title,
          folded: sections.contains(name),
          onFolded: (fold) => context.read<LookCubit>().foldSidebarSection(
            name,
            folded: fold,
          ),
          children: rows,
        );
    // The rows' icons under the tabs' icons, 40 from the start.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: ListenableBuilder(
        listenable: folded,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasFavorites(state))
              section(
                SidebarSections.favorites,
                l10n.favoritesTitle,
                favoriteRows(context, state, dense: true, location: location),
              ),
            if (listedProjects(state).isNotEmpty)
              section(
                SidebarSections.projects,
                l10n.projectsTitle,
                projectTreeRows(
                  state,
                  folded,
                  dense: true,
                  location: location,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
