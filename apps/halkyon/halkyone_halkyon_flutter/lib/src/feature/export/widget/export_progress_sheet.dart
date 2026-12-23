import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/work_progress_view.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/bloc/export_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/model/export_stage.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Runs [work] in a sheet showing its steps through [stages], how far it
/// has come and Abort, nothing else closing it meanwhile (decided 9 Nov
/// 2026); completes with how it ended.
Future<ExportState> runExport(
  BuildContext context, {
  required WorkStages<ExportStage> stages,
  required Future<ExportedFile> Function(
    ExportProgress onProgress,
    AbortSignal abort,
  )
  work,
}) async =>
    await showAdaptiveSheet<ExportState>(
      context,
      // Swiping away would leave it running unseen.
      swipeable: false,
      builder: (context) => BlocProvider(
        create: (context) => ExportCubit(stages, work)..start(),
        child: _ExportProgress(stages: stages),
      ),
    ) ??
    const ExportStateAborted();

class const _ExportProgress({
  required final WorkStages<ExportStage> stages,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<ExportCubit, ExportState>(
      listenWhen: (previous, current) => current is! ExportStateRunning,
      listener: (context, state) => Navigator.of(context).pop(state),
      builder: (context, state) {
        final (progress, aborting) = switch (state) {
          ExportStateRunning(:final progress, :final aborting) => (
            progress,
            aborting,
          ),
          _ => (null, true),
        };
        return SheetScaffold(
          title: l10n.exportProgressTitle,
          busy: true,
          body: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: WorkProgressView(
              progress: progress ?? stages.at(stages.stages.first),
              stageName: (stage) => switch (stage) {
                ExportStage.reading => l10n.workStageReading,
                ExportStage.gathering => l10n.workStageGathering,
                ExportStage.packing => l10n.workStagePacking,
              },
              onAbort: () => context.read<ExportCubit>().abort(),
              aborting: aborting,
            ),
          ),
        );
      },
    );
  }
}
