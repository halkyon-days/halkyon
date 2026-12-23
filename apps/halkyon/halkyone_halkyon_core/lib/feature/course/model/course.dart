import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';

// A course orders studysets, a book's chapters by their tags, and steps of the
// person's own in stages the person names, steps of a stage needing others of
// it first (Halkyon's ADR 0079, A4). It is the person's alone and changes
// nothing in the studysets it names.

/// A stage of a course (A4): its id, made on the device that added it, and
/// its name; null for none, shown by its number.
final class const CourseStage({required final String id, final String? name})
    with Equatable {
  /// The same, named [name] (null or blank for none).
  CourseStage named(String? name) => CourseStage(
    id: id,
    name: name == null || name.trim().isEmpty ? null : name.trim(),
  );

  @override
  List<Object?> get props => [id, name];
}

/// A course's own content: its title, description and stages, in their
/// order, and as a studyset's card shows it (A5): its colour, by its
/// palette name, and a secondary title.
final class const CourseContent({
  required final String title,
  required final RichContent description,
  final List<CourseStage> stages = const [],

  /// Its colour's name in the palette; null for none.
  final String? colorName,

  /// What its card shows under its title; null for none.
  final String? secondaryTitle,
}) with Equatable {
  /// The same with [stages] in place of its own.
  CourseContent withStages(List<CourseStage> stages) => CourseContent(
    title: title,
    description: description,
    stages: stages,
    colorName: colorName,
    secondaryTitle: secondaryTitle,
  );

  @override
  List<Object?> get props => [
    title,
    description,
    stages,
    colorName,
    secondaryTitle,
  ];
}

/// What a course's step is: a studyset (D3) or a step of the person's own.
sealed class const StepSubject() with Equatable;

/// A studyset, by its id, with what of it the step studies: the cards of
/// [tag] alone (a book's chapter, ADR 0079, Q3) or every card, with its topics
/// or without, as a study button's focus.
final class const StudysetSubject({
  required final String studysetId,

  /// The tag whose cards alone the step studies; null for every card.
  final TagRef? tag,

  /// Whether the studyset's topics count too.
  final bool topics = true,
}) extends StepSubject {
  @override
  List<Object?> get props => [studysetId, tag, topics];
}

/// A step of the person's own: what applies what was learnt, or a
/// milestone, such as an exam on its [date].
final class const OwnSubject({
  required final String title,
  required final RichContent description,

  /// Its day, at midnight, local; null for none.
  final DateTime? date,
}) extends StepSubject {
  @override
  List<Object?> get props => [title, description, date];
}

/// A step's content: what it is, the steps of its stage it [needs] first,
/// by their ids, the day the person marked it [done] (D4), and its [stage],
/// by its id (A4).
final class const StepContent({
  required final StepSubject subject,
  final Set<String> needs = const {},

  /// The day it was marked done, at midnight, local; null while it isn't.
  final DateTime? done,

  /// The stage it stands in; null for one written before stages were the
  /// course's own, which stands where its needs put it.
  final String? stage,
}) with Equatable {
  /// The same with [needs] in place of its own.
  StepContent needing(Set<String> needs) =>
      StepContent(subject: subject, needs: needs, done: done, stage: stage);

  /// The same, done on [day], or not done for null.
  StepContent doneOn(DateTime? day) =>
      StepContent(subject: subject, needs: needs, done: day, stage: stage);

  /// The same in the stage [stage].
  StepContent inStage(String? stage) =>
      StepContent(subject: subject, needs: needs, done: done, stage: stage);

  /// The same, being [subject].
  StepContent being(StepSubject subject) =>
      StepContent(subject: subject, needs: needs, done: done, stage: stage);

  @override
  List<Object?> get props => [subject, needs, done, stage];
}

/// A step of the course [courseId].
final class const CourseStep({
  /// A UUID v7, made on the device that created it.
  required final String id,
  required final String courseId,

  /// Where it stands among its course's steps: a fractional index.
  required final String position,
  required final StepContent content,
}) with Equatable {
  /// The same step at [position].
  CourseStep at(String position) => CourseStep(
    id: id,
    courseId: courseId,
    position: position,
    content: content,
  );

  @override
  List<Object?> get props => [id, courseId, position, content];
}

