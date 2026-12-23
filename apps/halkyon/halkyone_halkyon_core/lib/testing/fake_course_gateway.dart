import 'dart:async';
import 'dart:typed_data';

import 'package:halkyone_halkyon_core/feature/course/data/course_gateway.dart';

/// A [CourseGateway] in memory: ids are `course-001`, … and `step-001`, …,
/// in the order of creation as UUID v7s are, each course in the space
/// `space-<its id>`, and the `receiveRemote…` methods play a sync that
/// brought changes.
class FakeCourseGateway() implements CourseGateway {
  final _courses = <String, ByteData>{};
  final _steps = <String, StepRow>{};
  final _starred = <String, DateTime>{};
  final _archived = <String, DateTime>{};
  final _done = <String, DateTime>{};
  final _remoteChanges = StreamController<void>.broadcast();
  var _nextCourse = 1;
  var _nextStep = 1;

  /// When set, reading fails with it.
  Exception? failReads;

  /// When set, moving a course into a shared space fails with it.
  Exception? failMove;

  /// The courses shared with someone besides the person, as [sharing]
  /// answers.
  final shared = <String, CourseSharing>{};

  /// The spaces of courses that are in another than `space-<its id>`.
  final spaces = <String, String>{};

  /// The space of the course [id].
  String spaceOf(String id) => spaces[id] ?? 'space-$id';

  /// Stores the course [id] as if another device had written it.
  void receiveRemoteCourse(String id, ByteData payload) {
    _courses[id] = payload;
    _remoteChanges.add(null);
  }

  /// Stores [step] as if another device had written it.
  void receiveRemoteStep(StepRow step) {
    _steps[step.id] = step;
    _remoteChanges.add(null);
  }

  /// Plays the course [id] shared, or no longer, as a sync would tell.
  void receiveSharing(
    String id, {
    bool shared = true,
    bool viewOnly = false,
    bool owned = true,
  }) {
    if (shared) {
      this.shared[id] = (space: spaceOf(id), viewOnly: viewOnly, owned: owned);
    } else {
      this.shared.remove(id);
    }
    _remoteChanges.add(null);
  }

  @override
  Future<List<CourseRow>> courses() async {
    if (failReads case final error?) {
      throw error;
    }
    return [
      for (final MapEntry(:key, :value) in _courses.entries)
        (
          id: key,
          space: spaceOf(key),
          payload: value,
          starredAt: _starred[key],
          archivedAt: _archived[key],
        ),
    ];
  }

  @override
  Future<List<StepRow>> steps() async {
    if (failReads case final error?) {
      throw error;
    }
    return [
      for (final step in _steps.values)
        (
          id: step.id,
          courseId: step.courseId,
          position: step.position,
          payload: step.payload,
          done: _done[step.id] ?? step.done,
        ),
    ];
  }

  @override
  Future<Map<String, CourseSharing>> sharing() async => {...shared};

  @override
  Future<String> insertCourse(ByteData payload) async {
    final id = 'course-${(_nextCourse++).toString().padLeft(3, '0')}';
    _courses[id] = payload;
    return id;
  }

  @override
  Future<void> updateCourse(String id, ByteData payload) async {
    if (_courses.containsKey(id)) {
      _courses[id] = payload;
    }
  }

  @override
  Future<void> deleteCourse(String id) async {
    _courses.remove(id);
    _steps.removeWhere((_, step) => step.courseId == id);
    shared.remove(id);
  }

  /// The course under a new id, in [space], its steps' ids kept.
  @override
  Future<String> moveInto(String id, String space) async {
    if (failMove case final error?) {
      throw error;
    }
    final moved = await insertCourse(_courses.remove(id)!);
    for (final step in [..._steps.values]) {
      if (step.courseId == id) {
        _steps[step.id] = (
          id: step.id,
          courseId: moved,
          position: step.position,
          payload: step.payload,
          done: step.done,
        );
      }
    }
    if (_starred.remove(id) case final at?) {
      _starred[moved] = at;
    }
    spaces[moved] = space;
    shared[moved] = (space: space, viewOnly: false, owned: true);
    return moved;
  }

  @override
  Future<String> insertStep(
    String courseId,
    String position,
    ByteData payload,
  ) async {
    final id = 'step-${(_nextStep++).toString().padLeft(3, '0')}';
    _steps[id] = (
      id: id,
      courseId: courseId,
      position: position,
      payload: payload,
      done: null,
    );
    return id;
  }

  @override
  Future<void> updateStep(
    String id, {
    required String position,
    required ByteData payload,
  }) async {
    if (_steps[id] case final step?) {
      _steps[id] = (
        id: id,
        courseId: step.courseId,
        position: position,
        payload: payload,
        done: step.done,
      );
    }
  }

  @override
  Future<void> deleteSteps(Set<String> ids) async =>
      _steps.removeWhere((id, _) => ids.contains(id));

  @override
  Future<void> markStarred(String id, DateTime? at) async {
    if (at == null) {
      _starred.remove(id);
    } else {
      _starred[id] = at;
    }
  }

  @override
  Future<void> markArchived(String id, DateTime? at) async {
    if (at == null) {
      _archived.remove(id);
    } else {
      _archived[id] = at;
    }
  }

  @override
  Future<void> markDone(String id, DateTime? day) async {
    if (day == null) {
      _done.remove(id);
      if (_steps[id] case final step?) {
        _steps[id] = (
          id: step.id,
          courseId: step.courseId,
          position: step.position,
          payload: step.payload,
          done: null,
        );
      }
    } else {
      _done[id] = day;
    }
  }

  @override
  Stream<void> get remoteChanges => _remoteChanges.stream;
}
