import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/study/data/review_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';

import '../../../support/fake_review_gateway.dart';

/// A [FakeReviewGateway] counting how often it reads the whole log, whose
/// [receiveRemote] plays a sync bringing another device's review.
class _CountingReviewGateway() extends FakeReviewGateway {
  int wholeReads = 0;
  final _remote = StreamController<void>.broadcast();

  @override
  Future<List<ReviewRow>> allReviews() {
    wholeReads++;
    return super.allReviews();
  }

  @override
  Stream<void> get remoteChanges => _remote.stream;

  void receiveRemote(ReviewRow row) {
    rows.add(row);
    _remote.add(null);
  }
}

/// A [FakeReviewGateway] keeping each review's time to the millisecond, as
/// the device's SQLite and the core both do, whatever the app gave it.
class _MillisecondReviewGateway() extends FakeReviewGateway {
  @override
  Future<List<ReviewRow>> insert(Iterable<ReviewRow> reviews) => super.insert([
    for (final review in reviews)
      (
        id: review.id,
        cardId: review.cardId,
        rating: review.rating,
        reviewedAt: _toMillisecond(review.reviewedAt),
        durationMs: review.durationMs,
        mode: review.mode,
      ),
  ]);

  @override
  Future<void> deleteReviews(Set<String> cardIds, DateTime at, String mode) =>
      super.deleteReviews(cardIds, _toMillisecond(at), mode);

  static DateTime _toMillisecond(DateTime at) =>
      DateTime.fromMillisecondsSinceEpoch(
        at.millisecondsSinceEpoch,
        isUtc: true,
      );
}