/// Where a step stands in its course (D4).
enum CourseStepState() {
  /// Marked done by the person.
  done,

  /// Not done, every earlier stage done and every step of its stage it
  /// needs.
  open,

  /// Not done, an earlier stage or a step of its stage it needs not done
  /// yet.
  waiting,
}

/// A stage of a course with its steps, in their order.
typedef StagedSteps = ({CourseStage stage, List<CourseStep> steps});

/// A course with its [steps], in their order, and as the person has it
/// (A5): in a space of its own, perhaps shared, a favourite of theirs or
/// not.
final class Course({
  /// A UUID v7, made on the device that created it.
  required final String id,
  required final CourseContent content,
  List<CourseStep> steps = const [],

  /// The space it is in, whose owner made it; empty for none known.
  final String space = '',

  /// When the person made it one of their favourites; null for none.
  final DateTime? starredAt,

  /// When the person archived it, in UTC, theirs alone (A6); null while it
  /// is active.
  final DateTime? archivedAt,

  /// Whether someone besides the person is in its space.
  final bool shared = false,

  /// Whether the person only follows it there, a Viewer, changing nothing
  /// but their own marks.
  final bool viewOnly = false,

  /// Whether it is the person's: they own its space.
  final bool owned = true,
}) with Equatable {
  /// Its steps by their positions, ties by their ids.
  final List<CourseStep> steps = _ordered(steps);

  static List<CourseStep> _ordered(List<CourseStep> steps) {
    final ordered = [...steps]..sort(_byPosition);
    return List.unmodifiable(ordered);
  }

  static int _byPosition(CourseStep a, CourseStep b) =>
      switch (a.position.compareTo(b.position)) {
        0 => a.id.compareTo(b.id),
        final order => order,
      };

  late final _byId = {for (final step in steps) step.id: step};

  /// The step [id], or null for one not in this course.
  CourseStep? step(String id) => _byId[id];

  /// Whether the person archived it.
  bool get isArchived => archivedAt != null;

  /// How many of its steps are done.
  int get doneCount => steps.where((step) => step.content.done != null).length;

  /// Whether its stages are its own (A4), rather than worked out from the
  /// needs, as a course's made before.
  bool get hasOwnStages => content.stages.isNotEmpty;

  /// Its stages with their steps (A4): its own, each holding the steps that
  /// name it, a step naming none of them standing where its needs put it
  /// (in the stage as deep as it is, the last at most). Without stages of its
  /// own, they are worked out from the needs (D7): a step one stage after
  /// the latest step it needs, those needing nothing of the course in the
  /// first, unnamed, their ids `stage-1`, `stage-2`, … on every device alike.
  late final List<StagedSteps> stages = () {
    final depths = _depths(steps, (_) => true);
    if (!hasOwnStages) {
      final stages = <StagedSteps>[];
      for (final step in steps) {
        final depth = depths[step.id]!;
        while (stages.length <= depth) {
          stages.add((
            stage: CourseStage(id: 'stage-${stages.length + 1}'),
            steps: <CourseStep>[],
          ));
        }
        stages[depth].steps.add(step);
      }
      return [
        for (final (:stage, :steps) in stages)
          (stage: stage, steps: List<CourseStep>.unmodifiable(steps)),
      ];
    }
    final own = content.stages;
    final index = {for (final (i, stage) in own.indexed) stage.id: i};
    final held = [for (final _ in own) <CourseStep>[]];
    for (final step in steps) {
      final at =
          index[step.content.stage] ??
          math.min(depths[step.id]!, own.length - 1);
      held[at].add(step);
    }
    return [
      for (final (i, stage) in own.indexed)
        (stage: stage, steps: List<CourseStep>.unmodifiable(held[i])),
    ];
  }();

  late final _stageIndex = {
    for (final (index, (stage: _, :steps)) in stages.indexed)
      for (final step in steps) step.id: index,
  };

  /// The index of the stage the step [stepId] stands in; -1 for a step not
  /// in this course.
  int stageIndexOf(String stepId) => _stageIndex[stepId] ?? -1;

  /// Whether every step of the stage at [index] is done; an empty one is.
  bool stageDone(int index) =>
      stages[index].steps.every((step) => step.content.done != null);

  /// The first stage before [step]'s not done, or null once every one is.
  CourseStage? waitingStage(CourseStep step) {
    final at = stageIndexOf(step.id);
    for (var index = 0; index < at; index++) {
      if (!stageDone(index)) {
        return stages[index].stage;
      }
    }
    return null;
  }

  /// The steps of [step]'s stage it needs that are not done: none for an
  /// open or done step. A need on a step gone from the course, or standing
  /// in another stage, counts no more: the stages before are done first,
  /// and a step can't wait for a later one.
  Set<String> waitingOn(CourseStep step) {
    final at = stageIndexOf(step.id);
    return {
      for (final id in step.content.needs)
        if (_byId[id] case final needed?
            when needed.content.done == null && stageIndexOf(id) == at)
          id,
    };
  }

  /// Where [step] stands.
  CourseStepState stateOf(CourseStep step) => switch (step) {
    _ when step.content.done != null => CourseStepState.done,
    _ when waitingStage(step) == null && waitingOn(step).isEmpty =>
      CourseStepState.open,
    _ => CourseStepState.waiting,
  };

  /// The stage at [index]'s steps in columns (A4): a step one column after
  /// the latest step of its stage it needs, those needing none of it in the
  /// first; within a column in their order.
  List<List<CourseStep>> columnsOf(int index) {
    final held = stages[index].steps;
    final ids = {for (final step in held) step.id};
    final depths = _depths(held, ids.contains);
    final columns = <List<CourseStep>>[];
    for (final step in held) {
      final depth = depths[step.id]!;
      while (columns.length <= depth) {
        columns.add([]);
      }
      columns[depth].add(step);
    }
    return columns;
  }

  /// How deep each of [among] stands by the needs [counts]: one after the
  /// deepest step it needs, 0 for none. A cycle, refused where it would be
  /// made but possible after two devices each added a need, puts its steps
  /// as deep as they are first met.
  Map<String, int> _depths(
    List<CourseStep> among,
    bool Function(String id) counts,
  ) {
    final depth = <String, int>{};
    int depthOf(CourseStep step, Set<String> visiting) {
      if (depth[step.id] case final known?) {
        return known;
      }
      if (!visiting.add(step.id)) {
        return 0;
      }
      var deepest = -1;
      for (final id in step.content.needs) {
        if (_byId[id] case final needed? when counts(id)) {
          deepest = math.max(deepest, depthOf(needed, visiting));
        }
      }
      visiting.remove(step.id);
      return depth[step.id] = deepest + 1;
    }

    for (final step in among) {
      depthOf(step, {});
    }
    return depth;
  }

  /// Whether [stepId] needing [needs] would make a cycle: one of them is it,
  /// or needs it, however far.
  bool wouldCycle(String stepId, Set<String> needs) {
    final seen = <String>{};
    final pending = [...needs];
    while (pending.isNotEmpty) {
      final id = pending.removeLast();
      if (id == stepId) {
        return true;
      }
      if (seen.add(id)) {
        pending.addAll(_byId[id]?.content.needs ?? const {});
      }
    }
    return false;
  }

  /// The steps [stepId] may need, in their order: every other of its stage
  /// but those needing it, however far.
  List<CourseStep> mayNeed(String stepId) {
    final at = stageIndexOf(stepId);
    return [
      for (final step in at < 0 ? const <CourseStep>[] : stages[at].steps)
        if (!wouldCycle(stepId, {step.id})) step,
    ];
  }

  @override
  // ignore: leancode_lint/missing_equatable_props, _byId, stages and _stageIndex are worked out from content and steps
  List<Object?> get props => [
    id,
    content,
    steps,
    space,
    starredAt,
    archivedAt,
    shared,
    viewOnly,
    owned,
  ];
}
