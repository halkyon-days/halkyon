import 'dart:math' as math;

import 'package:equatable/equatable.dart';

/// What an exam covers, as a studyset plans for it (decided 2026-10-14): a
/// [name] ("JLPT N5"), the [topics] it takes whole (studysets inside the
/// one planning, with their cards, learning paths and PDFs) and the [tags]
/// of cards it takes from anywhere in it. Its author writes it, and it is
/// published with the studyset; plans are also offered from the studyset's
/// level tags ([automaticExamPlans]).
final class const ExamPlan({
  /// Its id among the studyset's plans; `auto:…` for one offered from
  /// level tags.
  required final String id,
  required final String name,

  /// The studysets it covers whole, by their ids.
  final List<String> topics = const [],

  /// The tags whose cards it covers, by their names.
  final List<String> tags = const [],
}) with Equatable {
  /// Whether the app offers it from level tags rather than its author.
  bool get automatic => id.startsWith(_automatic);

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    if (topics.isNotEmpty) 'topics': topics,
    if (tags.isNotEmpty) 'tags': tags,
  };

  /// The plan [json] holds; null for one that isn't.
  static ExamPlan? fromJson(Object? json) => switch (json) {
    {'id': final String id, 'name': final String name} => ExamPlan(
      id: id,
      name: name,
      topics: _strings(json['topics']),
      tags: _strings(json['tags']),
    ),
    _ => null,
  };

  @override
  List<Object?> get props => [id, name, topics, tags];
}

/// The exam a person prepares for in a studyset, theirs alone (never
/// published, as a PDF's reading deadline): the [plan] by its id and the
/// exam's [date], a day of the person's calendar.
final class const ExamChoice({
  required final String plan,

  /// The exam's day, at midnight, local.
  required final DateTime date,
}) with Equatable {
  Map<String, Object?> toJson() => {
    'plan': plan,
    'date':
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}',
  };

  /// The choice [json] holds; null for one that isn't.
  static ExamChoice? fromJson(Object? json) => switch (json) {
    {'plan': final String plan, 'date': final String date} =>
      switch (DateTime.tryParse(date)) {
        final day? => ExamChoice(
          plan: plan,
          date: DateTime(day.year, day.month, day.day),
        ),
        null => null,
      },
    _ => null,
  };

  /// The days from [now]'s day to the exam's, as the calendar counts them;
  /// none on the day and after it.
  int daysLeftAt(DateTime now) => _daysBetween(now, date);

  /// Whether the exam's day is over at [now]: from the day after it on, a
  /// pace to it or studying for it means nothing any more.
  bool isPastAt(DateTime now) =>
      date.isBefore(DateTime(now.year, now.month, now.day));

  @override
  List<Object?> get props => [plan, date];
}

const _automatic = 'auto:';

/// The levels exams test, each with the tags its cards carry, easiest
/// first: JLPT's (N5 to N1), HSK's (1 to 7–9) and KRDict's (초급 to 고급).
const _examLevels = [
  (
    prefix: 'jlpt',
    levels: [
      ('N5', 'JLPT-N5'),
      ('N4', 'JLPT-N4'),
      ('N3', 'JLPT-N3'),
      ('N2', 'JLPT-N2'),
      ('N1', 'JLPT-N1'),
    ],
    exam: 'JLPT',
  ),
  (
    prefix: 'hsk',
    levels: [
      ('1', 'HSK-1'),
      ('2', 'HSK-2'),
      ('3', 'HSK-3'),
      ('4', 'HSK-4'),
      ('5', 'HSK-5'),
      ('6', 'HSK-6'),
      ('7–9', 'HSK-7-9'),
    ],
    exam: 'HSK',
  ),
  (
    prefix: 'topik',
    levels: [('초급', '초급'), ('중급', '중급'), ('고급', '고급')],
    exam: 'Korean',
  ),
];

/// The plans offered from the level tags a studyset's cards carry
/// ([tagNames], whatever their case): one for each level an exam tests,
/// taking the levels below it too, as an exam does (JLPT N4 takes N5's
/// words), up to the highest level present. A level with none of its tags
/// or those below present is left out, as it would cover nothing: cards
/// tagged HSK 3 alone offer no HSK 1 or 2.
List<ExamPlan> automaticExamPlans(Iterable<String> tagNames) {
  final present = {for (final name in tagNames) name.toLowerCase()};
  bool has((String, String) level) => present.contains(level.$2.toLowerCase());
  return [
    for (final (:prefix, :levels, :exam) in _examLevels)
      for (final (index, (level, _)) in levels.indexed)
        if (levels.skip(index).any(has) && levels.take(index + 1).any(has))
          ExamPlan(
            id: '$_automatic$prefix:${index + 1}',
            name: '$exam $level',
            tags: [
              for (final each in levels.take(index + 1))
                if (has(each)) each.$2,
            ],
          ),
  ];
}

/// How far a person has come with what an exam covers, and the pace that
/// gets them through it by the exam: the days left, the new cards to learn
/// a day, the steps of learning paths to work through a week and the pages
/// to read a day, so that what is new is learnt a week before the exam, or
/// halfway there when it is closer, leaving the time after for reviews.
typedef ExamPace = ({
  int daysLeft,
  int newPerDay,
  int stepsPerWeek,
  int pagesPerDay,
});

/// The pace from [today] to the exam on [examDate] for [newCards] cards
/// never studied, [stepsLeft] steps not done and [pagesLeft] pages not
/// read (see [ExamPace]). The days kept for reviews are a week, or half of
/// those left when fewer than two weeks are: a pace followed from further
/// off keeps its rate as two weeks are left, rather than halving it and
/// bringing new cards up to the exam.
ExamPace examPace({
  required DateTime today,
  required DateTime examDate,
  required int newCards,
  required int stepsLeft,
  required int pagesLeft,
}) {
  final daysLeft = _daysBetween(today, examDate);
  final learning = math.max(1, daysLeft - math.min(7, daysLeft ~/ 2));
  int perDay(int left) => left <= 0 ? 0 : (left / learning).ceil();
  return (
    daysLeft: daysLeft,
    newPerDay: perDay(newCards),
    stepsPerWeek: stepsLeft <= 0
        ? 0
        : (stepsLeft / math.max(1, learning / 7)).ceil(),
    pagesPerDay: perDay(pagesLeft),
  );
}

/// The whole days from [from]'s day to [to]'s, as the calendar counts them,
/// summer time or not; none when [to] is that day or before it.
int _daysBetween(DateTime from, DateTime to) {
  final start = DateTime(from.year, from.month, from.day);
  final end = DateTime(to.year, to.month, to.day);
  return math.max(0, (end.difference(start).inHours / 24).round());
}

List<String> _strings(Object? json) => [
  if (json is List)
    for (final item in json)
      if (item is String) item,
];
