import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/widget/filter_editor.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/widget/filter_screen.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_dialogs.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/tab_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The key of the button adding a filter.
const filterAddKey = ValueKey('filter-add');

/// The person's filters and labels (ADR 0033, D35), as Todoist keeps them:
/// a section of each, its rows opening their tasks.
class const FiltersScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final myrmex = PersonScope.of<MyrmexPerson>(context);

    Widget heading(
      String title, {
      required String tip,
      required VoidCallback onAdd,
      Key? key,
    }) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
      child: Row(
        children: [
          Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
          IconButton(
            key: key,
            tooltip: tip,
            icon: const Icon(LucideIcons.plus),
            onPressed: onAdd,
          ),
        ],
      ),
    );

    Widget none(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );

    return TabScreen(
      title: l10n.filtersLabelsTitle,
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              12,
              8,
              12,
              16 + FlushNavigationBar.coverOf(context),
            ),
            children: [
              SectionCard(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    heading(
                      l10n.filtersTitle,
                      key: filterAddKey,
                      tip: l10n.filterAdd,
                      onAdd: () async {
                        final added = await editFilter(
                          context,
                          tasks: state.tasks,
                          world: filterWorldOf(
                            state,
                            faces: PersonScope.of<MyrmexPerson>(context)
                                .spaceFaces,
                          ),
                        );
                        if (added != null) {
                          await myrmex.filters.add(
                            added.copyWith(
                              position: state.filters.isEmpty
                                  ? 1
                                  : state.filters.last.content!.position + 1,
                            ),
                          );
                        }
                      },
                    ),
                    if (state.filters.isEmpty) none(l10n.filtersNone),
                    for (final filter in state.filters)
                      filterRow(context, filter),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    heading(
                      l10n.labelsTitle,
                      tip: l10n.labelAdd,
                      onAdd: () async {
                        final added = await editLabel(context);
                        if (added != null) {
                          await myrmex.labels.add(added);
                        }
                      },
                    ),
                    if (state.labels.isEmpty) none(l10n.labelsNone),
                    for (final label in state.labels) labelRow(context, label),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
