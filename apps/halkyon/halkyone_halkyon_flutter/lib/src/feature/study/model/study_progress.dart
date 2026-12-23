import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/feature/study/model/studyset_study_options.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_queue.dart';

/// Where the studying of some cards stands, as the library shows it, with
/// how many notes, learning paths and files (PDFs) there are beside them.
final class const StudyProgress({
  /// How many cards there are.
  required final int cards,

  /// How many a session would study now ([studyQueue]): cards due, cards in
  /// their learning steps, and new cards within today's limit.
  required final int due,

  /// How many of those [due] were studied before.
  required final int reviewsDue,

  /// How many cards are mature ([CardSchedule.isMature]).
  required final int mature,

  /// How many notes there are with the cards. Notes aren't studied; the
  /// library counts them here as what a studyset holds besides its cards.
  final int notes = 0,

  /// How many learning paths there are with the cards, counted as notes
  /// are.
  final int paths = 0,

  /// How many files (PDFs) there are with the cards, counted as notes are.
  final int files = 0,

  /// How many practice scenarios are left today (ADR 0082, D6): those due,
  /// and new ones within the day's limit. Never in [due], which counts what
  /// a session of cards studies.
  final int practice = 0,

  /// When a card or a practice scenario among them was last rated, in UTC;
  /// null when none was.
  /// The library shelves by it (ADR 0041, D8).
  final DateTime? lastStudied,
}) with Equatable {
  /// The share of mature cards, from 0 to 1; null without cards.
  double? get mastery => cards == 0 ? null : mature / cards;

  /// Whether what is left today is practice alone, no card: a studyset then
  /// invites practising.
  bool get invitesPractice => due == 0 && practice > 0;

  /// How many its badge counts, and a tap on it starts: the cards [due], or
  /// the [practice] once none is.
  int get invited => due > 0 ? due : practice;

  /// This progress with [notes] notes, [paths] paths and [files] files
  /// beside the cards, and [practice] scenarios left today, one of them
  /// last rated at [lastPractised].
  StudyProgress withContent({
    required int notes,
    required int paths,
    required int files,
    int practice = 0,
    DateTime? lastPractised,
  }) => StudyProgress(
    cards: cards,
    due: due,
    reviewsDue: reviewsDue,
    mature: mature,
    notes: notes,
    paths: paths,
    files: files,
    practice: practice,
    lastStudied: switch ((lastStudied, lastPractised)) {
      (final studied?, final practised?) =>
        practised.isAfter(studied) ? practised : studied,
      (final studied, final practised) => studied ?? practised,
    },
  );

  @override
  List<Object?> get props => [
    cards,
    due,
    reviewsDue,
    mature,
    notes,
    paths,
    files,
    practice,
    lastStudied,
  ];
}

/// The progress of the cards in [groups] (each studyset's, in tree order, as
/// [studyQueue] takes them, with their [options]) with their [schedules] at
/// [now], in the local day
/// that began at [startOfToday]: what a session started now would study
/// (leaving out the cards [setAside] for the day), and how much is mature.
StudyProgress studyProgress({
  required List<List<String>> groups,
  required Map<String, CardSchedule> schedules,
  required DateTime now,
  required DateTime startOfToday,
  List<StudysetStudyOptions> options = const [],
  Set<String> setAside = const {},
}) {
  final cards = [for (final group in groups) ...group];
  final queue = studyQueue(
    groups: groups,
    options: options,
    schedules: schedules,
    now: now,
    startOfToday: startOfToday,
    setAside: setAside,
  );
  return StudyProgress(
    cards: cards.length,
    due: queue.length,
    reviewsDue: queue.where((id) => !(schedules[id]?.isNew ?? true)).length,
    mature: cards.where((id) => schedules[id]?.isMature ?? false).length,
    lastStudied: cards.fold<DateTime?>(
      null,
      (last, id) => switch (schedules[id]?.lastReviewedAt) {
        final at? when last == null || at.isAfter(last) => at,
        _ => last,
      },
    ),
  );
}
