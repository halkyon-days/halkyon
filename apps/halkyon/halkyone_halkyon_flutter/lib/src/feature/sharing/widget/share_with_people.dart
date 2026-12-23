import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_core/feature/explore/data/release_copier.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/work_progress_view.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_exporter.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_importer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/sharing/bloc/studyset_sharing_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/sharing/data/studyset_sharing.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Shares [studyset] with people (Halkyon's ADR 0044, D14, D23, D28): says
/// what it does, then, confirmed, moves it into a space of its own, its
/// progress told, with Abort. Completes with the shared studyset's id, or
/// null where it wasn't shared (closed, aborted, refused, failed), the
/// studyset then as it was.
Future<String?> shareWithPeople(BuildContext context, Studyset studyset) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final ended = await showAdaptiveSheet<StudysetSharingState>(
    context,
    // Swiping away would leave it half moved, without asking.
    swipeable: false,
    builder: (context) => BlocProvider(
      create: (context) =>
          StudysetSharingCubit(studysetSharingOf(context), studyset.id),
      child: _Sharing(title: studyset.content.title),
    ),
  );
  if (ended is StudysetSharingStateAborted) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.shareAborted)));
  }
  return switch (ended) {
    StudysetSharingStateDone(:final studysetId) => studysetId,
    _ => null,
  };
}

/// [StudysetSharing] on the person's repositories above [context].
StudysetSharing studysetSharingOf(BuildContext context) {
  final dependencies = Dependencies.of(context);
  final person = PersonDependencies.of(context);
  // reached only where the instance shares (`ShareButton`)
  return StudysetSharing(
    person.sharedSpaces,
    person.spaceSetup,
    person.studysets,
    person.publishing.publication,
    ArchiveExporter(
      person.studysets,
      person.cards,
      person.notes,
      person.paths,
      person.pathProgress,
      person.pdfSources,
      person.tags,
      person.reviews,
      person.assets.fileOf,
    ),
    (files) async => readExportedArchive(files),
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
    person.deletions,
  );
}

class const _Sharing({required final String title}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<StudysetSharingCubit, StudysetSharingState>(
      listenWhen: (previous, current) =>
          current is StudysetSharingStateDone ||
          current is StudysetSharingStateAborted,
      listener: (context, state) => Navigator.of(context).pop(state),
      builder: (context, state) {
        final running = state is StudysetSharingStateRunning;
        return SheetScaffold(
          title: l10n.shareWithPeopleTitle(title),
          // Closing would leave it half moved.
          busy: running,
          footer: switch (state) {
            StudysetSharingStateAsking() => FilledButton(
              onPressed: () => context.read<StudysetSharingCubit>().confirm(),
              child: Text(l10n.shareWithPeopleConfirm),
            ),
            _ => null,
          },
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              switch (state) {
                StudysetSharingStateFailed(:final reason) => Text(
                  switch (reason) {
                    SharingRefusal.published => l10n.shareRefusedPublished,
                    SharingRefusal.keysMissing => l10n.shareRefusedKeys,
                    SharingRefusal.notReached => l10n.shareRefusedUnreached,
                    null => l10n.shareFailed,
                  },
                ),
                _ => Text(l10n.shareWithPeopleBody),
              },
              if (state case StudysetSharingStateRunning(
                :final progress,
                :final aborting,
              )) ...[
                const SizedBox(height: 16),
                WorkProgressView(
                  progress:
                      progress ??
                      const WorkProgress<SharingStage>(
                        stage: SharingStage.space,
                        step: 1,
                        steps: 7,
                        fraction: 0,
                      ),
                  stageName: (stage) => switch (stage) {
                    SharingStage.space => l10n.workStageSpace,
                    SharingStage.reading => l10n.workStageReading,
                    SharingStage.gathering => l10n.workStageGathering,
                    SharingStage.files => l10n.workStageFiles,
                    SharingStage.content => l10n.workStageContent,
                    SharingStage.progress => l10n.workStageProgress,
                    SharingStage.cleaning => l10n.workStageCleaning,
                  },
                  onAbort: () => context.read<StudysetSharingCubit>().abort(),
                  aborting: aborting,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
