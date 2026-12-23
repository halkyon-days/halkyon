import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/model/export_stage.dart';

/// A file an export made, to be kept where the person chooses, and what
/// to say once it is.
typedef ExportedFile = ({
  String name,
  Uint8List bytes,
  String mimeType,
  String message,
});

/// An export under way (decided 9 Nov 2026): runs [_work], telling its
/// progress through [stages] as it goes, until it made its file, failed,
/// or was aborted, which keeps nothing.
class ExportCubit(
  final WorkStages<ExportStage> stages,
  final Future<ExportedFile> Function(
    ExportProgress onProgress,
    AbortSignal abort,
  )
  _work,
) extends Cubit<ExportState> {
  this : super(const ExportStateRunning());

  final _abort = AbortSignal();

  /// Runs the export.
  Future<void> start() async {
    try {
      final file = await _work((stage, done, total, {item}) {
        if (!isClosed) {
          emit(
            ExportStateRunning(
              progress: stages.at(
                stage,
                done: done,
                total: total,
                item: item,
              ),
              aborting: _abort.aborted,
            ),
          );
        }
      }, _abort);
      // Abort asked while the last of it ran: nothing is kept all the same.
      _abort.check();
      emit(ExportStateDone(file));
    } on WorkAborted {
      emit(const ExportStateAborted());
    } on Object catch (error) {
      emit(ExportStateFailed(error));
    }
  }

  /// Stops the export; nothing of it is kept.
  void abort() {
    if (state case ExportStateRunning(:final progress, aborting: false)) {
      _abort.abort();
      emit(ExportStateRunning(progress: progress, aborting: true));
    }
  }
}

/// Where an export is.
sealed class const ExportState() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Under way, as far as [progress] (none told yet as it starts), or,
/// [aborting], stopping.
final class const ExportStateRunning({
  final WorkProgress<ExportStage>? progress,
  final bool aborting = false,
}) extends ExportState {
  @override
  List<Object?> get props => [progress, aborting];
}

/// Made [file].
final class const ExportStateDone(final ExportedFile file) extends ExportState {
  @override
  List<Object?> get props => [file];
}

/// Aborted.
final class const ExportStateAborted() extends ExportState;

/// Failed with [error].
final class const ExportStateFailed(final Object error) extends ExportState {
  @override
  List<Object?> get props => [error];
}
