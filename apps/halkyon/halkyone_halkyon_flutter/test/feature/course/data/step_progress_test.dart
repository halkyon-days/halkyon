import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/data/step_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';

import '../../../support/fake_review_gateway.dart';
import '../../../support/fake_settings_gateway.dart';

// A studyset step's progress (ADR 0079, D4): how many of its focus's cards
// are learnt, no longer new; the focus as its Study button studies it.
void main() {
  late StudysetRepository studysets;
  late CardRepository cards;
  late TagRepository tags;
  late ReviewRepository reviews;
  late SettingsRepository settings;
  late StepProgressReader progress;

  setUp(() {
    studysets = StudysetRepository(FakeStudysetGateway());
    cards = CardRepository(FakeCardGateway());
    tags = TagRepository(FakeTagGateway());
    reviews = ReviewRepository(FakeReviewGateway());
    settings = SettingsRepository(FakeSettingsGateway());
    progress = StepProgressReader(
      studysets: studysets,
      cards: cards,
      tags: tags,
      reviews: reviews,
      settings: settings,
    );
  });

  tearDown(() async {
    await studysets.dispose();
    await cards.dispose();
    await tags.dispose();
    await reviews.dispose();
    await settings.dispose();
  });

  Future<String> studyset(String title, {String? parentId}) => studysets.create(
    StudysetContent(title: title, description: RichContent.empty()),
    parentId: parentId,
  );

  Future<String> card(
    String studysetId, {
    List<String> tagIds = const [],
  }) async {
    final id = await cards.create(
      studysetId,
      CardContent(
        front: RichContent.plain('front'),
        back: RichContent.plain('back'),
      ),
    );
    if (tagIds.isNotEmpty) {
      await tags.setTagsOf(id, tagIds.toSet());
    }
    return id;
  }

  Future<void> rate(String cardId) => reviews.record(
    cardId: cardId,
    rating: Rating.good,
    reviewedAt: DateTime.utc(2026, 12, 8, 9),
    duration: const Duration(seconds: 4),
  );

  Course courseOf(List<StepSubject> subjects) => Course(
    id: 'c',
    content: CourseContent(title: 'Cloud', description: RichContent.empty()),
    steps: [
      for (final (index, subject) in subjects.indexed)
        CourseStep(
          id: 's$index',
          courseId: 'c',
          position: 'a$index',
          content: StepContent(subject: subject),
        ),
    ],
  );

  test('a studyset with its topics: its cards rated at least once', () async {
    final go = await studyset('Go');
    final topic = await studyset('Concurrency', parentId: go);
    final first = await card(go);
    await card(go);
    await rate(await card(topic));
    await rate(first);

    final course = courseOf([
      StudysetSubject(studysetId: go),
      StudysetSubject(studysetId: go, topics: false),
    ]);
    expect(await progress.of(course), {
      's0': (cards: 3, learnt: 2),
      's1': (cards: 2, learnt: 1),
    });
  });

  test("a chapter: its tag's cards, found by name once renamed", () async {
    final book = await studyset('Kubernetes in Action');
    final ch1 = await tags.create('Ch. 1');
    final ch2 = await tags.create('Ch. 2');
    await rate(await card(book, tagIds: [ch1]));
    await card(book, tagIds: [ch1]);
    await card(book, tagIds: [ch2]);

    final course = courseOf([
      StudysetSubject(studysetId: book, tag: (id: ch1, name: 'Ch. 1')),
      StudysetSubject(studysetId: book, tag: (id: 'old', name: 'ch. 2')),
    ]);
    expect(await progress.of(course), {
      's0': (cards: 2, learnt: 1),
      's1': (cards: 1, learnt: 0),
    });
  });

  test('no progress for an own step, or a studyset gone', () async {
    final course = courseOf([
      OwnSubject(title: 'Exam', description: RichContent.empty()),
      const StudysetSubject(studysetId: 'gone'),
    ]);
    expect(await progress.of(course), isEmpty);
  });
}
