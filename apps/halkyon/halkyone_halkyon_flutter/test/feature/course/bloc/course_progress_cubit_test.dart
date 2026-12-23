import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/course/data/course_repository.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/bloc/course_progress_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/data/step_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';

import '../../../support/eventually.dart';
import '../../../support/fake_review_gateway.dart';
import '../../../support/fake_settings_gateway.dart';

void main() {
  test("follows a course's progress as its cards are rated and its steps "
      'change', () async {
    final studysets = StudysetRepository(FakeStudysetGateway());
    final cards = CardRepository(FakeCardGateway());
    final tags = TagRepository(FakeTagGateway());
    final reviews = ReviewRepository(FakeReviewGateway());
    final settings = SettingsRepository(FakeSettingsGateway());
    final courses = CourseRepository(FakeCourseGateway());
    addTearDown(() async {
      for (final dispose in [
        studysets.dispose,
        cards.dispose,
        tags.dispose,
        reviews.dispose,
        settings.dispose,
        courses.dispose,
      ]) {
        await dispose();
      }
    });
    final go = await studysets.create(
      StudysetContent(title: 'Go', description: RichContent.empty()),
    );
    final card = await cards.create(
      go,
      CardContent(front: RichContent.plain('f'), back: RichContent.plain('b')),
    );
    final course = await courses.create(
      CourseContent(title: 'Cloud', description: RichContent.empty()),
    );
    final step = await courses.addStep(course, StudysetSubject(studysetId: go));
    final cubit = CourseProgressCubit(
      StepProgressReader(
        studysets: studysets,
        cards: cards,
        tags: tags,
        reviews: reviews,
        settings: settings,
      ),
      courses,
      course,
    );
    addTearDown(cubit.close);

    await eventually(() => cubit.state.progress[step] == (cards: 1, learnt: 0));

    await reviews.record(
      cardId: card,
      rating: Rating.good,
      reviewedAt: DateTime.utc(2026, 12, 8),
      duration: const Duration(seconds: 3),
    );
    await eventually(() => cubit.state.progress[step] == (cards: 1, learnt: 1));

    final other = await courses.addStep(
      course,
      StudysetSubject(studysetId: go),
    );
    await eventually(() => cubit.state.progress.containsKey(other));
  });
}
