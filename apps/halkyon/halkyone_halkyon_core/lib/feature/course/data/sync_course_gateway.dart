import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/feature/course/data/course_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [CourseGateway] on the person's local database, which the sync engine
/// keeps in step with their other devices (ADR 0079; ADR 0084, D15). A
/// course is made in the person's own space, offline, sealed with their
/// personal key as their tags are; sharing moves it into a space of its own
/// ([moveInto]), sealed from then on with that space's key. A favourite,
/// the archive (A6) and a step's done are rows of the person's own wherever
/// the course is, so no other member sees them and a Viewer has theirs too.
/// A course or step that doesn't open here is left out, so nothing here
/// writes over it.
class SyncCourseGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncRequests _sync,
  final Privacy _privacy,
  final SpaceWrites _writes,

  /// The person, whose own space has their account's id.
  final String _person, {

  /// The shared spaces someone else owns, as this device last heard: the
  /// sync engine knows who writes in a space, not whose it is.
  required final Set<String> Function() _othersOwn,

  /// Deletes a shared space on the instance, for everyone in it.
  required final Future<void> Function(String space) _deleteSpace,
}) implements CourseGateway {
  /// Courses whose space was deleted from here, left out until a sync takes
  /// their rows.
  final _gone = <String>{};

  /// The shared space of each of [courses], null for the person's own.
  Future<Map<String, String?>> _spacesOf(
    Iterable<protocol.UuidValue> courses,
  ) async => {
    for (final MapEntry(key: space, value: ids) in (await _writes.spacesOf(
      protocol.Course.t,
      courses,
    )).entries)
      for (final id in ids) id.uuid: space,
  };

  @override
  Future<List<CourseRow>> courses() async {
    await _privacy.keys.refresh();
    final courses = [
      for (final course in await protocol.Course.db.find(_db))
        if (!_gone.contains(course.id!.uuid)) course,
    ];
    final spaces = await _spacesOf([for (final course in courses) course.id!]);
    final opened = await _privacy.openItems([
      for (final course in courses)
        _courseToOpen(course, spaces[course.id!.uuid]),
    ]);
    final starred = <String, DateTime>{};
    for (final mark in await protocol.CourseFavourite.db.find(_db)) {
      _latest(starred, mark.courseId.uuid, mark.starredAt.toUtc());
    }
    final archived = <String, DateTime>{};
    for (final mark in await protocol.CourseArchived.db.find(_db)) {
      _latest(archived, mark.courseId.uuid, mark.archivedAt.toUtc());
    }
    return [
      for (final (index, course) in courses.indexed)
        if (opened[index] case Readable(:final payload))
          (
            id: course.id!.uuid,
            space: spaces[course.id!.uuid] ?? _person,
            payload: payload,
            starredAt: starred[course.id!.uuid],
            archivedAt: archived[course.id!.uuid],
          ),
    ];
  }

  @override
  Future<List<StepRow>> steps() async {
    await _privacy.keys.refresh();
    final steps = [
      for (final step in await protocol.CourseStep.db.find(_db))
        if (!_gone.contains(step.courseId.uuid)) step,
    ];
    final spaces = await _spacesOf({for (final step in steps) step.courseId});
    final opened = await _privacy.openItems([
      for (final step in steps) _stepToOpen(step, spaces[step.courseId.uuid]),
    ]);
    final done = <String, DateTime>{};
    for (final mark in await protocol.CourseStepDone.db.find(_db)) {
      _latest(done, mark.stepId.uuid, mark.day.toUtc());
    }
    return [
      for (final (index, step) in steps.indexed)
        if (opened[index] case Readable(:final payload))
          (
            id: step.id!.uuid,
            courseId: step.courseId.uuid,
            position: step.position,
            payload: payload,
            done: switch (done[step.id!.uuid]) {
              final at? => DateTime(at.year, at.month, at.day),
              null => null,
            },
          ),
    ];
  }

  /// Keeps [at] for [id] in [marks] where it is later than what they have:
  /// two devices marking at once make two rows.
  static void _latest(Map<String, DateTime> marks, String id, DateTime at) =>
      marks.update(
        id,
        (seen) => at.isAfter(seen) ? at : seen,
        ifAbsent: () => at,
      );

  ItemToOpen _courseToOpen(protocol.Course course, String? space) => (
    envelope: (
      keyId: course.keyId,
      nonce: course.nonce,
      payload: course.payload,
    ),
    table: 'course',
    id: course.id!.uuid,
    bound: '',
    item: _item(course.id!.uuid),
    treeKey: _privacy.keyReadIn(space),
    protected: _privacy.personalProtected,
    column: 'payload',
  );

  ItemToOpen _stepToOpen(protocol.CourseStep step, String? space) => (
    envelope: (keyId: step.keyId, nonce: step.nonce, payload: step.payload),
    table: 'course_step',
    id: step.id!.uuid,
    // Bound to its course, so the instance can't show it in another.
    bound: _item(step.courseId.uuid),
    item: _item(step.courseId.uuid),
    treeKey: _privacy.keyReadIn(space),
    protected: _privacy.personalProtected,
    column: 'payload',
  );

  /// What a course and its steps are to [Privacy]: one item, so that they
  /// keep one key.
  static String _item(String courseId) => 'course:$courseId';

  @override
  Future<Map<String, CourseSharing>> sharing() async {
    final spaces = await _spacesOf([
      for (final course in await protocol.Course.db.find(_db))
        if (!_gone.contains(course.id!.uuid)) course.id!,
    ]);
    final readOnly = await _privacy.spaces?.readOnlySpaces() ?? const {};
    final othersOwn = _othersOwn();
    return {
      for (final MapEntry(key: id, value: space) in spaces.entries)
        if (space != null)
          id: (
            space: space,
            viewOnly: readOnly.contains(space),
            owned: !othersOwn.contains(space),
          ),
    };
  }

  /// The course [id] with its shared space, its key learnt from its row, or
  /// null for none here.
  Future<({protocol.Course course, String? space})?> _find(String id) async {
    final course = await protocol.Course.db.findById(_db, _uuid(id));
    if (course == null || _gone.contains(id)) {
      return null;
    }
    await _privacy.keys.refresh();
    final space = (await _spacesOf([course.id!]))[id];
    await _privacy.openItems([_courseToOpen(course, space)]);
    return (course: course, space: space);
  }

  protocol.Course _sealedCourse(
    protocol.UuidValue id,
    ByteData payload,
    String? keyId,
  ) {
    final sealed = _privacy.seal(
      payload,
      keyId: keyId,
      table: 'course',
      id: id.uuid,
      bound: '',
      item: _item(id.uuid),
    );
    return protocol.Course(
      id: id,
      keyId: sealed.keyId,
      nonce: sealed.nonce,
      payload: sealed.payload,
    );
  }

  protocol.CourseStep _sealedStep(
    protocol.UuidValue id,
    protocol.UuidValue courseId,
    String position,
    ByteData payload,
    String? keyId,
  ) {
    final sealed = _privacy.seal(
      payload,
      keyId: keyId,
      table: 'course_step',
      id: id.uuid,
      bound: _item(courseId.uuid),
      item: _item(courseId.uuid),
    );
    return protocol.CourseStep(
      id: id,
      courseId: courseId,
      position: position,
      keyId: sealed.keyId,
      nonce: sealed.nonce,
      payload: sealed.payload,
    );
  }

  @override
  Future<String> insertCourse(ByteData payload) async {
    final id = Privacy.newId();
    final course = _sealedCourse(
      id,
      payload,
      await _privacy.keyOfCourse(id.uuid, space: null),
    );
    await _writes.inSpace(
      null,
      (transaction) =>
          protocol.Course.db.insertRow(_db, course, transaction: transaction),
    );
    _sync.requestSync();
    return id.uuid;
  }

  @override
  Future<void> updateCourse(String id, ByteData payload) async {
    final found = await _find(id);
    if (found == null) {
      return;
    }
    final row = _sealedCourse(
      found.course.id!,
      payload,
      await _privacy.keyOfCourse(id, space: found.space),
    );
    await _writes.inSpace(
      found.space,
      (transaction) =>
          protocol.Course.db.updateRow(_db, row, transaction: transaction),
    );
    _sync.requestSync();
  }

  /// Deletes the person's own course with its steps; a shared one with its
  /// space, for everyone in it, its owner's alone to do (a [StateError] for
  /// anyone else, who leaves it instead). The person's marks go with it.
  @override
  Future<void> deleteCourse(String id) async {
    final found = await _find(id);
    if (found == null) {
      return;
    }
    final steps = await _stepsOf(found.course.id!);
    if (found.space case final space?) {
      if (_othersOwn().contains(space)) {
        throw StateError("Someone else's course is left, not deleted");
      }
      await _deleteSpace(space);
      _gone.add(id);
    }
    await _writes.inSpace(null, (transaction) async {
      if (found.space == null) {
        await _deleteRows(found.course.id!, transaction);
      }
      await protocol.CourseFavourite.db.deleteWhere(
        _db,
        where: (t) => t.courseId.equals(found.course.id),
        transaction: transaction,
      );
      await protocol.CourseArchived.db.deleteWhere(
        _db,
        where: (t) => t.courseId.equals(found.course.id),
        transaction: transaction,
      );
      await _deleteDone({for (final step in steps) step.id!}, transaction);
    });
    _sync.requestSync();
  }

  Future<List<protocol.CourseStep>> _stepsOf(protocol.UuidValue courseId) =>
      protocol.CourseStep.db.find(
        _db,
        where: (t) => t.courseId.equals(courseId),
      );

  Future<void> _deleteRows(
    protocol.UuidValue courseId,
    Transaction transaction,
  ) async {
    await protocol.CourseStep.db.deleteWhere(
      _db,
      where: (t) => t.courseId.equals(courseId),
      transaction: transaction,
    );
    await protocol.Course.db.deleteWhere(
      _db,
      where: (t) => t.id.equals(courseId),
      transaction: transaction,
    );
  }

  Future<void> _deleteDone(
    Set<protocol.UuidValue> steps,
    Transaction transaction,
  ) async {
    await protocol.CourseStepDone.db.deleteWhere(
      _db,
      where: (t) => t.stepId.inSet(steps),
      transaction: transaction,
    );
  }

  @override
  Future<String> insertStep(
    String courseId,
    String position,
    ByteData payload,
  ) async {
    final found = await _find(courseId);
    if (found == null) {
      throw ArgumentError.value(courseId, 'courseId', 'is no course here');
    }
    final step = _sealedStep(
      Privacy.newId(),
      found.course.id!,
      position,
      payload,
      await _privacy.keyOfCourse(courseId, space: found.space),
    );
    await _writes.inSpace(
      found.space,
      (transaction) =>
          protocol.CourseStep.db.insertRow(_db, step, transaction: transaction),
    );
    _sync.requestSync();
    return step.id!.uuid;
  }

  @override
  Future<void> updateStep(
    String id, {
    required String position,
    required ByteData payload,
  }) async {
    final step = await protocol.CourseStep.db.findById(_db, _uuid(id));
    final found = step == null ? null : await _find(step.courseId.uuid);
    if (step == null || found == null) {
      return;
    }
    final row = _sealedStep(
      step.id!,
      step.courseId,
      position,
      payload,
      await _privacy.keyOfCourse(step.courseId.uuid, space: found.space),
    );
    await _writes.inSpace(
      found.space,
      // Only the named columns change (ADR 0001, rule 1).
      (transaction) => protocol.CourseStep.db.updateRow(
        _db,
        row,
        columns: (t) => [t.position, t.keyId, t.nonce, t.payload],
        transaction: transaction,
      ),
    );
    _sync.requestSync();
  }

  @override
  Future<void> deleteSteps(Set<String> ids) async {
    if (ids.isEmpty) {
      return;
    }
    final steps = {for (final id in ids) _uuid(id)};
    await _writes.forRows(
      protocol.CourseStep.t,
      steps,
      (transaction, steps) => protocol.CourseStep.db.deleteWhere(
        _db,
        where: (t) => t.id.inSet(steps),
        transaction: transaction,
      ),
    );
    await _writes.inSpace(
      null,
      (transaction) => _deleteDone(steps, transaction),
    );
    _sync.requestSync();
  }

  @override
  Future<void> markStarred(String id, DateTime? at) async {
    final course = _uuid(id);
    await _writes.inSpace(null, (transaction) async {
      await protocol.CourseFavourite.db.deleteWhere(
        _db,
        where: (t) => t.courseId.equals(course),
        transaction: transaction,
      );
      if (at != null) {
        await protocol.CourseFavourite.db.insertRow(
          _db,
          protocol.CourseFavourite(courseId: course, starredAt: at.toUtc()),
          transaction: transaction,
        );
      }
    });
    _sync.requestSync();
  }

  @override
  Future<void> markArchived(String id, DateTime? at) async {
    final course = _uuid(id);
    await _writes.inSpace(null, (transaction) async {
      await protocol.CourseArchived.db.deleteWhere(
        _db,
        where: (t) => t.courseId.equals(course),
        transaction: transaction,
      );
      if (at != null) {
        await protocol.CourseArchived.db.insertRow(
          _db,
          protocol.CourseArchived(courseId: course, archivedAt: at.toUtc()),
          transaction: transaction,
        );
      }
    });
    _sync.requestSync();
  }

  @override
  Future<void> markDone(String id, DateTime? day) async {
    final step = _uuid(id);
    await _writes.inSpace(null, (transaction) async {
      await _deleteDone({step}, transaction);
      if (day != null) {
        await protocol.CourseStepDone.db.insertRow(
          _db,
          protocol.CourseStepDone(
            stepId: step,
            day: DateTime.utc(day.year, day.month, day.day),
          ),
          transaction: transaction,
        );
      }
    });
    _sync.requestSync();
  }

  /// Moves the person's own course [id] into the shared [space], just made
  /// for it and its key open here: a row never changes space, so the course
  /// and its steps are written there under new ids, sealed with the space's
  /// key, the steps' needs and the person's marks following, and the old
  /// ones deleted, all in one commit. Returns the new id. Throws an
  /// [ArgumentError] for a course not here or shared already, a [StateError]
  /// where a step doesn't open here, as moving would lose it, and
  /// [PrivacyRefused] without the space's key, nothing written.
  @override
  Future<String> moveInto(String id, String space) async {
    final found = await _find(id);
    if (found == null || found.space != null) {
      throw ArgumentError.value(id, 'id', "is no course of the person's own");
    }
    final oldCourse = found.course;
    final oldSteps = await _stepsOf(oldCourse.id!);
    final opened = [
      for (final each in await _privacy.openItems([
        _courseToOpen(oldCourse, null),
        for (final step in oldSteps) _stepToOpen(step, null),
      ]))
        switch (each) {
          Readable(:final payload) => payload,
          Locked() => throw StateError("The course doesn't open whole here"),
        },
    ];
    final courseId = Privacy.newId();
    final key = await _privacy.keyOfCourse(courseId.uuid, space: space);
    final stepIds = {
      for (final step in oldSteps) step.id!.uuid: Privacy.newId(),
    };
    final course = _sealedCourse(courseId, opened.first, key);
    final steps = [
      for (final (index, step) in oldSteps.indexed)
        _sealedStep(
          stepIds[step.id!.uuid]!,
          courseId,
          step.position,
          _renamed(opened[index + 1], stepIds),
          key,
        ),
    ];
    final starred = await protocol.CourseFavourite.db.find(
      _db,
      where: (t) => t.courseId.equals(oldCourse.id),
    );
    final archived = await protocol.CourseArchived.db.find(
      _db,
      where: (t) => t.courseId.equals(oldCourse.id),
    );
    final done = await protocol.CourseStepDone.db.find(
      _db,
      where: (t) => t.stepId.inSet({for (final step in oldSteps) step.id!}),
    );
    await _writes.inSpaces({space, null}, (transaction, into) async {
      if (into != null) {
        await protocol.Course.db.insertRow(
          _db,
          course,
          transaction: transaction,
        );
        await protocol.CourseStep.db.insert(
          _db,
          steps,
          transaction: transaction,
        );
        return;
      }
      await protocol.CourseFavourite.db.update(
        _db,
        [for (final mark in starred) mark.copyWith(courseId: courseId)],
        transaction: transaction,
      );
      await protocol.CourseArchived.db.update(
        _db,
        [for (final mark in archived) mark.copyWith(courseId: courseId)],
        transaction: transaction,
      );
      await protocol.CourseStepDone.db.update(
        _db,
        [
          for (final mark in done)
            mark.copyWith(stepId: stepIds[mark.stepId.uuid]),
        ],
        transaction: transaction,
      );
      await _deleteRows(oldCourse.id!, transaction);
    });
    _sync.requestSync();
    return courseId.uuid;
  }

  /// [payload] with every step it names by one of [ids]' old ids named by
  /// its new one, everything else kept, what a newer app wrote too.
  static ByteData _renamed(
    ByteData payload,
    Map<String, protocol.UuidValue> ids,
  ) {
    Object? renamed(Object? json) => switch (json) {
      final String text => ids[text]?.uuid ?? text,
      final List<Object?> list => [for (final each in list) renamed(each)],
      final Map<String, Object?> map => {
        for (final MapEntry(:key, :value) in map.entries) key: renamed(value),
      },
      _ => json,
    };
    return ByteData.sublistView(
      utf8.encode(
        jsonEncode(
          renamed(jsonDecode(utf8.decode(Uint8List.sublistView(payload)))),
        ),
      ),
    );
  }

  /// The course in the shared [space]; null while none has arrived.
  Future<String?> courseIn(String space) async {
    final spaces = await _spacesOf([
      for (final course in await protocol.Course.db.find(_db)) course.id!,
    ]);
    return [
      for (final MapEntry(key: id, value: of) in spaces.entries)
        if (of == space && !_gone.contains(id)) id,
    ].firstOrNull;
  }

  @override
  Stream<void> get remoteChanges => _sync.merges;

  static protocol.UuidValue _uuid(String id) =>
      protocol.UuidValue.withValidation(id);
}
