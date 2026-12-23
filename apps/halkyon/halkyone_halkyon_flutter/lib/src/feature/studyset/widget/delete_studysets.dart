import 'dart:async';
import 'dart:developer';

import 'package:halkyone_halkyon_core/core/log/report_error.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/studysets_to_delete.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Deletes the top studysets [chosen] in the library at once, after a sheet
/// naming every one, what it holds and what becomes of it
/// ([StudysetsToDelete]); whether the person went through with it. They
/// leave the library at once while the deleting goes on, one after another;
/// where one fails it shows again, and a snack bar names it.
Future<bool> deleteStudysets(
  BuildContext context,
  Set<String> chosen, {
  required Map<String, StudyProgress> progress,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final person = PersonDependencies.of(context);
  final StudysetsToDelete plan;
  try {
    plan = await studysetsToDelete(
      chosen,
      studysets: person.studysets,
      cards: person.cards,
      notes: person.notes,
      paths: person.paths,
      pdfs: person.pdfSources,
      practice: person.practice,
      progress: progress,
      spaces: person.sharedSpaces,
    );
  } on Object catch (error, st) {
    reportError(
      'Reading what deleting several studysets would do failed',
      name: 'Studysets',
      error: error,
      stackTrace: st,
    );
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.libraryDeleteSeveralUnread)),
    );
    return false;
  }
  if (!context.mounted) {
    return false;
  }
  final confirmed = await showAdaptiveSheet<bool>(
    context,
    builder: (context) => _DeleteStudysetsSheet(plan),
  );
  if (confirmed != true) {
    return false;
  }
  unawaited(() async {
    final studysets = person.studysets;
    final gone = [for (final each in plan.forEveryone) each.studyset];
    final waiting = [for (final each in plan.recoverable) each.studyset];
    for (final studyset in gone) {
      studysets.leaving(studyset.id);
    }
    final failed = <Studyset>[];
    Future<bool> tried(
      Studyset studyset,
      Future<void> Function() delete,
    ) async {
      try {
        await delete();
        return true;
      } on Object catch (error, st) {
        failed.add(studyset);
        reportError(
          'Deleting ${studyset.id} among several failed',
          name: 'Studysets',
          error: error,
          stackTrace: st,
        );
        return false;
      }
    }

    final marked = [
      for (final studyset in waiting)
        if (await tried(studyset, () => person.deletions.delete(studyset.id)))
          studyset,
    ];
    if (marked.isNotEmpty) {
      showUndoSnackBarOn(
        messenger,
        message: l10n.libraryDeletedSeveral(marked.length),
        onUndo: () => unawaited(() async {
          for (final studyset in marked) {
            await person.deletions.restore(studyset.id);
          }
        }()),
      );
    }
    for (final studyset in gone) {
      if (!await tried(
        studyset,
        () => person.sharedSpaces.delete(studyset.sharedIn!),
      )) {
        studysets.stay(studyset.id);
      }
    }
    unawaited(
      _untilSynced(person, {
        for (final studyset in gone)
          if (!failed.contains(studyset)) studyset.id,
      }),
    );
    if (!messenger.mounted) {
      return;
    }
    if (failed.isNotEmpty) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            l10n.libraryDeleteSeveralFailed(
              failed.length,
              failed.map((studyset) => studyset.content.title).join(', '),
            ),
          ),
        ),
      );
    } else if (gone.isNotEmpty && marked.isEmpty) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.libraryDeletedSeveralForEveryone(gone.length)),
        ),
      );
    }
  }());
  return true;
}

/// Keeps the studysets [deleted] on the instance out of the library until a
/// sync took them off this device; if none does within a while, as offline
/// since, they show again until one does.
Future<void> _untilSynced(
  PersonDependencies person,
  Set<String> deleted,
) async {
  if (deleted.isEmpty) {
    return;
  }
  final studysets = person.studysets;
  final taken = person.sync.synced
      .asyncMap((_) => studysets.allIds())
      .firstWhere((ids) => !deleted.any(ids.contains))
      .timeout(const Duration(seconds: 30));
  person.sync.syncNow();
  try {
    await taken;
    // Read again before any may show.
    await studysets.reread();
  } on Object catch (error) {
    log(
      'The studysets deleted are still on this device',
      name: 'Studysets',
      error: error,
    );
  }
  deleted.forEach(studysets.stay);
}

/// Asks before deleting several studysets, naming each: those that hold
/// something first in their group, with what they hold.
class const _DeleteStudysetsSheet(final StudysetsToDelete plan)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return SheetScaffold(
      title: plan.count == 0
          ? l10n.libraryDeleteSeveralNone
          : l10n.libraryDeleteSeveralTitle(plan.count),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (plan.notEmpty > 0)
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  spacing: 12,
                  children: [
                    Icon(
                      LucideIcons.triangleAlert,
                      size: 20,
                      color: colors.onErrorContainer,
                    ),
                    Expanded(
                      child: Text(
                        l10n.libraryDeleteSeveralNotEmpty(plan.notEmpty),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          for (final (studysets, heading, note) in [
            (
              plan.forEveryone,
              l10n.libraryDeleteSeveralForEveryone(plan.forEveryone.length),
              l10n.libraryDeleteSeveralForEveryoneNote,
            ),
            (
              plan.recoverable,
              l10n.libraryDeleteSeveralRecoverable(plan.recoverable.length),
              l10n.libraryDeletedNote,
            ),
            (
              plan.notTheirs,
              l10n.libraryDeleteSeveralNotYours(plan.notTheirs.length),
              l10n.libraryDeleteSeveralNotYoursNote,
            ),
          ])
            if (studysets.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(heading, style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(
                note,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              for (final each in studysets) _Row(each),
            ],
        ],
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        spacing: 8,
        children: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.libraryDeleteSeveralCancel),
          ),
          if (plan.count > 0)
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colors.error,
                foregroundColor: colors.onError,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                plan.forEveryone.isEmpty
                    ? l10n.studysetMenuDelete
                    : l10n.libraryDeleteForGoodConfirm,
              ),
            ),
        ],
      ),
    );
  }
}

/// A studyset's name, and what it holds where it isn't empty.
class const _Row(final StudysetToDelete each) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final holds = each.holds;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(each.studyset.content.title, style: theme.textTheme.bodyMedium),
          if (!holds.isEmpty)
            Text(
              [
                for (final (count, label) in [
                  (holds.topics, l10n.libraryDeleteSeveralTopics),
                  (holds.paths, l10n.studysetCountPaths),
                  (holds.cards, l10n.studysetCountFlashcards),
                  (holds.notes, l10n.studysetCountNotes),
                  (holds.files, l10n.studysetCountFiles),
                  (holds.practice, l10n.libraryDeleteSeveralPractice),
                ])
                  if (count > 0) label(count),
              ].join(' • '),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
        ],
      ),
    );
  }
}
