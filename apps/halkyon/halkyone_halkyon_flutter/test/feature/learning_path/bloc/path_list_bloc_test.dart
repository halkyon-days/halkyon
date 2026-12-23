import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/bloc/path_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/learning_path_deletions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_import.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/model/progress.dart';

import '../../../support/fake_path_answer_gateway.dart';

void main() {
  late LearningPathRepository paths;
  late PathProgressRepository progress;
  late LearningPathDeletions deletions;
  late PathListBloc bloc;

  setUp(() {
    paths = LearningPathRepository(FakeLearningPathGateway());
    progress = PathProgressRepository(FakePathAnswerGateway());
    deletions = LearningPathDeletions(
      paths,
      undoWindow: const Duration(hours: 1),
    );
    bloc = PathListBloc(paths, progress, deletions, 'japanese')
      ..add(const PathListEventStarted());
  });
  tearDown(() async {
    await bloc.close();
    await deletions.dispose();
    await progress.dispose();
    await paths.dispose();
  });

  Future<PathListState> until(bool Function(PathListState) test) {
    if (test(bloc.state)) {
      return Future.value(bloc.state);
    }
    return bloc.stream.firstWhere(test);
  }

  Future<String> path(String title) =>
      paths.createPath('japanese', LearningPathContent.titled(title));

  Future<String> info(String pathId) async => (await paths.createStep(
    pathId,
    StepKind.info,
    StepContent.empty(StepKind.info),
  )).stepId;

  test('lists the paths in order, leaving out one whose deletion '
      'waits', () async {
    await path('Kana');
    final particles = await path('Particles');
    await until((s) => s.paths.length == 2);

    deletions.delete(particles);
    final waiting = await until((s) => s.paths.length == 1);

    expect(waiting.paths.single.content.title, 'Kana');
  });

  test('a path is completed once every step is done, never without '
      'steps', () async {
    final kana = await path('Kana');
    final empty = await path('Empty');
    final first = await info(kana);
    final second = await info(kana);
    await until((s) => s.completionKnown && s.paths.length == 2);

    await progress.record(first, AnswerOutcome.continued);
    final half = await until((s) => s.completionKnown);
    expect(half.completed, isEmpty);

    await progress.record(second, AnswerOutcome.continued);
    final done = await until((s) => s.completed.contains(kana));
    expect(done.completed, {kana});
    expect(done.completed, isNot(contains(empty)));
    expect(done.hasOpenPaths, isTrue);
  });

  test('a fresh start opens a completed path again, and undoing it closes '
      'it', () async {
    final kana = await path('Kana');
    await progress.record(await info(kana), AnswerOutcome.continued);
    await until((s) => s.completed.contains(kana));

    bloc.add(PathListEventResetRequested(kana));
    await until((s) => s.completionKnown && s.completed.isEmpty);

    bloc.add(const PathListEventResetUndone());
    await until((s) => s.completed.contains(kana));
  });

  test('imports a path from the import format, and says what came in, or '
      'why nothing did', () async {
    await until((s) => s.loaded);

    bloc.add(
      const PathListEventImportRequested([
        (
          name: 'particles.json',
          source:
              '{"path": {"title": "Particles", "steps": ['
              '{"title": "Read", "type": "info", "content": ['
              '{"type": "image", "src": "https://example.org/x.png"}]}]}}',
        ),
      ]),
    );
    await until((s) => s.importing);
    final imported = await until((s) => s.importResult != null);
    expect(imported.importing, isFalse);
    expect(imported.importResult, (
      title: 'Particles',
      paths: 1,
      steps: 1,
      skippedBlocks: 1,
      file: null,
      failure: null,
    ));
    await until((s) => s.paths.any((p) => p.content.title == 'Particles'));

    bloc.add(
      const PathListEventImportRequested([(name: 'broken.json', source: '{')]),
    );
    final failed = await until((s) => s.importResult?.failure != null);
    expect(failed.importResult!.failure?.problem, PathImportProblem.notJson);
    expect(failed.importResult!.file, isNull);
  });

  test('imports several paths in the order given, or none if one of the '
      'files is broken, naming it', () async {
    await until((s) => s.loaded);
    String path(String title) =>
        '{"path": {"title": "$title", "steps": ['
        '{"title": "Read", "type": "info"}, {"title": "More", "type": "info"}]}}';

    bloc.add(
      PathListEventImportRequested([
        (name: '01.json', source: path('State-of-being')),
        (name: '02.json', source: '{'),
      ]),
    );
    final failed = await until((s) => s.importResult?.failure != null);
    expect(failed.importResult!.file, '02.json');
    expect(failed.paths, isEmpty);

    bloc.add(
      PathListEventImportRequested([
        (name: '01.json', source: path('State-of-being')),
        (name: '02.json', source: path('Particles')),
      ]),
    );
    final imported = await until((s) => s.importResult?.paths == 2);
    expect(imported.importResult, (
      title: 'State-of-being',
      paths: 2,
      steps: 4,
      skippedBlocks: 0,
      file: null,
      failure: null,
    ));
    final listed = await until((s) => s.paths.length == 2);
    expect(
      [for (final p in listed.paths) p.content.title],
      [
        'State-of-being',
        'Particles',
      ],
    );
    // The list is read anew after each of the import's writes.
    await pumpEventQueue();
  });

  test('says how far an import has come: the path being stored, which of '
      'how many, and the share stored, path and steps alike, the steps of '
      'a path stored together', () async {
    await until((s) => s.loaded);
    final progress = <PathImportProgress?>[];
    final listening = bloc.stream.listen(
      (state) => progress.add(state.importProgress),
    );
    addTearDown(listening.cancel);
    String path(String title) =>
        '{"path": {"title": "$title", "steps": ['
        '{"title": "Read", "type": "info"}, {"title": "More", "type": "info"}]}}';

    bloc.add(
      PathListEventImportRequested([
        (name: '01.json', source: path('State-of-being')),
        (name: '02.json', source: path('Particles')),
      ]),
    );
    await until((s) => s.importResult != null);
    await pumpEventQueue();

    final reported = progress.nonNulls.toList();
    // Reading first, then each path with its steps: six shares.
    expect(reported.first, (title: '', path: 0, paths: 2, done: 0.0));
    expect(
      {for (final p in reported.skip(1)) (p.path, p.title)},
      {(1, 'State-of-being'), (2, 'Particles')},
    );
    expect(
      {for (final p in reported) p.done},
      {0.0, 1 / 6, 3 / 6, 4 / 6, 1.0},
    );
    expect(bloc.state.importProgress, isNull);
    expect(bloc.state.importing, isFalse);
  });

  test('creating a path hands back its id, and lists it', () async {
    await until((s) => s.loaded);

    bloc.add(PathListEventCreateRequested(LearningPathContent.titled('Verbs')));
    final created = await until((s) => s.created != null);

    await until((s) => s.paths.any((p) => p.id == created.created));
  });
}
