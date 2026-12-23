import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/work_progress_view.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/bloc/anki_import_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_importer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Lets the person pick an Anki package (`.apkg`, or a whole collection's
/// `.colpkg`) and imports it into the studyset [studysetId], or without one
/// into a new studyset of its own named after its top deck, as they choose
/// in a sheet, its steps shown as it goes, with Abort, which deletes what
/// came (decided 9 Nov 2026); then says what came over. Completes with how its decks became
/// studysets, or with null when nothing was imported.
Future<AnkiImportMode?> importFromAnki(
  BuildContext context, {
  String? studysetId,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final file = await Dependencies.of(context).files.pick(
    label: l10n.ankiImportFileType,
    extensions: const ['apkg', 'colpkg'],
  );
  if (file == null || !context.mounted) {
    return null;
  }
  final ended = await showAdaptiveSheet<AnkiImportState>(
    context,
    // Swiping away would leave an import half done, without asking.
    swipeable: false,
    builder: (context) {
      final person = PersonDependencies.of(context);
      return BlocProvider(
        create: (context) => AnkiImportBloc(
          Dependencies.of(context).ankiPackages,
          AnkiImporter(
            person.studysets,
            person.cards,
            person.tags,
            person.reviews,
            person.assets,
            person.deletions,
          ),
          person.assets,
          studysetId,
        )..add(AnkiImportEventStarted(file.bytes, fileName: file.name)),
        child: const _AnkiImport(),
      );
    },
  );
  if (ended is AnkiImportStateAborted) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.importAborted)));
  }
  if (ended is! AnkiImportStateDone) {
    return null;
  }
  final done = ended;
  final result = done.result;
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        [
          switch (done.mode) {
            AnkiImportMode.flatten => l10n.ankiImported(result.cards),
            AnkiImportMode.subStudysets => l10n.ankiImportedSubStudysets(
              result.cards,
            ),
            AnkiImportMode.tagBySubdeck => l10n.ankiImportedTagged(
              result.cards,
            ),
          },
          if (result.skippedFiles > 0)
            l10n.ankiImportFilesSkipped(result.skippedFiles),
        ].join(' '),
      ),
    ),
  );
  return done.mode;
}

class const _AnkiImport() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<AnkiImportBloc, AnkiImportState>(
      listenWhen: (previous, current) =>
          current is AnkiImportStateDone || current is AnkiImportStateAborted,
      listener: (context, state) => Navigator.of(context).pop(state),
      builder: (context, state) {
        final running = state is AnkiImportStateRunning;
        final (summary, options) = switch (state) {
          AnkiImportStateReady(:final summary, :final options) ||
          AnkiImportStateRunning(
            :final summary,
            :final options,
          ) => (summary, options),
          _ => (null, null),
        };
        return SheetScaffold(
          title: summary?.hasSubdecks ?? false
              ? l10n.ankiImportOptionsTitle
              : l10n.ankiImportTitle,
          // Closing would leave half the deck imported.
          busy: running,
          footer: summary == null || running
              ? null
              : FilledButton(
                  onPressed: running
                      ? null
                      : () => context.read<AnkiImportBloc>().add(
                          const AnkiImportEventConfirmed(),
                        ),
                  child: Text(l10n.ankiImportConfirm),
                ),
          body: switch (state) {
            AnkiImportStateReading() ||
            AnkiImportStateDone() ||
            AnkiImportStateAborted() => Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Column(
                children: [
                  const AppLoadingIndicator(),
                  const SizedBox(height: 12),
                  Text(l10n.ankiImportReading),
                ],
              ),
            ),
            AnkiImportStateFailed(:final problem) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(switch (problem) {
                AnkiPackageProblem.notAPackage => l10n.ankiImportNotAPackage,
                AnkiPackageProblem.newerFormat => l10n.ankiImportNewerFormat,
                AnkiPackageProblem.unreadable => l10n.ankiImportUnreadable,
                AnkiPackageProblem.needsWebAssembly =>
                  l10n.ankiImportNeedsWebAssembly,
                null => l10n.ankiImportBrokeOff,
              }),
            ),
            _ => _Options(
              summary: summary!,
              options: options!,
              running: state is AnkiImportStateRunning ? state : null,
            ),
          },
        );
      },
    );
  }
}

/// What the package holds and how to import it; the options stay in view,
/// fixed, while it imports.
class const _Options({
  required final AnkiImportSummary summary,
  required final AnkiImportOptions options,
  required final AnkiImportStateRunning? running,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final running = this.running != null;
    void change(AnkiImportOptions options) {
      if (!running) {
        context.read<AnkiImportBloc>().add(
          AnkiImportEventOptionsChanged(options),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          summary.hasSubdecks
              ? l10n.ankiImportSummaryDecks(summary.notes, summary.decks)
              : l10n.ankiImportSummary(summary.notes),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        if (summary.hasSubdecks)
          RadioGroup<AnkiImportMode>(
            groupValue: options.mode,
            onChanged: (mode) => change(options.copyWith(mode: mode)),
            child: Column(
              children: [
                for (final (mode, title, subtitle) in [
                  (
                    AnkiImportMode.flatten,
                    l10n.ankiImportModeFlatten,
                    l10n.ankiImportModeFlattenSubtitle,
                  ),
                  (
                    AnkiImportMode.subStudysets,
                    l10n.ankiImportModeSubStudysets,
                    l10n.ankiImportModeSubStudysetsSubtitle,
                  ),
                  (
                    AnkiImportMode.tagBySubdeck,
                    l10n.ankiImportModeTag,
                    l10n.ankiImportModeTagSubtitle,
                  ),
                ])
                  RadioListTile<AnkiImportMode>(
                    value: mode,
                    title: Text(title),
                    subtitle: Text(subtitle),
                    contentPadding: EdgeInsets.zero,
                  ),
              ],
            ),
          ),
        if (summary.hasReviews)
          CheckboxListTile(
            value: options.keepProgress,
            onChanged: (value) =>
                change(options.copyWith(keepProgress: value ?? false)),
            title: Text(l10n.ankiImportProgress),
            subtitle: Text(l10n.ankiImportProgressSubtitle),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
          ),
        if (summary.files > 0)
          CheckboxListTile(
            value: options.includeMedia,
            onChanged: (value) =>
                change(options.copyWith(includeMedia: value ?? false)),
            title: Text(l10n.ankiImportMedia(summary.files)),
            subtitle: Text(
              options.includeMedia && summary.filesMayNotFit
                  ? l10n.ankiImportMediaMayNotFit(
                      _megabytes(summary.fileBytes),
                      _megabytes(summary.roomLeft!),
                    )
                  : l10n.ankiImportMediaSubtitle,
            ),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
          ),
        if (this.running case AnkiImportStateRunning(
          :final progress,
          :final aborting,
        )) ...[
          const SizedBox(height: 12),
          WorkProgressView(
            progress:
                progress ??
                WorkProgress(
                  stage: AnkiImportStage.files,
                  step: 1,
                  steps: AnkiImportStage.values.length,
                  fraction: 0,
                ),
            stageName: (stage) => switch (stage) {
              AnkiImportStage.files => l10n.workStageFiles,
              AnkiImportStage.cards => l10n.workStageCards,
              AnkiImportStage.tags => l10n.workStageTags,
              AnkiImportStage.reviews => l10n.workStageReviews,
            },
            onAbort: () => context.read<AnkiImportBloc>().add(
              const AnkiImportEventAborted(),
            ),
            aborting: aborting,
          ),
        ],
      ],
    );
  }
}

/// [bytes] in megabytes, one decimal.
String _megabytes(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);
