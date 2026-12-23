import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/data/project_sharing.dart';

/// Sharing a project with people (ADR 0052, D17), as Halkyon's studysets
/// are: asked first, as it moves the project; then under way until done
/// with the shared project's ID, or refused or failed, the project then as
/// it was. A project is moved in seconds, so it tells no stages and can't
/// be aborted, unlike a studyset's thousands of cards.
class ProjectSharingCubit(
  /// Shares a project, returning the shared one's ID
  /// (`ProjectSharing.share`).
  final Future<String> Function(String projectId) _share,
  final String _projectId,
) extends Cubit<ProjectSharingState> {
  this : super(const ProjectSharingStateAsking());

  /// Shares the project, as the person confirmed.
  Future<void> confirm() async {
    if (state is! ProjectSharingStateAsking) {
      return;
    }
    emit(const ProjectSharingStateRunning());
    try {
      emit(ProjectSharingStateDone(await _share(_projectId)));
    } on ProjectSharingRefused catch (refused) {
      emit(ProjectSharingStateFailed(refused.reason));
    } on Object {
      emit(const ProjectSharingStateFailed(null));
    }
  }
}

/// Where sharing a project is.
sealed class const ProjectSharingState() with Equatable {
  @override
  List<Object?> get props => [];
}

/// Waiting for the person to confirm.
final class const ProjectSharingStateAsking() extends ProjectSharingState;

/// Under way.
final class const ProjectSharingStateRunning() extends ProjectSharingState;

/// Shared: the project is now [projectId], in its space.
final class const ProjectSharingStateDone(final String projectId)
    extends ProjectSharingState {
  @override
  List<Object?> get props => [projectId];
}

/// Not shared, for [reason]; null where it failed otherwise (the instance
/// refusing, the connection lost). The project is as it was.
final class const ProjectSharingStateFailed(final ProjectSharingRefusal? reason)
    extends ProjectSharingState {
  @override
  List<Object?> get props => [reason];
}
