import 'dart:async';
import 'dart:developer';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:halkyone_core/halkyone_core.dart'
    show SerialQueue, generateUuidV7;
import 'package:halkyone_halkyon_core/core/async/latest_value.dart';
import 'package:halkyone_halkyon_core/core/sync/fractional_position.dart';
import 'package:halkyone_halkyon_core/feature/course/data/course_gateway.dart';
import 'package:halkyone_halkyon_core/feature/course/data/course_payload.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';

/// The person's courses with their steps (Halkyon's ADR 0079): read from this
/// device, changed offline, synced with their other devices. A course changes
/// nothing in the studysets it names (D5).
///
/// A course or step written by a newer app is left out and never rewritten;
/// a step whose course is gone is left out.
///
/// Its stages are the course's own (A4). A course made before has them
/// worked out from the needs until its first change of stages, steps or
/// needs, which keeps them as they were ("pins" them: every device pins
/// alike) and takes away the needs between stages, which the stages
/// themselves make. `newId` makes a stage's id.
class CourseRepository(
  final CourseGateway _gateway, {
  String Function() newId = generateUuidV7,
}) {
  this {
    _subscription = _gateway.remoteChanges.listen((_) => unawaited(_refresh()));
  }

  final String Function() _newId = newId;

  late final _courses = LatestValue<List<Course>>(() => unawaited(_refresh()));
  late final StreamSubscription<void> _subscription;

  // Every read and write waits for the one before, so a change never reads
  // a half-done one, and an older read never overtakes a newer one.
  final _queue = SerialQueue();

  /// The courses now and after every change, local or synced, in the order
  /// they were made. A read that fails arrives as an error; the next change
  /// reads again.
  Stream<List<Course>> watch() => _courses.stream;

  /// The courses on this device right now, read once.
  Future<List<Course>> read() => _serially(_read);

  /// Makes a course, with one stage, unnamed, unless [content] has some,
  /// and returns its id. Throws an [ArgumentError] for a blank title.
  Future<String> create(CourseContent content) async {
    _titled(content.title);
    final staged = content.stages.isEmpty
        ? content.withStages([CourseStage(id: _newId())])
        : content;
    final id = await _serially(
      () => _gateway.insertCourse(encodeCoursePayload(staged)),
    );
    await _refresh();
    return id;
  }

  /// Changes the course [id]'s title and description, keeping its stages.
  /// Throws an [ArgumentError] for a blank title.
  Future<void> update(String id, CourseContent content) async {
    _titled(content.title);
    await _serially(() async {
      final course = await _courseOf(id);
      await _gateway.updateCourse(
        id,
        encodeCoursePayload(content.withStages(course.content.stages)),
      );
    });
    await _refresh();
  }

  /// Moves the person's own course [id] into the shared [space], just made
  /// for it (ADR 0084, D15), and returns its new id.
  Future<String> moveInto(String id, String space) async {
    final moved = await _serially(() => _gateway.moveInto(id, space));
    await _refresh();
    return moved;
  }

  /// Deletes the course [id] with its steps, for everyone it is shared
  /// with.
  Future<void> delete(String id) async {
    await _serially(() => _gateway.deleteCourse(id));
    await _refresh();
  }

  /// Makes the course [id] one of the person's favourites, or no longer one:
  /// theirs alone (A5).
  Future<void> star(String id, {required bool starred}) async {
    await _serially(
      () => _gateway.markStarred(id, starred ? clock.now().toUtc() : null),
    );
    await _refresh();
  }

  /// Archives the course [id], for the person alone (A6); its studysets
  /// stay where they are.
  Future<void> archive(String id) => _archive(id, clock.now().toUtc());

  /// Takes the course [id] out of the archive.
  Future<void> unarchive(String id) => _archive(id, null);

  Future<void> _archive(String id, DateTime? at) async {
    await _serially(() => _gateway.markArchived(id, at));
    await _refresh();
  }

  /// Adds a step of [subject] at the end of the course [courseId], needing
  /// [needs], in the stage [stage] (by default that of the steps it needs,
  /// else the last), and returns its id. Throws an [ArgumentError] for a
  /// course not on this device, a stage not of it, or a need on a step not
  /// of that stage.
  Future<String> addStep(
    String courseId,
    StepSubject subject, {
    Set<String> needs = const {},
    String? stage,
  }) async {
    final [id] = await _add(courseId, [subject], needs: needs, stage: stage);
    return id;
  }

  /// Adds a step for each of [chapters], tags of the studyset [studysetId],
  /// at the end of the course [courseId] in their order: the first needing
  /// [needs], each other the one before (ADR 0079, Q3), all in the stage
  /// [stage], as [addStep] puts one. Returns their ids.
  Future<List<String>> addChapters(
    String courseId,
    String studysetId,
    List<TagRef> chapters, {
    Set<String> needs = const {},
    String? stage,
  }) => _add(
    courseId,
    [
      for (final tag in chapters)
        StudysetSubject(studysetId: studysetId, tag: tag),
    ],
    needs: needs,
    stage: stage,
  );

  Future<List<String>> _add(
    String courseId,
    List<StepSubject> subjects, {
    required Set<String> needs,
    required String? stage,
  }) async {
    final ids = await _serially(() async {
      final course = await _pinned(await _courseOf(courseId));
      for (final id in needs) {
        if (course.step(id) == null) {
          throw ArgumentError.value(id, 'needs', 'is no step of the course');
        }
      }
      final into =
          stage ??
          switch (needs) {
            final needs when needs.isNotEmpty =>
              course.stages[course.stageIndexOf(needs.first)].stage.id,
            _ => course.content.stages.last.id,
          };
      _stageOf(course, into);
      for (final id in needs) {
        if (course.step(id)!.content.stage != into) {
          throw ArgumentError.value(id, 'needs', 'is of another stage');
        }
      }
      var position = lastPosition([
        for (final step in course.steps) step.position,
      ]);
      final ids = <String>[];
      var before = needs;
      for (final subject in subjects) {
        position = positionAmong([?position], 1);
        final id = await _gateway.insertStep(
          courseId,
          position,
          encodeStepPayload(
            StepContent(subject: subject, needs: before, stage: into),
          ),
        );
        ids.add(id);
        before = {id};
      }
      return ids;
    });
    await _refresh();
    return ids;
  }

  /// Changes what the step [stepId] is, keeping its needs, its mark and its
  /// stage.
  Future<void> updateSubject(String stepId, StepSubject subject) =>
      _change(stepId, (step, _) => step.content.being(subject));

  /// Makes the step [stepId] need [needs], steps of its course. Throws an
  /// [ArgumentError] for a need that would make a cycle or isn't of the
  /// course (D3).
  Future<void> setNeeds(String stepId, Set<String> needs) => _change(
    stepId,
    pin: true,
    (step, course) {
      for (final id in needs) {
        if (course.step(id) == null) {
          throw ArgumentError.value(id, 'needs', 'is no step of the course');
        }
        if (course.stageIndexOf(id) != course.stageIndexOf(stepId)) {
          throw ArgumentError.value(id, 'needs', 'is of another stage');
        }
      }
      if (course.wouldCycle(stepId, needs)) {
        throw ArgumentError.value(needs, 'needs', 'would make a cycle');
      }
      return step.content.needing(needs);
    },
  );

  /// Marks the step [stepId] done on [day]'s date (D4), for the person
  /// alone (A5).
  Future<void> markDone(String stepId, DateTime day) =>
      _mark(stepId, DateTime(day.year, day.month, day.day));

  /// Takes the step [stepId]'s mark away.
  Future<void> unmarkDone(String stepId) => _mark(stepId, null);

  Future<void> _mark(String stepId, DateTime? day) async {
    await _serially(() async {
      await _stepOf(stepId);
      await _gateway.markDone(stepId, day);
    });
    await _refresh();
  }

  /// Moves the step [stepId] to [index] among its course's other steps.
  Future<void> move(String stepId, int index) async {
    await _serially(() async {
      final (step, course) = await _stepOf(stepId);
      await _place(course, stepId, step.content, index);
    });
    await _refresh();
  }

  /// Moves the step [stepId] into the stage [stageId], at [slot] among the
  /// steps there (at their end by default). Moved to another stage, it
  /// needs none of the stage it left any more, nor does any step there need
  /// it. Throws an [ArgumentError] for a stage not of its course.
  Future<void> moveToStage(String stepId, String stageId, {int? slot}) async {
    await _serially(() async {
      final (_, read) = await _stepOf(stepId);
      final course = await _pinned(read);
      final step = course.step(stepId)!;
      final into = course.stages.indexWhere((s) => s.stage.id == stageId);
      _stageOf(course, stageId);
      final from = course.stageIndexOf(stepId);
      var content = step.content.inStage(stageId);
      if (into != from) {
        final there = {for (final s in course.stages[into].steps) s.id};
        content = content.needing(step.content.needs.intersection(there));
        for (final other in course.stages[from].steps) {
          if (other.content.needs.contains(stepId)) {
            await _write(
              other,
              other.content.needing({...other.content.needs}..remove(stepId)),
            );
          }
        }
      }
      final mates = [
        for (final s in course.stages[into].steps)
          if (s.id != stepId) s,
      ];
      if (mates.isEmpty) {
        await _write(step, content);
        return;
      }
      final others = [
        for (final s in course.steps)
          if (s.id != stepId) s,
      ];
      final at = slot ?? mates.length;
      await _place(
        course,
        stepId,
        content,
        at < mates.length
            ? others.indexOf(mates[math.max(0, at)])
            : others.indexOf(mates.last) + 1,
      );
    });
    await _refresh();
  }

  /// Adds a stage to the course [courseId], named [name] (none for null),
  /// at [at] among its stages (at their end by default), and returns its id.
  Future<String> addStage(String courseId, {String? name, int? at}) async {
    final id = _newId();
    await _changeStages(courseId, (stages) {
      final stage = CourseStage(id: id).named(name);
      stages.insert((at ?? stages.length).clamp(0, stages.length), stage);
    });
    return id;
  }

  /// Names the stage [stageId] of the course [courseId] [name]; blank for
  /// none.
  Future<void> renameStage(String courseId, String stageId, String name) =>
      _changeStages(courseId, (stages) {
        final at = stages.indexWhere((stage) => stage.id == stageId);
        if (at < 0) {
          throw ArgumentError.value(stageId, 'stageId', 'is no stage here');
        }
        stages[at] = stages[at].named(name);
      });

  /// Moves the stage [stageId] of the course [courseId] to [index] among
  /// its stages.
  Future<void> moveStage(String courseId, String stageId, int index) =>
      _changeStages(courseId, (stages) {
        final at = stages.indexWhere((stage) => stage.id == stageId);
        if (at < 0) {
          throw ArgumentError.value(stageId, 'stageId', 'is no stage here');
        }
        final stage = stages.removeAt(at);
        stages.insert(index.clamp(0, stages.length), stage);
      });

  /// Removes the stage [stageId] of the course [courseId], its steps going
  /// to the stage before (the first's to the one after), and returns the
  /// course as it was, for [restore]. Throws an [ArgumentError] for its only
  /// stage or a stage not of it.
  Future<Course> removeStage(String courseId, String stageId) async {
    final before = await _serially(() async {
      final course = await _pinned(await _courseOf(courseId));
      final stages = course.content.stages;
      final at = stages.indexWhere((stage) => stage.id == stageId);
      if (at < 0) {
        throw ArgumentError.value(stageId, 'stageId', 'is no stage here');
      }
      if (stages.length == 1) {
        throw ArgumentError.value(stageId, 'stageId', 'is the only stage');
      }
      final into = stages[at > 0 ? at - 1 : 1].id;
      for (final step in course.stages[at].steps) {
        await _write(step, step.content.inStage(into));
      }
      await _gateway.updateCourse(
        courseId,
        encodeCoursePayload(
          course.content.withStages([...stages]..removeAt(at)),
        ),
      );
      return course;
    });
    await _refresh();
    return before;
  }

  /// Puts [course] back as it was, its stages and the steps it held: those
  /// added since stay, those removed since stay removed.
  Future<void> restore(Course course) async {
    await _serially(() async {
      final now = await _courseOf(course.id);
      await _gateway.updateCourse(
        course.id,
        encodeCoursePayload(course.content),
      );
      for (final step in course.steps) {
        if (now.step(step.id) case final current? when current != step) {
          await _gateway.updateStep(
            step.id,
            position: step.position,
            payload: encodeStepPayload(step.content),
          );
        }
      }
    });
    await _refresh();
  }

  /// Removes the step [stepId], taking it out of the needs of its course's
  /// other steps.
  Future<void> removeStep(String stepId) async {
    await _serially(() async {
      final (_, course) = await _stepOf(stepId);
      for (final other in course.steps) {
        if (other.content.needs.contains(stepId)) {
          await _gateway.updateStep(
            other.id,
            position: other.position,
            payload: encodeStepPayload(
              other.content.needing({...other.content.needs}..remove(stepId)),
            ),
          );
        }
      }
      await _gateway.deleteSteps({stepId});
    });
    await _refresh();
  }

  /// Stops following the gateway's changes and closes [watch].
  Future<void> dispose() async {
    await _subscription.cancel();
    await _courses.close();
  }

  /// Changes the step [stepId] as [change] has it, its course [pin]ned
  /// first where the change concerns its stages.
  Future<void> _change(
    String stepId,
    StepContent Function(CourseStep step, Course course) change, {
    bool pin = false,
  }) async {
    await _serially(() async {
      final (_, read) = await _stepOf(stepId);
      final course = pin ? await _pinned(read) : read;
      final step = course.step(stepId)!;
      await _write(step, change(step, course));
    });
    await _refresh();
  }

  /// Changes the course [courseId]'s stages as [change] has them.
  Future<void> _changeStages(
    String courseId,
    void Function(List<CourseStage> stages) change,
  ) async {
    await _serially(() async {
      final course = await _pinned(await _courseOf(courseId));
      final stages = [...course.content.stages];
      change(stages);
      await _gateway.updateCourse(
        courseId,
        encodeCoursePayload(course.content.withStages(stages)),
      );
    });
    await _refresh();
  }

  /// [course] with stages of its own: as they are where it has some, else
  /// written as they were worked out from the needs, every step in its
  /// stage and needing none of another's, or one stage for a course
  /// without steps.
  Future<Course> _pinned(Course course) async {
    if (course.hasOwnStages) {
      return course;
    }
    final stages = [
      for (final (:stage, steps: _) in course.stages) stage,
    ];
    final content = course.content.withStages(
      stages.isEmpty ? [CourseStage(id: _newId())] : stages,
    );
    await _gateway.updateCourse(course.id, encodeCoursePayload(content));
    final steps = <CourseStep>[];
    for (final (:stage, steps: held) in course.stages) {
      final ids = {for (final step in held) step.id};
      for (final step in held) {
        final pinned = step.content
            .inStage(stage.id)
            .needing(step.content.needs.intersection(ids));
        await _write(step, pinned);
        steps.add(
          CourseStep(
            id: step.id,
            courseId: step.courseId,
            position: step.position,
            content: pinned,
          ),
        );
      }
    }
    return Course(
      id: course.id,
      content: content,
      steps: steps,
      space: course.space,
      starredAt: course.starredAt,
      archivedAt: course.archivedAt,
      shared: course.shared,
      viewOnly: course.viewOnly,
      owned: course.owned,
    );
  }

  /// Places the step [stepId], being [content], at [index] among [course]'s
  /// other steps.
  Future<void> _place(
    Course course,
    String stepId,
    StepContent content,
    int index,
  ) async {
    final others = [
      for (final other in course.steps)
        if (other.id != stepId) (id: other.id, position: other.position),
    ];
    for (final MapEntry(key: id, value: position) in placeAmong(
      others,
      index,
      stepId,
    ).entries) {
      await _gateway.updateStep(
        id,
        position: position,
        payload: encodeStepPayload(
          id == stepId ? content : course.step(id)!.content,
        ),
      );
    }
  }

  Future<void> _write(CourseStep step, StepContent content) =>
      _gateway.updateStep(
        step.id,
        position: step.position,
        payload: encodeStepPayload(content),
      );

  /// The stage [stageId] of [course]; throws an [ArgumentError] for one not
  /// of it.
  static CourseStage _stageOf(Course course, String stageId) =>
      course.content.stages.firstWhere(
        (stage) => stage.id == stageId,
        orElse: () =>
            throw ArgumentError.value(stageId, 'stageId', 'is no stage here'),
      );

  Future<Course> _courseOf(String courseId) async {
    for (final course in await _read()) {
      if (course.id == courseId) {
        return course;
      }
    }
    throw ArgumentError.value(courseId, 'courseId', 'is no course here');
  }

  Future<(CourseStep, Course)> _stepOf(String stepId) async {
    for (final course in await _read()) {
      if (course.step(stepId) case final step?) {
        return (step, course);
      }
    }
    throw ArgumentError.value(stepId, 'stepId', 'is no step here');
  }

  static void _titled(String title) {
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'is blank');
    }
  }

  Future<List<Course>> _read() async {
    final steps = <String, List<CourseStep>>{};
    for (final row in await _gateway.steps()) {
      try {
        (steps[row.courseId] ??= []).add(
          CourseStep(
            id: row.id,
            courseId: row.courseId,
            position: row.position,
            content: decodeStepPayload(row.payload).doneOn(row.done),
          ),
        );
      } on FormatException {
        // a newer app's: left out, never rewritten
      }
    }
    final sharing = await _gateway.sharing();
    final courses = <Course>[];
    for (final row in await _gateway.courses()) {
      try {
        courses.add(
          Course(
            id: row.id,
            content: decodeCoursePayload(row.payload),
            steps: steps[row.id] ?? const [],
            space: row.space,
            starredAt: row.starredAt,
            archivedAt: row.archivedAt,
            shared: sharing.containsKey(row.id),
            viewOnly: sharing[row.id]?.viewOnly ?? false,
            owned: sharing[row.id]?.owned ?? true,
          ),
        );
      } on FormatException {
        // a newer app's: left out, never rewritten
      }
    }
    return courses..sort((a, b) => a.id.compareTo(b.id));
  }

  /// Runs [action] once everything before it is done.
  Future<T> _serially<T>(Future<T> Function() action) => _queue.run(action);

  /// The refresh waiting in the queue, not started yet: changes meanwhile
  /// wait for it rather than each reading everything again.
  Future<void>? _waitingRefresh;

  Future<void> _refresh() => _waitingRefresh ??= _serially(() async {
    // Started: what changes from now on needs a refresh of its own.
    _waitingRefresh = null;
    // Nobody following: whoever starts to has them read.
    if (_courses.isClosed || !_courses.hasListener) {
      return;
    }
    try {
      final courses = await _read();
      if (!_courses.isClosed) {
        _courses.add(courses);
      }
    } on Object catch (error, st) {
      log('Reading courses failed', name: 'Courses', error: error);
      if (!_courses.isClosed) {
        _courses.addError(error, st);
      }
    }
  });
}
