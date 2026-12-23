import 'dart:math' as math;

import 'package:halkyone_halkyon_core/feature/study/model/studyset_study_options.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';

/// The cards to study at [now], in order (decided 2026-09-30; over a studyset
/// with what is inside it, 2026-10-01; with each studyset's study options,
/// 2026-10-07; the studied one's covering everything inside it, 2026-10-17).
///
/// [groups] holds the cards of every studyset studied, in tree order, each in
/// its own order, the studied studyset first, and [options] the study
/// options of each, in the same order; a studyset without starts [newPerDay]
/// new cards and reviews all that is due. The cards due for review or in
/// their learning steps come earliest first from every studyset, at most each
/// studyset's reviews a day (cards in their learning steps come anyway); the
/// new cards come in tree order, at most each studyset's new cards a day.
/// The studied studyset's limits also hold for all of them together, as
/// Anki's do for a deck with its subdecks: a studyset of twenty topics
/// starts its 20 new cards a day, not twenty times 20. A day is the local one
/// that began at
/// [startOfToday], and what was reviewed or started in it counts. [order]
/// (the studied studyset's) says whether the due cards or the new ones come
/// first, or the new ones spread among the due; with [shuffle], the due
/// cards and the new ones are each shuffled first, keeping that order between
/// them. When nothing else is due, a learning card due within [learnAhead]
/// comes early. Cards [setAside] for the day (buried) come not at all.
///
/// Past the limits, for the day alone (the developer's list of 17 Dec
/// 2026, as Anki's custom study): [extraNew] more new cards than every
/// limit allows, and with [reviewAheadUntil] the cards due by then come
/// after the rest, earliest first, whatever the limit on reviews, at most
/// [reviewAheadMost] of them where it is given.
List<String> studyQueue({
  required List<List<String>> groups,
  required Map<String, CardSchedule> schedules,
  required DateTime now,
  required DateTime startOfToday,
  List<StudysetStudyOptions> options = const [],
  int newPerDay = 20,
  NewCardOrder order = NewCardOrder.reviewsFirst,
  math.Random? shuffle,
  Duration learnAhead = const Duration(minutes: 20),
  Set<String> setAside = const {},
  int extraNew = 0,
  DateTime? reviewAheadUntil,
  int? reviewAheadMost,
}) {
  DateTime? dueOf(String id) => schedules[id]?.due;
  int byDue(String a, String b) => dueOf(a)!.compareTo(dueOf(b)!);
  bool today(DateTime? at) => at?.isBefore(startOfToday) == false;
  bool startedToday(String id) => today(schedules[id]?.firstReviewedAt);
  // A review today of a card started before today.
  bool reviewedToday(String id) =>
      today(schedules[id]?.lastReviewedAt) && !startedToday(id);
  int left(int limit, int used) => limit == StudysetStudyOptions.unlimited
      ? 1 << 30
      : math.max(0, limit - used);
  final cards = [for (final group in groups) ...group];

  final learning = <String>[];
  final reviews = <String>[];
  final fresh = <String>[];
  for (final (index, group) in groups.indexed) {
    final limits = index < options.length
        ? options[index]
        : StudysetStudyOptions(newPerDay: newPerDay);
    final groupDue = [
      for (final id in group)
        if (dueOf(id) case final due?
            when !due.isAfter(now) && !setAside.contains(id))
          id,
    ]..sort(byDue);
    learning.addAll(groupDue.where((id) => schedules[id]!.isLearning));
    reviews.addAll(
      groupDue
          .where((id) => !schedules[id]!.isLearning)
          .take(left(limits.reviewsPerDay, group.where(reviewedToday).length)),
    );
    fresh.addAll(
      [
        for (final id in group)
          if ((schedules[id]?.isNew ?? true) && !setAside.contains(id)) id,
      ].take(
        left(limits.newPerDay, group.where(startedToday).length) + extraNew,
      ),
    );
  }
  final studied = options.isEmpty
      ? StudysetStudyOptions(newPerDay: newPerDay)
      : options.first;
  final due = [
    ...learning,
    ...(reviews..sort(byDue)).take(
      left(studied.reviewsPerDay, cards.where(reviewedToday).length),
    ),
  ]..sort(byDue);
  final newCards = fresh
      .take(
        left(studied.newPerDay, cards.where(startedToday).length) + extraNew,
      )
      .toList();
  if (shuffle != null) {
    due.shuffle(shuffle);
    newCards.shuffle(shuffle);
  }
  final queue = switch (order) {
    NewCardOrder.reviewsFirst => [...due, ...newCards],
    NewCardOrder.newFirst => [...newCards, ...due],
    NewCardOrder.mixed => _spread(newCards, among: due),
  };
  if (reviewAheadUntil != null) {
    final queued = queue.toSet();
    queue.addAll(
      ([
        for (final id in cards)
          if (dueOf(id) case final due?
              when due.isAfter(now) &&
                  !due.isAfter(reviewAheadUntil) &&
                  !queued.contains(id) &&
                  !setAside.contains(id))
            id,
      ]..sort(byDue)).take(reviewAheadMost ?? 1 << 30),
    );
  }
  if (queue.isNotEmpty) {
    return queue;
  }
  final soon = [
    for (final id in cards)
      if (schedules[id] case final schedule?
          when schedule.isLearning &&
              !schedule.due!.isAfter(now.add(learnAhead)) &&
              !setAside.contains(id))
        id,
  ]..sort(byDue);
  return soon.take(1).toList();
}

/// [these] spread evenly [among] the others, each list in its order: four
/// cards and one new one give two cards, the new one, two cards.
List<String> _spread(List<String> these, {required List<String> among}) {
  final spread = <String>[];
  var next = 0;
  for (final (index, id) in these.indexed) {
    // An even share of the others before each one of these.
    final until = ((index + 1) * among.length / (these.length + 1)).round();
    while (next < until) {
      spread.add(among[next++]);
    }
    spread.add(id);
  }
  return spread..addAll(among.skip(next));
}

/// The start of the learner's local calendar day at [now], in UTC: a day's
/// limits count from the local midnight, not from UTC's (AGENTS.md).
DateTime startOfLocalDay(DateTime now) {
  final local = now.toLocal();
  return DateTime(local.year, local.month, local.day).toUtc();
}
