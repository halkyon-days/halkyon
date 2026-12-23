import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';

/// One rating of a card, never changed once recorded; a card's schedule is
/// derived from all of them (decided 2026-09-30).
final class const Review({
  /// A UUID v7, made on the device that recorded it.
  required final String id,

  /// The card reviewed.
  required final String cardId,

  /// How well it was recalled.
  required final Rating rating,

  /// When, in UTC.
  required final DateTime reviewedAt,

  /// How long answering took, from showing the card to rating it.
  required final Duration duration,

  /// How the card was studied, or a fresh start of its progress.
  final StudyMode mode = StudyMode.review,
}) with Equatable {
  /// The most a review counts as studying (decided 2026-10-12, as Anki
  /// does by default): a card left on the screen over lunch isn't an hour
  /// of study. Stored durations stay as they were.
  static const maxStudyTime = Duration(seconds: 60);

  /// How long it counts as studying: its [duration], at most
  /// [maxStudyTime].
  Duration get studyTime => duration > maxStudyTime ? maxStudyTime : duration;

  @override
  List<Object?> get props => [id, cardId, rating, reviewedAt, duration, mode];
}

/// How a card was studied (ADR 0004, rule 3), or a fresh start of its
/// progress; the review log stores it by [value].
enum StudyMode(
  /// The value the review log stores.
  final String value,
) {
  /// Front to back, on its schedule.
  review('review'),

  /// Back to front, on a schedule of its own, as Anki's reverse cards have.
  reverse('reverse'),

  /// Written by hand, stroke by stroke, on a schedule of its own.
  write('write'),

  /// Outside the schedule: counts as studying, never moves a schedule.
  cram('cram'),

  /// Not a rating: the card's progress starts afresh from here, its
  /// earlier reviews kept for the history (its rating means nothing).
  reset('reset'),

  /// A practice scenario worked through, its id in place of a card's, on
  /// its own schedule (ADR 0082, D5, D12); lists of cards find no card of
  /// that id and leave it out.
  practice('practice');

  /// Whether this is a rating, as studying counts it.
  bool get rates =>
      this == review ||
      this == reverse ||
      this == write ||
      this == cram ||
      this == practice;
}
