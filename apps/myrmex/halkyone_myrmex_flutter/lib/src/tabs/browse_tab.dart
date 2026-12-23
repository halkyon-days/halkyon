import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_paths.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_editor.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_lists.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/widget/notifications.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/settings/settings_screen.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/tab_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The key of Browse's row to Reporting.
const reportingEntryKey = ValueKey('reporting-entry');

/// The key of Browse's row to filters and labels.
const filtersEntryKey = ValueKey('filters-entry');

/// Browse (ADR 0033, D2): the person's Profile on top, every Halkyon
/// app's, as Todoist keeps the account there (decided 2026-11-02); the
/// person's projects, each in its colour with
/// how many of its tasks are open, one opening its screen, and one more to
/// add; their filters and labels on a screen of their own (D35); the cog
/// to Settings. What
/// doesn't open on this device is counted at the foot. Since D28, as
/// Todoist's: the favourite projects in a group of their own above, and
/// each project's sub-projects indented under it, folding away under its
/// chevron, folded as the device keeps it, alike in the sidebar (decided
/// by the developer, 10 Nov 2026; `project_lists.dart`).
class const BrowseTab({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final myrmex = PersonScope.of<MyrmexPerson>(context);
    Widget heading(String text, {required VoidCallback onAdd, String? tip}) =>
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(text, style: theme.textTheme.titleMedium),
              ),
              IconButton(
                tooltip: tip,
                icon: const Icon(LucideIcons.plus),
                onPressed: onAdd,
              ),
            ],
          ),
        );
    final projects = listedProjects(state);
    return TabScreen(
      title: l10n.shellTabBrowse,
      // the bell where the instance shares (ADR 0052, D19)
      actions: [
        if (PersonScope.of<MyrmexPerson>(context).sharesProjects)
          const NotificationsButton(),
        const SettingsButton(),
      ],
      body: !state.loaded
          ? const Center(child: AppLoadingIndicator())
          : Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: readableContentMaxWidth,
                ),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    12,
                    8,
                    12,
                    24 + FlushNavigationBar.coverOf(context),
                  ),
                  children: [
                    SectionCard(
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        leading: const Icon(LucideIcons.circleUserRound),
                        title: Text(l10n.browseProfile),
                        subtitle: Text(l10n.browseProfileHint),
                        trailing: const Icon(LucideIcons.chevronRight),
                        onTap: () => context.push(MyrmexPaths.profile),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (hasFavorites(state)) ...[
                      SectionCard(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                              child: Text(
                                l10n.favoritesTitle,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            ...favoriteRows(context, state),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    SectionCard(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          heading(
                            l10n.projectsTitle,
                            tip: l10n.projectAdd,
                            onAdd: () async {
                              final added = await editProject(
                                context,
                                projects: state.projects,
                              );
                              if (added != null) {
                                await myrmex.projects.save(
                                  added.copyWith(
                                    position: projects.isEmpty
                                        ? 1
                                        : projects.last.content!.position + 1,
                                  ),
                                );
                              }
                            },
                          ),
                          if (projects.isEmpty)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                              child: Text(
                                l10n.projectsNone,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ListenableBuilder(
                            listenable: myrmex.foldedProjects,
                            builder: (context, _) => Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: projectTreeRows(
                                state,
                                myrmex.foldedProjects,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SectionCard(
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        key: filtersEntryKey,
                        leading: const Icon(LucideIcons.listFilter),
                        title: Text(l10n.filtersLabelsTitle),
                        subtitle: Text(l10n.filtersLabelsHint),
                        trailing: const Icon(LucideIcons.chevronRight),
                        onTap: () => context.go(MyrmexPaths.filters),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SectionCard(
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        key: reportingEntryKey,
                        leading: const Icon(LucideIcons.chartColumn),
                        title: Text(l10n.reportingTitle),
                        subtitle: Text(l10n.reportingHint),
                        trailing: const Icon(LucideIcons.chevronRight),
                        onTap: () => context.go(MyrmexPaths.reporting),
                      ),
                    ),
                    if (state.locked > 0)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          l10n.lockedRows(state.locked),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
