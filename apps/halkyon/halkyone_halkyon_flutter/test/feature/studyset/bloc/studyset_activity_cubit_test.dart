import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/studyset_activity_cubit.dart';

import '../../../support/fake_review_gateway.dart';

void main() {
  late CardRepository cards;
  late ReviewRepository reviews;

  setUp(() {
    cards = CardRepository(FakeCardGateway());
    reviews = ReviewRepository(FakeReviewGateway());
    addTearDown(cards.dispose);
    addTearDown(reviews.dispose);
  });

  Future<String> card(String studysetId) => cards.create(
    studysetId,
    CardContent(
      front: RichContent.plain('猫'),
      back: RichContent.plain('cat'),
    ),
  );

  /// The first activity read for [studysetIds].
  Future<StudysetActivityState> read(List<String> studysetIds) async {
    final cubit = StudysetActivityCubit(cards, reviews, studysetIds);
    addTearDown(cubit.close);
    return (await cubit.stream.firstWhere((state) => state != null))!;
  }

  test('nothing studied yet: no studying, and no time this week', () async {
    await card('japanese');

    final activity = await read(['japanese']);

    expect(activity.studied, isFalse);
    expect(activity.week, List.filled(7, Duration.zero));
  });

  test('sums each day of the last seven, today last, across the studyset '
      'and what is inside it, a card at most a minute; a fresh start is no studying', () async {
    final now = DateTime(2026, 10, 12, 15);
    final own = await card('japanese');
    final inTopic = await card('grammar');
    final elsewhere = await card('french');
    Future<void> review(
      String cardId,
      DateTime at,
      int seconds, {
      StudyMode mode = StudyMode.review,
    }) => reviews.record(
      cardId: cardId,
      rating: Rating.good,
      reviewedAt: at,
      duration: Duration(seconds: seconds),
      mode: mode,
    );
    await review(own, now, 20);
    await review(inTopic, now.subtract(const Duration(hours: 2)), 10);
    await review(own, now.subtract(const Duration(days: 1)), 30);
    // Ten minutes on one card count as one.
    await review(own, now.subtract(const Duration(days: 1)), 600);
    await review(own, now.subtract(const Duration(days: 6)), 40);
    // A week ago and more, another studyset's, a fresh start: none counts.
    await review(own, now.subtract(const Duration(days: 7)), 50);
    await review(elsewhere, now, 6);
    await review(own, now, 7, mode: StudyMode.reset);

    final activity = await withClock(
      Clock.fixed(now),
      () => read(['japanese', 'grammar']),
    );

    expect(activity.studied, isTrue);
    expect(activity.week, [
      const Duration(seconds: 40),
      Duration.zero,
      Duration.zero,
      Duration.zero,
      Duration.zero,
      const Duration(seconds: 90),
      const Duration(seconds: 30),
    ]);
  });

  test('only a fresh start is no studying', () async {
    final own = await card('japanese');
    await reviews.record(
      cardId: own,
      rating: Rating.good,
      reviewedAt: clock.now(),
      duration: const Duration(minutes: 1),
      mode: StudyMode.reset,
    );

    expect((await read(['japanese'])).studied, isFalse);
  });
}
