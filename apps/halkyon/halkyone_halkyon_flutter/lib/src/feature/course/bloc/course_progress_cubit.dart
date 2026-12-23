import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_core/halkyone_core.dart' show CoalescingRunner;
import 'package:halkyone_halkyon_core/core/log/report_error.dart';
import 'package:halkyone_halkyon_core/feature/course/data/course_repository.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/data/step_progress.dart';

/// How far each studyset step of a course is, as last worked out.
final class const CourseProgressState({
  /// By the step's id; none for a step not worked out yet, an own step,
  /// and one whose studyset is gone.
  final Map<String, StepProgress> progress = const {},
}) with Equatable {
  @override
  List<Object?> get props => [progress];
}

/// Follows the progress of the course [_courseId]'s studyset steps (ADR
/// 0079, D4) as its steps change and as their cards are rated, changed or
/// tagged; one working out at a time, the changes meanwhile in one more.
class CourseProgressCubit(
  final StepProgressReader _reader,
  final CourseRepository _courses,
  final String _courseId,
) extends Cubit<CourseProgressState> {
  this : super(const CourseProgressState()) {
    _subscriptions = [
      _courses.watch().listen((courses) {
        _course = courses.where((course) => course.id == _courseId).firstOrNull;
        unawaited(_runs.run());
      }, onError: (Object _) {}),
      _reader.changes.listen((_) => unawaited(_runs.run())),
    ];
  }

  late final List<StreamSubscription<Object?>> _subscriptions;
  Course? _course;

  late final _runs = CoalescingRunner(
    _workOut,
    onError: (error, st) => reportError(
      "Working out a course's progress failed",
      name: 'Courses',
      error: error,
      stackTrace: st,
    ),
  );

  Future<void> _workOut() async {
    final course = _course;
    if (course == null) {
      return;
    }
    final progress = await _reader.of(course);
    if (!isClosed) {
      emit(CourseProgressState(progress: progress));
    }
  }

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await super.close();
  }
}
