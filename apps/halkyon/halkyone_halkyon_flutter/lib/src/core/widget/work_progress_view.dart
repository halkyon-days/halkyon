import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// How far an import or an export has come (decided 9 Nov 2026): its step
/// of all and its name, what it is working on where it says
/// ([WorkProgress.item], below the step: the developer's, 21 Nov 2026),
/// how many of the step's items are done (named where
/// its [WorkProgress.unit] says what they are), the whole's
/// percent and bar, and Abort while [onAbort] is given; once asked,
/// [aborting] says it is stopping.
class const WorkProgressView<S extends Enum>({
  required final WorkProgress<S> progress,
  required final String Function(S stage) stageName,
  final VoidCallback? onAbort,
  final bool aborting = false,
  super.key,
}) extends StatelessWidget {
  /// The key of its Abort button.
  static const abortKey = Key('workAbort');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    );
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          aborting
              ? l10n.workAborting
              : l10n.workStep(
                  progress.step,
                  progress.steps,
                  stageName(progress.stage),
                ),
          style: theme.textTheme.titleSmall,
        ),
        if (progress.item case final item? when !aborting) ...[
          const SizedBox(height: 2),
          CutText(
            item,
            style: muted,
            maxLines: 1,
          ),
        ],
        const SizedBox(height: 8),
        LinearProgressIndicator(value: progress.fraction),
        const SizedBox(height: 4),
        Row(
          children: [
            if (progress.total > 0)
              Expanded(
                child: Text(
                  switch (progress.unit) {
                    null => l10n.workCount(
                      number.format(progress.done),
                      number.format(progress.total),
                    ),
                    final unit => _count(l10n, unit)(
                      progress.done,
                      progress.total,
                    ),
                  },
                  style: muted,
                ),
              )
            else
              const Spacer(),
            Text(l10n.workPercent(progress.percent), style: muted),
          ],
        ),
        if (onAbort != null || aborting)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              key: abortKey,
              onPressed: aborting ? null : onAbort,
              child: Text(l10n.workAbort),
            ),
          ),
      ],
    );
  }
}

/// The count of [unit]s done of all, its numbers formatted.
String Function(int done, int total) _count(
  AppLocalizations l10n,
  WorkUnit unit,
) => switch (unit) {
  WorkUnit.studysets => l10n.workCountStudysets,
  WorkUnit.flashcards => l10n.workCountFlashcards,
  WorkUnit.notes => l10n.workCountNotes,
  WorkUnit.paths => l10n.workCountPaths,
  WorkUnit.steps => l10n.workCountSteps,
  WorkUnit.pdfs => l10n.workCountPdfs,
  WorkUnit.files => l10n.workCountFiles,
  WorkUnit.reviews => l10n.workCountReviews,
  WorkUnit.answers => l10n.workCountAnswers,
  WorkUnit.readings => l10n.workCountReadings,
};
