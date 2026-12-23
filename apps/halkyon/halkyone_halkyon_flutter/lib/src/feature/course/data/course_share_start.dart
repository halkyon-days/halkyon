import 'dart:developer';

import 'package:halkyone_app/halkyone_app.dart' show SharedSpaceGateway;
import 'package:halkyone_halkyon_core/feature/course/data/course_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/sharing/data/studyset_sharing.dart';

/// Shares a course for the first time (ADR 0079, A5; ADR 0084, D15): kept in
/// the person's own space until then, it is moved into a shared space made for
/// it, the person its Owner. Its steps, needs and the person's marks go with
/// it; the studysets it names stay where they are.
///
/// Refused ([SharingRefused]) before anything is made on a device that can't
/// seal, and where the new space doesn't reach the device. Failing after the
/// space was made, the space is deleted; the course stays as it was.
class CourseShareStart(
  final SharedSpaceGateway _spaces,
  final SpaceSetup _setup,
  final CourseRepository _courses,
) {
  /// What a course's space holds, in the module's words for it.
  static const spaceKind = 'course';

  /// Shares the course [courseId]; returns its new id.
  Future<String> share(String courseId) async {
    if (!_setup.canSeal) {
      throw const SharingRefused(SharingRefusal.keysMissing);
    }
    final space = await _spaces.create(spaceKind);
    try {
      await _setup.ready(space);
      return await _courses.moveInto(courseId, space);
    } on Object {
      try {
        await _spaces.delete(space);
      } on Object catch (error, st) {
        log(
          'Deleting the space of a share that failed failed',
          name: 'CourseShareStart',
          error: error,
          stackTrace: st,
        );
      }
      rethrow;
    }
  }
}
