import 'dart:async';

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/study/data/review_gateway.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_plan.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/model/progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/exam_cubit.dart';

import '../../../support/fake_path_answer_gateway.dart';
import '../../../support/fake_review_gateway.dart';

/// A [FakeReviewGateway] counting how often it reads cards' reviews: the
/// progress with an exam chosen reads them once each time it is read; the
/// plans never do. (The cards themselves come from the card repository's
/// cache while none changes.)
class _CountingReviewGateway() extends FakeReviewGateway {
  int reads = 0;

  @override
  Future<List<ReviewRow>> reviewsOf(Set<String> cardIds) {
    reads++;
    return super.reviewsOf(cardIds);
  }
}

void main() {
  final today = DateTime(2026, 10, 14, 9);
  final exam = ExamChoice(plan: 'auto:jlpt:1', date: DateTime(2026, 12, 6));
  late _CountingReviewGateway reviewGateway;
  late StudysetRepository studysets;
  late CardRepository cards;
  late TagRepository tags;
  late ReviewRepository reviews;
  late LearningPathRepository paths;
  late PathProgressRepository pathProgress;
  late String japanese;
  late String neko;
  late String inu;
  late ExamCubit cubit;

  /// Runs [steps] on the fake clock until nothing waits but timers.
  void run(FakeAsync async, Future<void> Function() steps) {
    unawaited(steps());
    async.flushMicrotasks();
  }

  /// A Japanese studyset preparing for [choice], holding 猫 and 犬 tagged
  /// JLPT-N5 and 本 untagged, and its cubit once its first reading is done
  /// and every change has settled.
  void start(FakeAsync async, {ExamChoice? choice}) {
    reviewGateway = _CountingReviewGateway();
    studysets = StudysetRepository(FakeStudysetGateway());
    cards = CardRepository(FakeCardGateway());
    paths = LearningPathRepository(FakeLearningPathGateway());
    pathProgress = PathProgressRepository(FakePathAnswerGateway());
    tags = TagRepository(
      FakeTagGateway(),
      cardChanges: cards.changes,
      pathChanges: paths.changes,
    );
    reviews = ReviewRepository(reviewGateway);
    final assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    run(async, () async {
      japanese = await studysets.create(
        StudysetContent.titled('Japanese').withExam(choice),
      );
      Future<String> card(String front) => cards.create(
        japanese,
        CardContent(
          front: RichContent.plain(front),
          back: RichContent.plain('back'),
        ),
      );
      neko = await card('猫');
      inu = await card('犬');
      await card('本');
      final n5 = await tags.create('JLPT-N5');
      await tags.setTagsOf(neko, {n5});
      await tags.setTagsOf(inu, {n5});
    });
    cubit = ExamCubit(
      studysets: studysets,
      cards: cards,
      tags: tags,
      reviews: reviews,
      paths: paths,
      pathProgress: pathProgress,
      pdfs: fakePdfSources(FakePdfSourceGateway(), assets),
      studysetId: japanese,
    );
    async.elapse(ExamCubit.settle * 2);
  }

  void review(FakeAsync async, String cardId) => run(
    async,
    () => reviews.record(
      cardId: cardId,
      rating: Rating.good,
      reviewedAt: clock.now(),
      duration: const Duration(seconds: 5),
    ),
  );

  test('reads no progress when a review is recorded without an exam '
      'chosen', () {
    fakeAsync((async) {
      start(async);
      expect(cubit.state.plans, const [
        ExamPlan(id: 'auto:jlpt:1', name: 'JLPT N5', tags: ['JLPT-N5']),
      ]);
      final reads = reviewGateway.reads;

      review(async, neko);
      async.elapse(ExamCubit.settle * 2);

      expect(reviewGateway.reads, reads);
      unawaited(cubit.close());
      async.flushMicrotasks();
    }, initialTime: today);
  });

  test('shows the exam chosen at once; with one, reads the progress alone '
      'once a burst of ratings has settled, and nothing once closed', () {
    fakeAsync((async) {
      start(async);

      run(async, () => cubit.choose(exam.plan, exam.date));
      expect(cubit.state.choice, exam);
      expect(cubit.state.progress?.newCards, 2);
      final reads = reviewGateway.reads;

      review(async, neko);
      async.elapse(const Duration(seconds: 1));
      review(async, inu);
      async.elapse(const Duration(seconds: 1));
      expect(reviewGateway.reads, reads, reason: 'still settling');
      async.elapse(ExamCubit.settle);

      // The progress read once for both ratings.
      expect(reviewGateway.reads, reads + 1);
      expect(cubit.state.progress?.newCards, 0);

      review(async, neko);
      unawaited(cubit.close());
      async.elapse(ExamCubit.settle * 2);
      expect(reviewGateway.reads, reads + 1);
    }, initialTime: today);
  });

  test('a learning path tagged with a level offers its plan and counts '
      'towards it, as cards do; the cards due are counted', () {
    fakeAsync((async) {
      start(async, choice: exam);
      expect(cubit.state.progress?.due, 0);

      run(async, () async {
        final particles = await paths.createPath(
          japanese,
          LearningPathContent.titled('Particles'),
        );
        final step = await paths.createStep(
          particles,
          StepKind.info,
          StepContent.empty(StepKind.info),
        );
        await paths.createStep(
          particles,
          StepKind.info,
          StepContent.empty(StepKind.info),
        );
        await pathProgress.record(step.stepId, AnswerOutcome.continued);
        await tags.setTagsOfPath(particles, {await tags.create('JLPT-N4')});
        // An untagged path outside the plan counts for nothing.
        await paths.createPath(japanese, LearningPathContent.titled('Kanji'));
      });
      review(async, neko);
      async.elapse(ExamCubit.settle);

      expect(
        cubit.state.plans?.map((plan) => plan.name),
        ['JLPT N5', 'JLPT N4'],
      );
      expect(cubit.state.progress?.steps, 0, reason: 'N5 takes no N4 path');

      run(async, () => cubit.choose('auto:jlpt:2', exam.date));
      async.elapse(ExamCubit.settle);
      expect(cubit.state.progress?.steps, 2);
      expect(cubit.state.progress?.stepsDone, 1);

      // Studied once, 猫 is due again three days on; choosing the exam
      // again reads it anew.
      async.elapse(const Duration(days: 3));
      run(async, () => cubit.choose(exam.plan, exam.date));
      async.elapse(ExamCubit.settle);
      expect(cubit.state.progress?.due, 1);
      unawaited(cubit.close());
      async.flushMicrotasks();
    }, initialTime: today);
  });

  test('reads the plans again once a change of tags has settled', () {
    fakeAsync((async) {
      start(async, choice: exam);

      run(async, () async {
        await tags.setTagsOf(inu, {await tags.create('JLPT-N4')});
      });
      async.elapse(ExamCubit.settle);

      expect(cubit.state.plans, const [
        ExamPlan(id: 'auto:jlpt:1', name: 'JLPT N5', tags: ['JLPT-N5']),
        ExamPlan(
          id: 'auto:jlpt:2',
          name: 'JLPT N4',
          tags: ['JLPT-N5', 'JLPT-N4'],
        ),
      ]);
      expect(cubit.state.progress?.cards, 1);
      unawaited(cubit.close());
      async.flushMicrotasks();
    }, initialTime: today);
  });
}
