import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/course/data/course_repository.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';

/// The person's courses as last read, with the studysets their steps name.
final class const CoursesState({
  /// The courses; null until first read.
  final List<Course>? courses,

  /// The person's studysets by id, for the steps' names; a step whose
  /// studyset isn't among them names one gone (ADR 0079, D6).
  final Map<String, Studyset> studysets = const {},

  /// Whether the courses couldn't be read, and none was read before.
  final bool failed = false,
}) with Equatable {
  @override
  List<Object?> get props => [courses, studysets, failed];
}

/// Follows the person's courses (ADR 0079, D7) and their studysets, as
/// either changes, here or on another device.
class CoursesCubit(
  final CourseRepository _courses,
  final StudysetRepository _studysets,
) extends Cubit<CoursesState> {
  this : super(const CoursesState()) {
    _subscriptions = [
      _courses.watch().listen(
        (courses) => emit(
          CoursesState(courses: courses, studysets: state.studysets),
        ),
        // A course read once stays shown; the next change reads again.
        onError: (Object _) {
          if (state.courses == null) {
            emit(CoursesState(studysets: state.studysets, failed: true));
          }
        },
      ),
      _studysets.watchAll().listen(
        (studysets) => emit(
          CoursesState(
            courses: state.courses,
            studysets: {
              for (final studyset in studysets) studyset.id: studyset,
            },
            failed: state.failed,
          ),
        ),
        onError: (Object _) {},
      ),
    ];
  }

  late final List<StreamSubscription<Object?>> _subscriptions;

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await super.close();
  }
}
