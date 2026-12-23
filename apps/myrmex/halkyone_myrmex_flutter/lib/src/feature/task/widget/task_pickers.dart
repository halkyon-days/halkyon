import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_icon.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for a priority, [current] ticked; null where the person changed
/// their mind.
Future<Priority?> pickPriority(BuildContext context, Priority current) {
  final l10n = AppLocalizations.of(context);
  return showDialog<Priority>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(l10n.priorityTitle),
      children: [
        for (final priority in Priority.values)
          ListTile(
            leading: Icon(
              LucideIcons.flag,
              color: priorityColor(context, priority),
            ),
            title: Text(priorityText(l10n, priority)),
            trailing: priority == current
                ? const Icon(LucideIcons.check)
                : null,
            onTap: () => Navigator.of(context).pop(priority),
          ),
      ],
    ),
  );
}

/// Asks for a project, the Inbox first, [current] ticked; its ID, or null
/// where the person changed their mind.
Future<String?> pickProject(BuildContext context, String? current) {
  final l10n = AppLocalizations.of(context);
  final state = context.read<MyrmexCubit>().state;
  return showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(l10n.projectPickTitle),
      children: [
        for (final project in state.projects)
          if (project.content case final content?)
            ListTile(
              leading: Icon(
                projectIconOf(project),
                color: switch (state.colorOf(project.id)) {
                  final color? => paletteText(context, color),
                  null => null,
                },
              ),
              title: Text(project.inbox ? l10n.shellTabInbox : content.name),
              trailing: project.id == current
                  ? const Icon(LucideIcons.check)
                  : null,
              onTap: () => Navigator.of(context).pop(project.id),
            ),
      ],
    ),
  );
}

/// Asks which labels a task has, [current] ticked; null where the person
/// changed their mind.
Future<List<String>?> pickLabels(BuildContext context, List<String> current) {
  final l10n = AppLocalizations.of(context);
  final labels = context.read<MyrmexCubit>().state.labels;
  return showDialog<List<String>>(
    context: context,
    builder: (context) {
      final chosen = {...current};
      return StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l10n.labelsTitle),
          content: labels.isEmpty
              ? Text(l10n.labelsNone)
              : SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final label in labels)
                        CheckboxListTile(
                          value: chosen.contains(label.id),
                          title: Text(label.content!.name),
                          onChanged: (on) => setState(
                            () => on ?? false
                                ? chosen.add(label.id)
                                : chosen.remove(label.id),
                          ),
                        ),
                    ],
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop([
                for (final label in labels)
                  if (chosen.contains(label.id)) label.id,
              ]),
              child: Text(MaterialLocalizations.of(context).okButtonLabel),
            ),
          ],
        ),
      );
    },
  );
}
