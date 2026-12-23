import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_core/feature/explore/data/release_copier.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/work_progress_view.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/bloc/archive_import_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_importer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/model/import_archive.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Imports an archive the person picks (see `ImportArchive`): what it
/// holds first, then, confirmed, all of it as their own, its progress
/// showing with Abort and nothing else closing it meanwhile; says how it
/// went. A library's archive (ADR 0055, D11) imports each of its studysets
/// in turn. Returns the top studyset a studyset's archive made; null for a
/// library's, or when nothing was imported.
Future<String?> importArchive(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final file = await Dependencies.of(
    context,
  ).files.pickLarge(label: l10n.archiveFileType, extensions: const ['zip']);
  if (file == null || !context.mounted) {
    return null;
  }
  final ended = await showAdaptiveSheet<ArchiveImportState>(
    context,
    // Swiping away would leave an import half done, without asking.
    swipeable: false,
    builder: (context) {
      final dependencies = Dependencies.of(context);
      final person = PersonDependencies.of(context);
      return BlocProvider(
        create: (context) => ArchiveImportCubit(
          dependencies.archives,
          ArchiveImporter(
            ReleaseCopier(
              person.studysets,
              person.cards,
              person.notes,
              person.paths,
              person.pdfSources,
              person.tags,
              person.assets,
            ),
            dependencies.dictionaries,
            person.reviews,
            person.pathProgress,
            person.studysets,
            person.pdfSources,
            person.deletions,
            person.assets,
          ),
        )..startPicked(file),
        child: const _ArchiveImport(),
      );
    },
  );
  final done = switch (ended) {
    ArchiveImportStateDone(:final results) => results,
    _ => null,
  };
  if (ended case ArchiveImportStateAborted(:final kept)) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          kept == 0 ? l10n.importAborted : l10n.importAbortedKept(kept),
        ),
      ),
    );
  }
  if (done == null || done.isEmpty) {
    return null;
  }
  final cards = done.fold(0, (sum, each) => sum + each.cards);
  final reviews = done.fold(0, (sum, each) => sum + each.reviews);
  final missing = done.fold(0, (sum, each) => sum + each.missingEntries);
  final there = done.fold(0, (sum, each) => sum + each.cardsThere);
  final counts = (
    l10n.studysetCountFlashcards(cards),
    l10n.archiveCountReviews(reviews),
  );
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        [
          if (done.length == 1)
            l10n.archiveImported(counts.$1, counts.$2)
          else
            l10n.archiveImportedLibrary(
              l10n.archiveCountStudysets(done.length),
              counts.$1,
              counts.$2,
            ),
          if (missing > 0) l10n.archiveImportMissingEntries(missing),
          if (there > 0) l10n.archiveImportCardsThere(there),
        ].join(' '),
      ),
    ),
  );
  // A studyset's opens; a library's stays where its studysets now are.
  return done.length == 1 ? done.single.studysetId : null;
}

class const _ArchiveImport() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return BlocConsumer<ArchiveImportCubit, ArchiveImportState>(
      listenWhen: (previous, current) =>
          current is ArchiveImportStateDone ||
          current is ArchiveImportStateAborted,
      listener: (context, state) => Navigator.of(context).pop(state),
      builder: (context, state) {
        final running = state is ArchiveImportStateRunning;
        return SheetScaffold(
          title: l10n.archiveImportTitle,
          // Closing would leave half the archive imported.
          busy: running,
          footer: switch (state) {
            ArchiveImportStateReady() => FilledButton(
              onPressed: () => context.read<ArchiveImportCubit>().confirm(),
              child: Text(l10n.archiveImportConfirm),
            ),
            _ => null,
          },
          body: switch (state) {
            ArchiveImportStateReading() ||
            ArchiveImportStateDone() ||
            ArchiveImportStateAborted() => Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Column(
                children: [
                  const AppLoadingIndicator(),
                  const SizedBox(height: 12),
                  Text(l10n.archiveImportReading),
                ],
              ),
            ),
            ArchiveImportStateFailed(:final problem, :final kept) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                [
                  switch (problem) {
                    ArchiveProblem.notAnArchive => l10n.archiveNotAnArchive,
                    ArchiveProblem.newerFormat => l10n.archiveNewerFormat,
                    ArchiveProblem.unreadable => l10n.archiveUnreadable,
                    null => l10n.archiveImportBrokeOff,
                  },
                  if (kept > 0) l10n.archiveImportKeptBefore(kept),
                ].join(' '),
              ),
            ),
            ArchiveImportStateReady(:final archives, :final titles) ||
            ArchiveImportStateRunning(
              :final archives,
              :final titles,
            ) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  archives.length == 1
                      ? l10n.archiveImportHolds(titles.single)
                      : l10n.archiveImportLibraryHolds(archives.length),
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 8),
                for (final line in _countLines(l10n, archives))
                  Text('· $line', style: theme.textTheme.bodyMedium),
                if (state case ArchiveImportStateRunning(
                  :final at,
                  :final progress,
                  :final aborting,
                )) ...[
                  if (archives.length > 1) ...[
                    const SizedBox(height: 16),
                    CutText(
                      l10n.archiveImportLibraryAt(
                        at + 1,
                        archives.length,
                        titles[at],
                      ),
                      maxLines: 2,
                      style: theme.textTheme.titleSmall,
                    ),
                  ],
                  const SizedBox(height: 16),
                  WorkProgressView(
                    progress:
                        progress ??
                        const WorkProgress<ArchiveImportStage>(
                          stage: ArchiveImportStage.files,
                          step: 1,
                          steps: 3,
                          fraction: 0,
                        ),
                    stageName: (stage) => switch (stage) {
                      ArchiveImportStage.files => l10n.workStageFiles,
                      ArchiveImportStage.content => l10n.workStageContent,
                      ArchiveImportStage.progress => l10n.workStageProgress,
                    },
                    onAbort: () => context.read<ArchiveImportCubit>().abort(),
                    aborting: aborting,
                  ),
                ],
              ],
            ),
          },
        );
      },
    );
  }

  /// What [archives] hold, a line each: for a studyset's, how many
  /// studysets it holds with its topics; for a library's, whose heading
  /// counts its studysets, the rest alone.
  static List<String> _countLines(
    AppLocalizations l10n,
    List<ImportArchive> archives,
  ) {
    int sum(int Function(ImportArchive archive) of) =>
        archives.fold(0, (total, archive) => total + of(archive));
    final paths = sum((archive) => archive.paths);
    final reviews = sum((archive) => archive.reviews.length);
    return [
      if (archives.length == 1)
        l10n.archiveCountStudysets(archives.single.studysets),
      l10n.studysetCountFlashcards(sum((archive) => archive.cards)),
      if (paths > 0) l10n.studysetCountPaths(paths),
      if (reviews > 0) l10n.archiveCountReviews(reviews),
    ];
  }
}