void main() {
  late FakeReviewGateway gateway;
  late ReviewRepository reviews;

  setUp(() {
    gateway = FakeReviewGateway();
    reviews = ReviewRepository(gateway);
  });

  test(
    'records a review in UTC with its duration, and reads it back',
    () async {
      final at = DateTime.utc(2026, 10, 5, 9);

      await reviews.record(
        cardId: 'card',
        rating: Rating.good,
        reviewedAt: at.toLocal(),
        duration: const Duration(milliseconds: 4200),
      );

      final review = (await reviews.reviewsOf({'card'})).single;
      expect(review.rating, Rating.good);
      expect(review.reviewedAt, at);
      expect(review.reviewedAt.isUtc, isTrue);
      expect(review.duration, const Duration(milliseconds: 4200));
    },
  );

  test("keeps the whole log once many cards' reviews are asked for, with "
      "this device's ratings, undos and fresh starts in it; a sync bringing "
      "others' reads it anew", () async {
    final counting = _CountingReviewGateway();
    final repository = ReviewRepository(counting);
    addTearDown(repository.dispose);
    final cards = {for (var i = 0; i < 250; i++) 'card-$i'};
    final at = DateTime.utc(2026, 10, 5, 9);
    final later = at.add(const Duration(minutes: 1));
    Future<void> rate(String card, DateTime when) => repository.record(
      cardId: card,
      rating: Rating.good,
      reviewedAt: when,
      duration: const Duration(seconds: 3),
    );
    Future<List<(String, StudyMode)>> kept() async => [
      for (final review in await repository.reviewsOf(cards))
        (review.cardId, review.mode),
    ];
    await rate('card-0', at);

    // A few cards' reviews are read on their own.
    expect(await repository.reviewsOf({'card-0'}), hasLength(1));
    expect(counting.wholeReads, 0);
    expect(await kept(), [('card-0', StudyMode.review)]);
    expect(counting.wholeReads, 1);

    await rate('card-1', at);
    await rate('card-2', later);
    await repository.undo(
      cardId: 'card-2',
      reviewedAt: later,
      mode: StudyMode.review,
    );
    await repository.reset(['card-0'], later);

    expect(
      await kept(),
      unorderedEquals([
        ('card-0', StudyMode.review),
        ('card-0', StudyMode.reset),
        ('card-1', StudyMode.review),
      ]),
    );
    expect(await repository.all(), hasLength(3));
    expect(counting.wholeReads, 1);

    counting.receiveRemote((
      id: 'remote',
      cardId: 'card-3',
      rating: Rating.good.value,
      reviewedAt: later,
      durationMs: 1000,
      mode: StudyMode.review.value,
    ));
    await Future<void>.delayed(Duration.zero);

    expect(await repository.all(), hasLength(4));
    expect(counting.wholeReads, 2);
  });

  test('reads only the reviews of the cards asked for', () async {
    for (final card in ['a', 'b']) {
      await reviews.record(
        cardId: card,
        rating: Rating.easy,
        reviewedAt: DateTime.utc(2026, 10, 5),
        duration: Duration.zero,
      );
    }

    expect((await reviews.reviewsOf({'b'})).single.cardId, 'b');
  });

  test("replays each card's schedule from its reviews; a card without "
      'any is new', () async {
    await reviews.record(
      cardId: 'studied',
      rating: Rating.good,
      reviewedAt: DateTime.utc(2026, 10, 5),
      duration: Duration.zero,
    );

    final schedules = await reviews.schedulesOf(['studied', 'new']);

    expect(schedules.keys, ['studied', 'new']);
    expect(
      schedules['studied'],
      scheduleOf('studied', await reviews.reviewsOf({'studied'})),
    );
    expect(schedules['new']!.isNew, isTrue);
  });

  test('a schedule worked out before follows every new rating, and a '
      'rating taken back', () async {
    Future<void> rate(Rating rating, DateTime at) => reviews.record(
      cardId: 'word',
      rating: rating,
      reviewedAt: at,
      duration: Duration.zero,
    );
    Future<CardSchedule> now() async =>
        (await reviews.schedulesOf(['word']))['word']!;
    Future<CardSchedule> replayed() async =>
        scheduleOf('word', await reviews.reviewsOf({'word'}));

    await rate(Rating.good, DateTime.utc(2026, 10, 5));
    final once = await now();
    expect(once, await replayed());

    await rate(Rating.again, DateTime.utc(2026, 10, 6));
    expect(await now(), await replayed());
    expect(await now(), isNot(once));

    await reviews.undo(
      cardId: 'word',
      reviewedAt: DateTime.utc(2026, 10, 6),
      mode: StudyMode.review,
    );
    expect(await now(), once);
  });

  test('skips a rating or a mode this app does not know', () async {
    await gateway.insert([
      (
        id: '',
        cardId: 'card',
        rating: 9,
        reviewedAt: DateTime.utc(2026, 10, 5),
        durationMs: 0,
        mode: 'review',
      ),
      (
        id: '',
        cardId: 'card',
        rating: 3,
        reviewedAt: DateTime.utc(2026, 10, 5),
        durationMs: 0,
        mode: 'telepathy',
      ),
    ]);

    expect(await reviews.reviewsOf({'card'}), isEmpty);
  });

  group('Modes', () {
    final day = DateTime.utc(2026, 10, 5, 9);

    Future<void> rate(String card, Rating rating, int hours, StudyMode mode) =>
        reviews.record(
          cardId: card,
          rating: rating,
          reviewedAt: day.add(Duration(hours: hours)),
          duration: Duration.zero,
          mode: mode,
        );

    test('studying back to front has a schedule of its own; cramming moves '
        'none', () async {
      await rate('card', Rating.good, 0, StudyMode.review);
      await rate('card', Rating.again, 1, StudyMode.reverse);
      await rate('card', Rating.easy, 2, StudyMode.cram);

      final forward = (await reviews.schedulesOf(['card']))['card']!;
      final backward = (await reviews.schedulesOf([
        'card',
      ], mode: StudyMode.reverse))['card']!;

      expect(forward.reviewCount, 1);
      expect(backward.reviewCount, 1);
      expect(backward.isLearning, isTrue);
    });

    test('a fresh start makes cards new again in both directions, and '
        'keeps their reviews', () async {
      await rate('card', Rating.good, 0, StudyMode.review);
      await rate('card', Rating.good, 1, StudyMode.reverse);
      await reviews.reset(['card'], day.add(const Duration(hours: 2)));

      expect((await reviews.schedulesOf(['card']))['card']!.isNew, isTrue);
      expect(
        (await reviews.schedulesOf([
          'card',
        ], mode: StudyMode.reverse))['card']!.isNew,
        isTrue,
      );
      expect(await reviews.reviewsOf({'card'}), hasLength(3));

      await rate('card', Rating.good, 3, StudyMode.review);
      expect(
        (await reviews.schedulesOf(['card']))['card']!.reviewCount,
        1,
      );
    });

    test("a scenario's practice has a schedule of its own, studying as a "
        'rating does (ADR 0082, D5, D12)', () async {
      await rate('scenario', Rating.good, 0, StudyMode.practice);
      await rate('scenario', Rating.again, 1, StudyMode.review);

      final practice = (await reviews.schedulesOf([
        'scenario',
      ], mode: StudyMode.practice))['scenario']!;
      expect(practice.reviewCount, 1);
      expect(practice.due, isNotNull);
      expect(StudyMode.practice.rates, isTrue);
      expect(StudyMode.practice.value, 'practice');
    });

    test('a scenario has no learning steps: one solved comes back in days, '
        'one failed the next day, not in minutes as a card would', () async {
      await rate('solved', Rating.good, 0, StudyMode.practice);
      await rate('failed', Rating.again, 0, StudyMode.practice);

      final schedules = await reviews.schedulesOf([
        'solved',
        'failed',
      ], mode: StudyMode.practice);
      expect(schedules['solved']!.isLearning, isFalse);
      expect(
        schedules['solved']!.due!.difference(day),
        greaterThanOrEqualTo(const Duration(days: 2)),
      );
      expect(schedules['failed']!.isLearning, isFalse);
      expect(
        schedules['failed']!.due!.difference(day),
        greaterThanOrEqualTo(const Duration(days: 1)),
      );
    });
  });
  group('Times kept to the millisecond', () {
    // A device's clock reads microseconds, the stores keep milliseconds: a
    // rating taken back stayed in the log kept, so the card came back with
    // it counted (found 3 Dec 2026: Good 20 days where 10 minutes was due).
    final at = DateTime.utc(2026, 12, 3, 12, 9, 31, 897, 412);
    late _MillisecondReviewGateway stored;
    late ReviewRepository repository;
    final cards = {for (var i = 0; i < 250; i++) 'card-$i'};

    setUp(() {
      stored = _MillisecondReviewGateway();
      repository = ReviewRepository(stored);
      addTearDown(repository.dispose);
    });

    Future<void> rate(DateTime when) => repository.record(
      cardId: 'card-0',
      rating: Rating.good,
      reviewedAt: when,
      duration: Duration.zero,
    );

    test('a rating taken back leaves the log kept, too', () async {
      // The whole log is kept once many cards are read.
      expect(await repository.reviewsOf(cards), isEmpty);
      await rate(at);
      expect(await repository.reviewsOf(cards), hasLength(1));

      await repository.undo(
        cardId: 'card-0',
        reviewedAt: at,
        mode: StudyMode.review,
      );

      expect(stored.rows, isEmpty);
      expect(await repository.reviewsOf(cards), isEmpty);
      expect(await repository.reviewsOf({'card-0'}), isEmpty);
    });

    test('a rating still being kept counts once beside the one kept', () async {
      await rate(at);
      final pending = Review(
        id: '',
        cardId: 'card-0',
        rating: Rating.good,
        reviewedAt: at,
        duration: Duration.zero,
      );

      final schedules = await repository.schedulesAsStudied(
        [
          Card(
            id: 'card-0',
            position: 'a0',
            content: CardContent(
              front: RichContent.empty(),
              back: RichContent.empty(),
            ),
            heads: const {},
          ),
        ],
        const StudyOptions(),
        pending: [pending],
      );

      expect(schedules['card-0']!.reviewCount, 1);
    });
  });
}
