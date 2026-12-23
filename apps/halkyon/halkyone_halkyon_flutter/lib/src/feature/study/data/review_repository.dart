import 'dart:async';
import 'dart:developer';

import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/study/data/review_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_study_mode.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';

/// A review to record: the card, how well it was recalled, when, after how
/// long, and as what.
typedef NewReview = ({
  String cardId,
  Rating rating,
  DateTime reviewedAt,
  Duration duration,
  StudyMode mode,
});

/// The person's reviews: an append-only log from which every device derives
/// the same schedules (decided 2026-09-30).
class ReviewRepository(final ReviewGateway _gateway) {
  this {
    _remoteChanges = _gateway.remoteChanges.listen((_) {
      // Another device's reviews: read the log anew when next asked.
      _forget();
      _changes.add(null);
    });
  }

  final _changes = StreamController<void>.broadcast();
  late final StreamSubscription<void> _remoteChanges;

  /// Each card's schedule as last replayed for a mode, with what it was
  /// replayed from (how many reviews, and their ids folded into one
  /// number): a card whose reviews are the same isn't replayed again.
  /// Reviews never change, so the same ones give the same schedule; the
  /// lists, Home and the study queue ask for thousands of schedules after
  /// every rating, and replaying FSRS for each took most of a second.
  final _replayed =
      <(String, StudyMode), ({int count, int ids, CardSchedule schedule})>{};

  /// The whole log as last read, each card's reviews by its id, kept as
  /// this device's reviews are written and read anew after a sync brought
  /// others' (decided 2026-10-17): the lists, Home, Statistics, Progress and
  /// the exam each read thousands of cards' reviews after every rating, and
  /// reading 20,000 of them took a quarter of a second each time. Null until
  /// a read asks for many cards' reviews or for all of them.
  Map<String, List<Review>>? _log;

  /// Counts the writes and syncs, so a read of the log begun before one
  /// never keeps what it read.
  var _generation = 0;

  /// From how many cards on a read takes the whole log, keeping it: fewer
  /// are read on their own (a study round's, a card's).
  static const _wholeLogFrom = 200;

  /// Fires after every review recorded, here or on another device.
  Stream<void> get changes => _changes.stream;

  /// Every review of the person on this device, of every mode.
  Future<List<Review>> all() async => [
    for (final reviews in (await _wholeLog()).values) ...reviews,
  ];

  /// The whole log, read now unless it is kept already.
  Future<Map<String, List<Review>>> _wholeLog() async {
    if (_log case final log?) {
      return log;
    }
    final generation = _generation;
    final log = <String, List<Review>>{};
    for (final row in await _gateway.allReviews()) {
      if (_decode(row) case final review?) {
        (log[review.cardId] ??= []).add(review);
      }
    }
    if (generation == _generation) {
      _log = log;
    }
    return log;
  }

  /// Forgets the log kept, which a read begun before now won't keep either.
  void _forget() {
    _generation++;
    _log = null;
  }

  /// Keeps [rows], just stored, in the log kept, if any.
  void _kept(List<ReviewRow> rows) {
    final log = _log;
    _generation++;
    if (log == null) {
      return;
    }
    for (final row in rows) {
      if (_decode(row) case final review?) {
        (log[review.cardId] ??= []).add(review);
      }
    }
  }

  /// Takes the reviews of [mode] of [cardIds] made at [at] out of the log
  /// kept, if any, as they were just deleted.
  void _taken(Set<String> cardIds, DateTime at, StudyMode mode) {
    final log = _log;
    _generation++;
    if (log == null) {
      return;
    }
    for (final cardId in cardIds) {
      log[cardId]?.removeWhere(
        (review) => review.mode == mode && _sameInstant(review.reviewedAt, at),
      );
    }
  }

  /// Whether [a] and [b] are the same instant as the stores keep it: to the
  /// millisecond, as the device's SQLite keeps a review's time,
  /// while a clock reads microseconds. Compared to the microsecond, a rating
  /// taken back stayed in the log kept, and one still being kept counted
  /// twice beside itself (found 3 Dec 2026).
  static bool _sameInstant(DateTime a, DateTime b) =>
      a.millisecondsSinceEpoch == b.millisecondsSinceEpoch;

