import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/environment_content.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/scenario_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/practice_desk.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';
import 'package:halkyone_practice_link/halkyone_practice_link.dart';

import '../../../support/fake_review_gateway.dart';

/// What a paired editor is answered (ADR 0082, D7).
void main() {
  late StudysetRepository studysets;
  late PracticeRepository practice;
  late FakeReviewGateway reviewGateway;
  late ReviewRepository reviews;
  late PracticeDesk desk;
  late String git;
  late String branches;
  late String env;
  final at = DateTime.now().toUtc().subtract(const Duration(minutes: 1));
  const took = Duration(minutes: 12);

  setUp(() async {
    studysets = StudysetRepository(FakeStudysetGateway());
    practice = PracticeRepository(FakePracticeGateway());
    reviewGateway = FakeReviewGateway();
    reviews = ReviewRepository(reviewGateway);
    desk = PracticeDesk(practice, studysets, reviews, app: '0.42.0');
    git = await studysets.create(StudysetContent.titled('Git'));
    branches = await studysets.create(
      StudysetContent.titled('Branches'),
      parentId: git,
    );
    env = (await practice.createEnvironment(
      git,
      const EnvironmentContent(title: 'Git on Ubuntu', cloudInit: 'packages:'),
    )).id;
  });
  tearDown(() async {
    await reviews.dispose();
    await practice.dispose();
    await studysets.dispose();
  });

  Future<String> scenario(
    String title, {
    String? studysetId,
    String? environmentId,
    RichContent? solution,
  }) async => (await practice.createScenario(
    studysetId ?? branches,
    environmentId ?? env,
    ScenarioContent(
      title: title,
      task: RichContent.plain('Finish the merge.'),
      setup: 'git init',
      check: 'git log',
      hints: [RichContent.plain('Look at git status.')],
      solution: solution,
    ),
  )).id;

  test('hello says which app it is and the messages it speaks', () async {
    expect(
      await desk.answer(const AskHello('VSCodium')),
      const HelloAnswer(app: '0.42.0', messages: messagesVersion),
    );
  });

  test("an ask it doesn't know is refused", () async {
    expect(
      await desk.answer(null),
      const RefusedAnswer(LinkRefusal.unknown),
    );
  });

  test('today lists the studysets with practice left', () async {
    await studysets.create(StudysetContent.titled('Japanese'));
    expect(await desk.answer(const AskToday()), const TodayAnswer([]));

    await scenario('Merge');
    expect(
      await desk.answer(const AskToday()),
      TodayAnswer([StudysetToday(id: git, title: 'Git', count: 1)]),
    );
  });

  test("next hands over a topic's scenario with the environment above it, "
      'never its solution, only that there is one', () async {
    final merge = await scenario(
      'Merge',
      solution: RichContent.plain('Edit the file.'),
    );
    final answer = await desk.answer(AskNext(git)) as NextAnswer;

    expect(answer.left, 1);
    expect(
      answer.scenario,
      LinkScenario(
        id: merge,
        title: 'Merge',
        task: 'Finish the merge.',
        setup: 'git init',
        check: 'git log',
        hints: const ['Look at git status.'],
        hasWay: true,
        environment: LinkEnvironment(
          id: env,
          title: 'Git on Ubuntu',
          release: '24.04',
          cpus: 2,
          memoryMb: 2048,
          diskGb: 10,
          cloudInit: 'packages:',
        ),
      ),
    );
    expect('${answer.toJson()}', isNot(contains('Edit the file')));
    // a topic studied alone finds the environment above it too
    expect(
      (await desk.answer(AskNext(branches)) as NextAnswer).scenario?.id,
      merge,
    );
  });

  test('next says where every scenario gets a fresh VM', () async {
    final admin = await practice.createEnvironment(
      git,
      const EnvironmentContent(title: 'Ubuntu', freshVm: true),
    );
    await scenario('A broken service', environmentId: admin.id);
    final answer = await desk.answer(AskNext(git)) as NextAnswer;
    expect(answer.scenario?.environment.freshVm, isTrue);
  });

  test('next prefers the environment whose VM runs, leaves out those done, '
      'and ends', () async {
    final other = (await practice.createEnvironment(
      git,
      const EnvironmentContent(title: 'Another'),
    )).id;
    final first = await scenario('First');
    final second = await scenario('Second', environmentId: other);

    Future<String?> next({
      Set<String> done = const {},
      String? running,
    }) async => (await desk.answer(
      AskNext(git, done: done, environmentId: running),
    ) as NextAnswer).scenario?.id;
    expect(await next(), first);
    expect(await next(running: other), second);
    expect(await next(done: {second}, running: other), first);
    expect(
      await desk.answer(AskNext(git, done: {first, second})),
      const NextAnswer(scenario: null, left: 0),
    );
  });

  test('a rating is kept as the sheet keeps it, sent twice once, even at '
      'the same time, and taken back', () async {
    final merge = await scenario('Merge');
    final rate = AskRate(merge, SolvedRating.good, at: at, took: took);

    expect(
      await Future.wait([desk.answer(rate), desk.answer(rate)]),
      const [DoneAnswer(), DoneAnswer()],
    );
    expect(await desk.answer(rate), const DoneAnswer());
    final kept = (await reviews.reviewsOf({merge})).single;
    expect(kept.rating, Rating.good);
    expect(kept.mode, StudyMode.practice);
    expect(kept.duration, took);
    expect(
      kept.reviewedAt.millisecondsSinceEpoch,
      at.millisecondsSinceEpoch,
    );
    expect(await desk.answer(const AskToday()), const TodayAnswer([]));

    final undo = AskUndo(merge, at: at);
    expect(await desk.answer(undo), const DoneAnswer());
    expect(await desk.answer(undo), const DoneAnswer());
    expect(await reviews.reviewsOf({merge}), isEmpty);
  });

  test('seeing the way rates it Again, once; none written, it says '
      'so', () async {
    final merge = await scenario(
      'Merge',
      solution: RichContent.plain('Edit the file.'),
    );
    final way = AskWay(merge, at: at, took: took);

    expect(await desk.answer(way), const WayAnswer('Edit the file.'));
    expect(await desk.answer(way), const WayAnswer('Edit the file.'));
    expect(
      (await reviews.reviewsOf({merge})).single.rating,
      Rating.again,
    );

    final bare = await scenario('Bare');
    expect(
      await desk.answer(AskWay(bare, at: at, took: took)),
      const WayAnswer(null),
    );
  });

  test("what isn't there any more is refused, and nothing is kept of "
      'it', () async {
    for (final ask in [
      const AskNext('gone'),
      AskWay('gone', at: at, took: took),
      AskRate('gone', SolvedRating.easy, at: at, took: took),
    ]) {
      expect(
        await desk.answer(ask),
        const RefusedAnswer(LinkRefusal.gone),
        reason: '$ask',
      );
    }
    expect(reviewGateway.rows, isEmpty);
  });

  test("environments are all there are, one in Recently deleted's studyset "
      'too, as it may come back', () async {
    await studysets.markDeleted(git);
    expect(
      await desk.answer(const AskEnvironments()),
      EnvironmentsAnswer({env: 'Git on Ubuntu'}),
    );
  });

  test('what fails is refused as failed, never as nothing there: an editor '
      'would remove every VM', () async {
    final failing = StudysetRepository(
      FakeStudysetGateway()..failReads = Exception('Disk unavailable'),
    );
    addTearDown(failing.dispose);
    final desk = PracticeDesk(practice, failing, reviews, app: '0.42.0');
    expect(
      await desk.answer(const AskEnvironments()),
      const RefusedAnswer(LinkRefusal.failed),
    );
  });
}
