import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/bloc/path_editor_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/learning_path_deletions.dart';

void main() {
  late LearningPathRepository paths;
  late TagRepository tags;
  late StepDeletions stepDeletions;
  late String pathId;
  PathEditorBloc? bloc;

  setUp(() async {
    paths = LearningPathRepository(FakeLearningPathGateway());
    tags = TagRepository(FakeTagGateway(), pathChanges: paths.changes);
    stepDeletions = StepDeletions(
      paths,
      undoWindow: const Duration(hours: 1),
    );
    pathId = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
  });
  tearDown(() async {
    await bloc?.close();
    bloc = null;
    await stepDeletions.dispose();
    await tags.dispose();
    await paths.dispose();
  });

  PathEditorBloc open({Duration idle = const Duration(milliseconds: 20)}) =>
      bloc = PathEditorBloc(
        paths,
        tags,
        stepDeletions,
        'japanese',
        pathId,
        idleSave: idle,
      )..add(const PathEditorEventStarted());

  Future<PathEditorState> until(bool Function(PathEditorState) test) {
    if (test(bloc!.state)) {
      return Future.value(bloc!.state);
    }
    return bloc!.stream.firstWhere(test);
  }

  Future<LearningPathContent> stored() async =>
      (await paths.pathsOf('japanese')).single.content;

  test('opens the path with its steps in order', () async {
    await paths.createStep(
      pathId,
      StepKind.info,
      StepContent.empty(StepKind.info),
    );
    await paths.createStep(
      pathId,
      StepKind.singleChoice,
      StepContent.empty(StepKind.singleChoice),
    );
    open();

    final state = await until((s) => s.loaded && s.steps.length == 2);

    expect(state.content.title, 'Particles');
    expect(
      [for (final s in state.steps) s.kind],
      [
        StepKind.info,
        StepKind.singleChoice,
      ],
    );
  });

  test('saves the title, secondary title and description after a pause in '
      'typing', () async {
    open();
    await until((s) => s.loaded);

    bloc!
      ..add(const PathEditorEventTitleChanged('Particles '))
      ..add(const PathEditorEventSecondaryTitleChanged('助詞'))
      ..add(PathEditorEventDescriptionChanged(RichContent.plain('は and が')));
    final typed = LearningPathContent(
      title: 'Particles',
      secondaryTitle: '助詞',
      description: RichContent.plain('は and が'),
    );
    // Waits for the save rather than a fixed time: on a busy machine the
    // pause's timer fires late (CI, 24 Oct 2026, after 60 ms).
    await until((s) => s.saved == typed);

    expect(await stored(), typed);
  });

  test('closing saves what is unsaved; a blank title is never saved', () async {
    open(idle: const Duration(hours: 1));
    await until((s) => s.loaded);

    bloc!.add(const PathEditorEventTitleChanged('  '));
    await Future<void>.delayed(Duration.zero);
    bloc!.add(const PathEditorEventSecondaryTitleChanged('助詞'));
    await until((s) => s.content.secondaryTitle == '助詞');
    await bloc!.close();

    expect((await stored()).title, 'Particles');
    expect((await stored()).secondaryTitle, isNull);
  });

  test('adds a step of a kind at the end, and hands back its id', () async {
    open();
    await until((s) => s.loaded);

    bloc!.add(const PathEditorEventStepAdded(StepKind.fillInTheBlank));
    final added = await until((s) => s.added != null);

    final steps = await paths.stepsOf(pathId);
    expect(steps.single.id, added.added);
    expect(steps.single.kind, StepKind.fillInTheBlank);
  });

  test('moves a step, and leaves out one whose deletion waits', () async {
    final a = await paths.createStep(
      pathId,
      StepKind.info,
      StepContent.empty(StepKind.info).withField(StepField.title, 'a'),
    );
    await paths.createStep(
      pathId,
      StepKind.info,
      StepContent.empty(StepKind.info).withField(StepField.title, 'b'),
    );
    open();
    await until((s) => s.steps.length == 2);

    bloc!.add(PathEditorEventStepMoved(a.stepId, 1));
    await until((s) => s.steps.first.content.title == 'b');

    stepDeletions.delete(a.stepId);
    final waiting = await until((s) => s.steps.length == 1);
    expect(waiting.steps.single.content.title, 'b');
  });

  test('stores the tags chosen at once', () async {
    final grammar = await tags.create('grammar');
    open();
    await until((s) => s.loaded);

    bloc!.add(PathEditorEventTagsChanged({grammar}));
    await until((s) => s.savedTagIds.contains(grammar));

    expect((await tags.read()).pathsWith(grammar), {pathId});
  });

  test('a path deleted elsewhere is gone', () async {
    open();
    await until((s) => s.loaded);

    await paths.deletePath(pathId);

    await until((s) => s.gone);
  });
}