  /// Stops following remote changes.
  Future<void> dispose() async {
    await _remoteChanges.cancel();
    await _changes.close();
  }

  /// The reviews of the cards [cardIds] on this device.
  Future<List<Review>> reviewsOf(Set<String> cardIds) async {
    if (_log == null && cardIds.length < _wholeLogFrom) {
      return [
        for (final row in await _gateway.reviewsOf(cardIds)) ?_decode(row),
      ];
    }
    final log = await _wholeLog();
    return [
      for (final cardId in cardIds) ...?log[cardId],
    ];
  }

  /// The schedule of each card in [cardIds] for [mode] (front to back, or
  /// back to front), in that order, replayed from its reviews of that mode
  /// since its last fresh start (ADR 0004, rule 3).
  Future<Map<String, CardSchedule>> schedulesOf(
    List<String> cardIds, {
    StudyMode mode = StudyMode.review,
  }) async {
    return schedulesFrom(await reviewsOf({...cardIds}), cardIds, mode: mode);
  }

  /// The schedules of [cards], each on the one it is studied on under
  /// [options] ([scheduleModeOf]: written by hand, back first or front
  /// first), as a session would study them; with [pending], reviews being
  /// recorded still, as if they were kept already (a session shows the
  /// next card before its rating is kept), each counted once.
  Future<Map<String, CardSchedule>> schedulesAsStudied(
    List<Card> cards,
    StudyOptions options, {
    Iterable<Review> pending = const [],
  }) {
    return schedulesInModes({
      for (final card in cards) card.id: scheduleModeOf(card.content, options),
    }, pending: pending);
  }

  /// The schedule of each card of [modes], by its id, on the mode given for
  /// it: [schedulesAsStudied] where the modes are known without the cards
  /// (ADR 0081, D3).
  Future<Map<String, CardSchedule>> schedulesInModes(
    Map<String, StudyMode> modes, {
    Iterable<Review> pending = const [],
  }) async {
    final byMode = <StudyMode, List<String>>{};
    for (final MapEntry(key: id, value: mode) in modes.entries) {
      (byMode[mode] ??= []).add(id);
    }
    if (byMode.isEmpty) {
      return const {};
    }
    final reviews = await reviewsOf({...modes.keys});
    for (final review in pending) {
      if (!reviews.any(
        (kept) =>
            kept.cardId == review.cardId &&
            kept.mode == review.mode &&
            _sameInstant(kept.reviewedAt, review.reviewedAt),
      )) {
        reviews.add(review);
      }
    }
    return {
      for (final MapEntry(key: mode, value: ids) in byMode.entries)
        ...schedulesFrom(reviews, ids, mode: mode),
    };
  }

  /// [schedulesOf] the cards [cardIds] from [reviews], read already (every
  /// review, say, as Home reads them anyway): no second read.
  Map<String, CardSchedule> schedulesFrom(
    Iterable<Review> reviews,
    List<String> cardIds, {
    StudyMode mode = StudyMode.review,
  }) {
    final reviewsByCard = <String, List<Review>>{};
    for (final review in reviews) {
      (reviewsByCard[review.cardId] ??= []).add(review);
    }
    return {
      for (final id in cardIds)
        id: _scheduleOf(id, _since(reviewsByCard[id] ?? const [], mode), mode),
    };
  }

  /// [scheduleOf] [cardId] from [reviews], as replayed before if they are
  /// the same.
  CardSchedule _scheduleOf(
    String cardId,
    List<Review> reviews,
    StudyMode mode,
  ) {
    final ids = reviews.fold(
      0,
      (folded, review) => folded ^ review.id.hashCode,
    );
    if (_replayed[(cardId, mode)]
        case (
          :final count,
          ids: final before,
          :final schedule,
        )
        when count == reviews.length && before == ids) {
      return schedule;
    }
    final schedule = scheduleOf(
      cardId,
      reviews,
      steps: mode != StudyMode.practice,
    );
    _replayed[(cardId, mode)] = (
      count: reviews.length,
      ids: ids,
      schedule: schedule,
    );
    return schedule;
  }

