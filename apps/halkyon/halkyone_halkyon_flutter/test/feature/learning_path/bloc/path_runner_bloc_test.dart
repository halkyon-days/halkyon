import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/answer.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/bloc/path_runner_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/model/progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';

import '../../../support/fake_path_answer_gateway.dart';
import '../../../support/fake_settings_gateway.dart';

void main() {
  late LearningPathRepository paths;
  late PathProgressRepository progress;
  late SettingsRepository settings;
  late String pathId;
  late String nextPathId;
  late String infoId;
  late String choiceId;
  PathRunnerBloc? bloc;

  setUp(() async {
    paths = LearningPathRepository(FakeLearningPathGateway());
    progress = PathProgressRepository(FakePathAnswerGateway());
    settings = SettingsRepository(FakeSettingsGateway());
    pathId = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    nextPathId = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Verbs'),
    );
    infoId = (await paths.createStep(
      pathId,
      StepKind.info,
      StepContent.empty(StepKind.info).withField(StepField.title, 'Read'),
    )).stepId;
    choiceId = (await paths.createStep(
      pathId,
      StepKind.singleChoice,
      StepContent.empty(StepKind.singleChoice)
          .withField(StepField.title, 'Choose')
          .withField(
            StepField.exercise,
            const SingleChoice(options: ['は', 'が'], correct: 0),
          ),
    )).stepId;
  });
  tearDown(() async {
    await bloc?.close();
    bloc = null;
    await progress.dispose();
    await paths.dispose();
    await settings.dispose();
  });

  PathRunnerBloc open() => bloc = PathRunnerBloc(
    paths,
    progress,
    settings,
    'japanese',
    pathId,
  )..add(const PathRunnerEventStarted());

  Future<PathRunnerState> until(bool Function(PathRunnerState) test) {
    if (test(bloc!.state)) {
      return Future.value(bloc!.state);
    }
    return bloc!.stream.firstWhere(test);
  }

  Future<bool> done(String stepId) async =>
      (await progress.of({
        infoId: StepKind.info,
        choiceId: StepKind.singleChoice,
      }))[stepId]?.done ??
      false;

  test('opens at the first step, and passing an info step records it and '
      'goes on', () async {
    open();
    final first = await until((s) => s.loaded);
    expect(first.step?.id, infoId);
    expect(first.canContinue, isTrue);

    bloc!.add(const PathRunnerEventContinued());
    final second = await until((s) => s.index == 1);

    expect(second.step?.id, choiceId);
    expect(await done(infoId), isTrue);
  });

  test('resumes at the first unfinished step', () async {
    await progress.record(infoId, AnswerOutcome.continued);
    open();

    expect((await until((s) => s.loaded)).step?.id, choiceId);
  });

  test('an exercise is checked, and goes on only once right', () async {
    await progress.record(infoId, AnswerOutcome.continued);
    open();
    await until((s) => s.loaded);
    expect(bloc!.state.canCheck, isFalse);

    bloc!
      ..add(const PathRunnerEventAnswered(SingleChoiceAnswer(1)))
      ..add(const PathRunnerEventCheckRequested());
    final wrong = await until((s) => s.grade != null);
    expect(wrong.grade, const Grade(right: false, wrongPicks: {1}));
    expect(wrong.canContinue, isFalse);
    expect(await done(choiceId), isFalse);

    bloc!.add(const PathRunnerEventAnswered(SingleChoiceAnswer(0)));
    final changed = await until((s) => s.grade == null);
    expect(changed.canCheck, isTrue);
    bloc!.add(const PathRunnerEventCheckRequested());
    final right = await until((s) => s.grade?.right ?? false);

    expect(right.canContinue, isTrue);
    expect(await done(choiceId), isTrue);
  });

  test('a step done before shows the right answer and can be passed', () async {
    await progress.record(infoId, AnswerOutcome.continued);
    await progress.record(
      choiceId,
      AnswerOutcome.right,
      const SingleChoiceAnswer(0),
    );
    open();
    await until((s) => s.loaded);

    bloc!.add(const PathRunnerEventBack());
    await until((s) => s.index == 0);
    bloc!.add(const PathRunnerEventContinued());
    final again = await until((s) => s.index == 1);

    expect(again.alreadyDone, isTrue);
    expect(again.answer, const SingleChoiceAnswer(0));
    expect(again.canContinue, isTrue);
  });

  test(
    'continuing past the last step finishes, naming the next path',
    () async {
      await progress.record(infoId, AnswerOutcome.continued);
      await progress.record(
        choiceId,
        AnswerOutcome.right,
        const SingleChoiceAnswer(0),
      );
      open();
      await until((s) => s.loaded && s.index == 0);
      bloc!.add(const PathRunnerEventContinued());
      await until((s) => s.index == 1);
      expect(bloc!.state.isLast, isTrue);

      bloc!.add(const PathRunnerEventContinued());
      final finished = await until((s) => s.finished);

      expect(finished.nextPathId, nextPathId);
      expect(finished.steps, hasLength(2));
    },
  );

  test('restarted after a reset, it shows the first step afresh, also from '
      'the end', () async {
    await progress.record(infoId, AnswerOutcome.continued);
    await progress.record(
      choiceId,
      AnswerOutcome.right,
      const SingleChoiceAnswer(0),
    );
    open();
    await until((s) => s.loaded && s.index == 0);
    bloc!.add(const PathRunnerEventContinued());
    await until((s) => s.index == 1);
    bloc!.add(const PathRunnerEventContinued());
    await until((s) => s.finished);

    await progress.reset({infoId, choiceId});
    bloc!.add(const PathRunnerEventRestarted());
    final afresh = await until((s) => !s.finished && s.index == 0);

    expect(afresh.step?.id, infoId);
    expect(afresh.progress[infoId]?.done, isFalse);
    expect(afresh.answer, isNull);
  });

  group('in the Scroll view (decided 10 Nov 2026)', () {
    late String afterId;

    setUp(() async {
      afterId = (await paths.createStep(
        pathId,
        StepKind.info,
        StepContent.empty(StepKind.info).withField(StepField.title, 'After'),
      )).stepId;
      await settings.update(
        (current) =>
            current.withStudy(const StudyOptions(pathView: PathView.scroll)),
      );
    });

    test('shows the steps up to the first question not answered right, '
        'and stands at it; a text step is done once read to its end, never '
        'one beyond the question', () async {
      open();
      final opened = await until((s) => s.loaded);
      expect(opened.scroll, isTrue);
      expect(opened.step?.id, choiceId);
      expect([for (final step in opened.shown) step.id], [infoId, choiceId]);
      expect(opened.canFinish, isFalse);

      bloc!
        ..add(PathRunnerEventRead(infoId))
        ..add(PathRunnerEventRead(afterId));
      await until((s) => s.progress[infoId]?.done ?? false);
      expect(await done(infoId), isTrue);
      expect(
        (await progress.of({afterId: StepKind.info}))[afterId]?.done ?? false,
        isFalse,
      );
    });

    test('a question answered wrong stays; answered right, the steps after '
        'it show, and how it came out stays with it', () async {
      open();
      await until((s) => s.loaded);
      bloc!
        ..add(const PathRunnerEventAnswered(SingleChoiceAnswer(1)))
        ..add(const PathRunnerEventCheckRequested());
      final wrong = await until((s) => s.grade != null);
      expect(wrong.step?.id, choiceId);
      expect(wrong.shown, hasLength(2));

      bloc!
        ..add(const PathRunnerEventAnswered(SingleChoiceAnswer(0)))
        ..add(const PathRunnerEventCheckRequested());
      final right = await until((s) => s.shown.length == 3);
      expect(right.checked[choiceId]?.right, isTrue);
      expect(right.canFinish, isTrue);
      expect(await done(choiceId), isTrue);

      bloc!.add(const PathRunnerEventContinued());
      expect((await until((s) => s.finished)).nextPathId, nextPathId);
    });

    test('opens with every step shown once its questions were answered '
        'right before', () async {
      await progress.record(
        choiceId,
        AnswerOutcome.right,
        const SingleChoiceAnswer(0),
      );
      open();
      final opened = await until((s) => s.loaded);
      expect(opened.shown, hasLength(3));
      expect(opened.canFinish, isTrue);
    });
  });
}
