import 'dart:async';

import 'package:halkyone_halkyon_core/core/log/report_error.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Deletes [studyset] with everything inside it, which then waits in the
/// library's Recently deleted, and offers to undo that for a moment;
/// [onDeleted] runs at once, as to close the deleted studyset's own screen.
/// It doesn't ask first (decided 2026-10-12): it can be restored for 14
/// days, as archiving can be undone.
///
/// Deleting and undoing go to the person's `StudysetDeletions` directly
/// rather than through a bloc: the deletion outlives the screen it started
/// on, and so must its Undo.
void deleteStudysetWithUndo(
  BuildContext context,
  Studyset studyset, {
  VoidCallback? onDeleted,
}) {
  final l10n = AppLocalizations.of(context);
  final deletions = PersonDependencies.of(context).deletions;
  unawaited(deletions.delete(studyset.id));
  // Shown before [onDeleted] closes anything: the message belongs to the
  // whole app and stays while screens close.
  showUndoSnackBar(
    context,
    message: l10n.libraryStudysetDeleted,
    onUndo: () => unawaited(deletions.restore(studyset.id)),
  );
  onDeleted?.call();
}

/// Asks before deleting [studyset], waiting in Recently deleted, for good
/// with everything inside it, which can't be undone; then does, leaving
/// Recently deleted at once while that runs in the background, and saying
/// so where it fails, the studyset shown there again.
Future<void> deleteStudysetForGood(
  BuildContext context,
  Studyset studyset,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final deletions = PersonDependencies.of(context).deletions;
  if (await confirmDestructiveAction(
    context,
    title: l10n.libraryDeleteForGoodTitle,
    message: l10n.libraryDeleteForGoodMessage(studyset.content.title),
    confirmLabel: l10n.libraryDeleteForGoodConfirm,
  )) {
    final failed = l10n.libraryDeleteForGoodFailed(studyset.content.title);
    unawaited(() async {
      try {
        await deletions.deleteForGood(studyset.id);
      } on Object catch (error, st) {
        reportError(
          'Deleting ${studyset.id} for good failed',
          name: 'Studysets',
          error: error,
          stackTrace: st,
        );
        messenger.showSnackBar(SnackBar(content: Text(failed)));
      }
    }());
  }
}