  /// Records that [cardId] was rated [rating] at [reviewedAt], studied as
  /// [mode], after [duration] of answering.
  Future<void> record({
    required String cardId,
    required Rating rating,
    required DateTime reviewedAt,
    required Duration duration,
    StudyMode mode = StudyMode.review,
  }) async {
    _kept(
      await _gateway.insert([
        (
          id: '',
          cardId: cardId,
          rating: rating.value,
          reviewedAt: reviewedAt.toUtc(),
          durationMs: duration.inMilliseconds,
          mode: mode.value,
        ),
      ]),
    );
    _changes.add(null);
  }

  /// Records [reviews] at once, e.g. a history brought over from elsewhere.
  Future<void> recordAll(Iterable<NewReview> reviews) async {
    final rows = [
      for (final review in reviews)
        (
          id: '',
          cardId: review.cardId,
          rating: review.rating.value,
          reviewedAt: review.reviewedAt.toUtc(),
          durationMs: review.duration.inMilliseconds,
          mode: review.mode.value,
        ),
    ];
    if (rows.isEmpty) {
      return;
    }
    _kept(await _gateway.insert(rows));
    _changes.add(null);
  }

  /// Starts the progress of [cardIds] afresh at [at], in both directions;
  /// their reviews stay, for the history.
  Future<void> reset(Iterable<String> cardIds, DateTime at) async {
    final stored = await _gateway.insert([
      for (final cardId in cardIds)
        (
          id: '',
          cardId: cardId,
          // The rating column needs a value; a fresh start's isn't read.
          rating: Rating.again.value,
          reviewedAt: at.toUtc(),
          durationMs: 0,
          mode: StudyMode.reset.value,
        ),
    ]);
    _kept(stored);
    _changes.add(null);
  }

  /// Takes back the rating of [cardId] at [reviewedAt], studied as [mode].
  Future<void> undo({
    required String cardId,
    required DateTime reviewedAt,
    required StudyMode mode,
  }) async {
    await _gateway.deleteReviews({cardId}, reviewedAt.toUtc(), mode.value);
    _taken({cardId}, reviewedAt.toUtc(), mode);
    _changes.add(null);
  }

  /// Undoes [reset] of [cardIds] at [at].
  Future<void> undoReset(Iterable<String> cardIds, DateTime at) async {
    await _gateway.deleteReviews(
      {...cardIds},
      at.toUtc(),
      StudyMode.reset.value,
    );
    _taken({...cardIds}, at.toUtc(), StudyMode.reset);
    _changes.add(null);
  }

  /// Of [reviews], those of [mode] after the last fresh start.
  List<Review> _since(List<Review> reviews, StudyMode mode) {
    DateTime? start;
    for (final review in reviews) {
      if (review.mode == StudyMode.reset &&
          (start == null || review.reviewedAt.isAfter(start))) {
        start = review.reviewedAt;
      }
    }
    return [
      for (final review in reviews)
        if (review.mode == mode &&
            (start == null || !review.reviewedAt.isBefore(start)))
          review,
    ];
  }

  /// The review in [row], or null for a rating or mode this app doesn't
  /// know, e.g. one a newer app version added.
  Review? _decode(ReviewRow row) {
    final mode = StudyMode.values
        .where((mode) => mode.value == row.mode)
        .firstOrNull;
    final rating = Rating.values
        .where((rating) => rating.value == row.rating)
        .firstOrNull;
    if (mode == null || rating == null) {
      log(
        'Skipped review ${row.id}: rating ${row.rating}, mode ${row.mode}',
        name: 'Reviews',
      );
      return null;
    }
    return Review(
      id: row.id,
      cardId: row.cardId,
      rating: rating,
      reviewedAt: row.reviewedAt.toUtc(),
      duration: Duration(milliseconds: row.durationMs),
      mode: mode,
    );
  }
}
