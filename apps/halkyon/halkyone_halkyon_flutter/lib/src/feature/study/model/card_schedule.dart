import 'dart:convert';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:fsrs/fsrs.dart' as fsrs;
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';

// Scheduling with FSRS-6 and the package's default parameters (decided
// 2026-09-30). A card's schedule isn't stored: every device replays the card's
// reviews in time order, so all devices compute the same.
//
// The package's own fuzz is off: it can only be seeded through an API meant
// for tests. Due dates don't feed back into a card's state (stability and
// difficulty depend on when reviews happened, not on when they were due), so
// fuzzing only the final due date, from the card's id and review count,
// spreads cards the same way on every device.

final _scheduler = fsrs.Scheduler(enableFuzzing: false);

/// Without learning steps, for what takes minutes rather than seconds: a
/// practice scenario (ADR 0082, D5), solved, comes back in days, and failed,
/// the next day, never within the hour as a card in its steps would.
final _withoutSteps = fsrs.Scheduler(
  enableFuzzing: false,
  learningSteps: const [],
  relearningSteps: const [],
);

/// A card's schedule after its reviews.
final class const CardSchedule({
  /// How many reviews it replays.
  required final int reviewCount,

  /// When the card is due next; null for a card never reviewed.
  final DateTime? due,

  /// When the card was first reviewed; null for a card never reviewed.
  final DateTime? firstReviewedAt,

  /// When the card was last reviewed; null for a card never reviewed.
  final DateTime? lastReviewedAt,

  /// Whether the card is in its learning or relearning steps.
  final bool isLearning = false,

  /// How many days the card is remembered with a 90 % chance, as FSRS
  /// estimates it (its stability); null for a card never reviewed.
  final double? stability,

  /// FSRS's state after the last review.
  final fsrs.Card? _state,
}) with Equatable {
  /// Whether the card was never reviewed.
  bool get isNew => reviewCount == 0;

  /// Whether the card is mature: remembered for [matureStabilityDays] or
  /// more.
  bool get isMature => (stability ?? 0) >= matureStabilityDays;

  @override
  // FSRS's state compares by identity; these fields are what makes two
  // schedules the same.
  // ignore: leancode_lint/missing_equatable_props
  List<Object?> get props => [
    reviewCount,
    due,
    firstReviewedAt,
    lastReviewedAt,
    isLearning,
    stability,
  ];
}

/// From how many days of stability on a card counts as mature: the three
/// weeks after which spaced-repetition apps traditionally call a card
/// mature, measured by memory rather than by interval.
const matureStabilityDays = 21;

/// The schedule of [cardId] after [reviews], replayed in time order whatever
/// order they arrived in; [steps] says whether it takes learning steps, as
/// cards do and practice scenarios don't.
CardSchedule scheduleOf(
  String cardId,
  Iterable<Review> reviews, {
  bool steps = true,
}) {
  final ordered = [...reviews]
    ..sort(
      (a, b) => switch (a.reviewedAt.compareTo(b.reviewedAt)) {
        0 => a.id.compareTo(b.id),
        final order => order,
      },
    );
  fsrs.Card? state;
  for (final review in ordered) {
    state = _review(
      state,
      review.rating,
      review.reviewedAt,
      scheduler: steps ? _scheduler : _withoutSteps,
    );
  }
  if (state == null) {
    return const CardSchedule(reviewCount: 0);
  }
  return CardSchedule(
    reviewCount: ordered.length,
    due: _fuzzedDue(cardId, ordered.length, state),
    firstReviewedAt: ordered.first.reviewedAt.toUtc(),
    lastReviewedAt: ordered.last.reviewedAt.toUtc(),
    isLearning: state.state != fsrs.State.review,
    stability: state.stability,
    state: state,
  );
}

/// When [cardId], scheduled as [schedule], would be due after each rating
/// given at [now]; the study screen shows them on the rating buttons.
Map<Rating, DateTime> nextDueDates(
  String cardId,
  CardSchedule schedule,
  DateTime now,
) => {
  for (final rating in Rating.values)
    rating: _fuzzedDue(
      cardId,
      schedule.reviewCount + 1,
      _review(schedule._state, rating, now),
    ),
};

/// FSRS's fuzz: [days] spread over a range that narrows as intervals grow,
/// picked by [fraction] (0 to 1) and at most [maximum]. Intervals under 2.5
/// days stay exact.
int fuzzedDays(int days, double fraction, {int maximum = 36500}) {
  if (days < 2.5) {
    return days;
  }
  var delta = 1.0;
  for (final (start, end, factor) in const [
    (2.5, 7.0, 0.15),
    (7.0, 20.0, 0.1),
    (20.0, double.infinity, 0.05),
  ]) {
    delta += factor * math.max(math.min(days.toDouble(), end) - start, 0);
  }
  final highest = math.min((days + delta).round(), maximum);
  final lowest = math.min(math.max(2, (days - delta).round()), highest);
  return math.min(
    lowest + (fraction * (highest - lowest + 1)).floor(),
    highest,
  );
}

fsrs.Card _review(
  fsrs.Card? state,
  Rating rating,
  DateTime at, {
  fsrs.Scheduler? scheduler,
}) {
  final utc = at.toUtc();
  return (scheduler ?? _scheduler)
      .reviewCard(
        state ?? fsrs.Card(cardId: 0, due: utc),
        fsrs.Rating.fromValue(rating.value),
        reviewDateTime: utc,
      )
      .card;
}

DateTime _fuzzedDue(String cardId, int reviewCount, fsrs.Card state) {
  final lastReview = state.lastReview;
  if (state.state != fsrs.State.review || lastReview == null) {
    return state.due;
  }
  final days = state.due.difference(lastReview).inDays;
  return lastReview.add(
    Duration(days: fuzzedDays(days, _fraction(cardId, reviewCount))),
  );
}

/// A number from 0 to 1 that depends only on [cardId] and [reviewCount]
/// (FNV-1a), the same on every device and Dart version.
double _fraction(String cardId, int reviewCount) {
  var hash = 0x811c9dc5;
  for (final byte in utf8.encode('$cardId#$reviewCount')) {
    hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
  }
  return hash / 0x100000000;
}
