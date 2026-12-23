import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/sharing/data/studyset_sharing.dart';

/// Sharing a studyset with people (Halkyon's ADR 0044, D14, D28): asked
/// first, as it moves the studyset; then under way, its progress told,
/// until done with the shared studyset's id, aborted or refused (what it
/// made taken back), or failed.
class StudysetSharingCubit(
  final StudysetSharing _sharing,
  final String _studysetId,
) extends Cubit<StudysetSharingState> {
  this : super(const StudysetSharingStateAsking());

  final _abort = AbortSignal();

  /// Shares the studyset, as the person confirmed.
  Future<void> confirm() async {
    if (state is! StudysetSharingStateAsking) {
      return;
    }
    emit(const StudysetSharingStateRunning());
    try {
      final shared = await _sharing.share(
        _studysetId,
        abort: _abort,
        onProgress: (progress) => emit(
          StudysetSharingStateRunning(
            progress: progress,
            aborting: _abort.aborted,
          ),
        ),
      );
      emit(StudysetSharingStateDone(shared));
    } on WorkAborted {
      emit(const StudysetSharingStateAborted());
    } on SharingRefused catch (refused) {
      emit(StudysetSharingStateFailed(refused.reason));
    } on Object {
      emit(const StudysetSharingStateFailed(null));
    }
  }

  /// Stops the sharing under way, which then takes back what it made.
  void abort() {
    if (state case final StudysetSharingStateRunning running
        when !running.aborting) {
      _abort.abort();
      emit(
        StudysetSharingStateRunning(progress: running.progress, aborting: true),
      );
    }
  }
}

/// Where sharing a studyset is.
sealed class const StudysetSharingState() with Equatable {
  @override
  List<Object?> get props => [];
}

/// Waiting for the person to confirm.
final class const StudysetSharingStateAsking() extends StudysetSharingState;

/// Under way, as far as [progress] says; [aborting] once Abort was asked.
final class const StudysetSharingStateRunning({
  final WorkProgress<SharingStage>? progress,
  final bool aborting = false,
}) extends StudysetSharingState {
  @override
  List<Object?> get props => [progress, aborting];
}

/// Shared: the studyset is now [studysetId], in its space.
final class const StudysetSharingStateDone(final String studysetId)
    extends StudysetSharingState {
  @override
  List<Object?> get props => [studysetId];
}

/// Aborted: nothing of it stays, and the studyset is as it was.
final class const StudysetSharingStateAborted() extends StudysetSharingState;

/// Not shared, for [reason]; null where it failed otherwise (no connection,
/// the instance refusing). The studyset is as it was.
final class const StudysetSharingStateFailed(final SharingRefusal? reason)
    extends StudysetSharingState {
  @override
  List<Object?> get props => [reason];
}
