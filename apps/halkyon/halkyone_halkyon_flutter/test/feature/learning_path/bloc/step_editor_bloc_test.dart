import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_step_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/save_status.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/bloc/step_editor_bloc.dart';

void main() {
  late FakeLearningPathGateway gateway;
  late LearningPathRepository paths;
  late String pathId;
  late ({String stepId, String revisionId}) created;
  StepEditorBloc? bloc;

  const choice = SingleChoice(options: ['は', 'が'], correct: 0);

  StepContent step(String title, [Exercise? exercise = choice]) =>
      StepContent.empty(StepKind.singleChoice)
          .withField(StepField.title, title)
          .withField(StepField.exercise, exercise);

  setUp(() async {
    gateway = FakeLearningPathGateway();
    paths = LearningPathRepository(gateway);
    pathId = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    created = await paths.createStep(
      pathId,
      StepKind.singleChoice,
      step('Which marks the topic?'),
    );
  });
  tearDown(() async {
    await bloc?.close();
    bloc = null;
    await paths.dispose();
  });

  StepEditorBloc open({Duration idle = const Duration(milliseconds: 20)}) =>
      bloc = StepEditorBloc(paths, pathId, created.stepId, idleSave: idle)
        ..add(const StepEditorEventStarted());

  Future<StepEditorState> until(bool Function(StepEditorState) test) {
    if (test(bloc!.state)) {
      return Future.value(bloc!.state);
    }
    return bloc!.stream.firstWhere(test);
  }

  Future<StepContent> stored() async =>
      (await paths.stepsOf(pathId)).single.content;

  test('opens the step of its kind with its content', () async {
    open();

    final state = await until((s) => s.loaded);

    expect(state.kind, StepKind.singleChoice);
    expect(state.content, step('Which marks the topic?'));
  });

  test('saves after a pause, each save on the one before', () async {
    open();
    await until((s) => s.loaded);

    bloc!.add(const StepEditorEventChanged(StepField.title, 'は or が?'));
    await until((s) => s.status == EditorSaveStatus.saved);
    bloc!.add(
      const StepEditorEventChanged(
        StepField.exercise,
        SingleChoice(options: ['は', 'が', 'を'], correct: 0),
      ),
    );
    await until(
      (s) =>
          s.status == EditorSaveStatus.saved &&
          s.saved.exercise ==
              const SingleChoice(options: ['は', 'が', 'を'], correct: 0),
    );

    expect(gateway.written[1].parents, {gateway.written[0].id});
    expect(gateway.written[2].parents, {gateway.written[1].id});
    expect((await stored()).title, 'は or が?');
  });

  test('closing saves what is unsaved', () async {
    open(idle: const Duration(hours: 1));
    await until((s) => s.loaded);
    bloc!.add(const StepEditorEventChanged(StepField.title, 'は or が?'));
    await until((s) => s.status == EditorSaveStatus.editing);

    await bloc!.close();

    expect((await stored()).title, 'は or が?');
  });

  test("leaves the person's unsaved change alone when another device "
      'changes the step, and the save merges with it', () async {
    open(idle: const Duration(hours: 1));
    await until((s) => s.loaded);
    bloc!.add(const StepEditorEventChanged(StepField.title, 'は or が?'));
    await until((s) => s.status == EditorSaveStatus.editing);

    const fixed = SingleChoice(options: ['は', 'が', 'を'], correct: 0);
    gateway.receiveRemoteRevision(
      id: 'srev-9000',
      stepId: created.stepId,
      parents: {created.revisionId},
      payload: encodeStepPayload(step('Which marks the topic?', fixed)),
    );
    await until((s) => s.saved.exercise == fixed);
    bloc!.add(const StepEditorEventSaveRequested());
    await until((s) => s.content.exercise == fixed);

    expect(await stored(), step('は or が?', fixed));
  });

  test('an exercise both changed is a conflict: read-only until a version '
      'is kept, which settles it', () async {
    open(idle: const Duration(hours: 1));
    await until((s) => s.loaded);
    const mine = SingleChoice(options: ['は', 'が'], correct: 1);
    const theirs = SingleChoice(options: ['は', 'が', 'を'], correct: 0);
    bloc!.add(const StepEditorEventChanged(StepField.exercise, mine));
    await until((s) => s.status == EditorSaveStatus.editing);
    gateway.receiveRemoteRevision(
      id: 'srev-9000',
      stepId: created.stepId,
      parents: {created.revisionId},
      payload: encodeStepPayload(step('Which marks the topic?', theirs)),
    );
    await until((s) => s.saved.exercise == theirs);
    bloc!.add(const StepEditorEventSaveRequested());
    final conflicted = await until((s) => s.unresolved.isNotEmpty);
    expect(conflicted.conflicts[StepField.exercise], [mine, theirs]);

    final writes = gateway.written.length;
    bloc!.add(const StepEditorEventChanged(StepField.title, 'ignored'));
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(bloc!.state.content.title, 'Which marks the topic?');

    bloc!.add(const StepEditorEventVersionChosen(StepField.exercise, mine));
    await until(
      (s) => s.conflicts.isEmpty && s.status == EditorSaveStatus.saved,
    );
    expect(gateway.written.length, writes + 1);
    expect((await stored()).exercise, mine);
  });

  test('a step deleted elsewhere is gone', () async {
    open();
    await until((s) => s.loaded);

    await paths.deleteStep(created.stepId);

    await until((s) => s.gone);
  });
}
