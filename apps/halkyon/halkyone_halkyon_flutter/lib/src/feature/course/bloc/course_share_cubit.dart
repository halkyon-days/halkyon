import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/data/course_share_start.dart';
import 'package:halkyone_halkyon_flutter/src/feature/sharing/data/studyset_sharing.dart';

/// Sharing a course for the first time (ADR 0084, D15): asked first, as it
/// moves the course; then under way, until done or failed.
class CourseShareCubit(
  final CourseShareStart _start,
  final String _courseId,
) extends Cubit<CourseShareState> {
  this : super(const CourseShareStateAsking());

  /// Shares the course, as the person confirmed.
  Future<void> confirm() async {
    if (state is! CourseShareStateAsking) {
      return;
    }
    emit(const CourseShareStateRunning());
    CourseShareState ended;
    try {
      ended = CourseShareStateDone(await _start.share(_courseId));
    } on SharingRefused catch (refused) {
      ended = CourseShareStateFailed(refused.reason);
    } on Object {
      ended = const CourseShareStateFailed(null);
    }
    if (!isClosed) {
      emit(ended);
    }
  }
}

/// Where sharing a course is.
sealed class const CourseShareState() with Equatable {
  @override
  List<Object?> get props => [];
}

/// Waiting for the person to confirm.
final class const CourseShareStateAsking() extends CourseShareState;

/// Under way.
final class const CourseShareStateRunning() extends CourseShareState;

/// Shared: the course is now [courseId], in its space.
final class const CourseShareStateDone(final String courseId)
    extends CourseShareState {
  @override
  List<Object?> get props => [courseId];
}

/// Not shared, for [reason]; null where it failed otherwise. The course is as
/// it was.
final class const CourseShareStateFailed(final SharingRefusal? reason)
    extends CourseShareState {
  @override
  List<Object?> get props => [reason];
}
