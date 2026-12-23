import 'package:halkyone_myrmex_flutter/src/feature/task/model/repeat.dart';

/// The words quick add reads dates, times and recurrences in, one table a
/// language (ADR 0033, D15): a new app language adds a table here, not a
/// parser. Quick add reads the app's language and English together; the
/// symbols (`#`, `@`, `{}`, `!!`, `p1`, `!30m`, `!` before a time) hold
/// in every one. Every
/// word is lower case, as the text is compared folded to it.
final class const QuickAddWords({
  /// Today, and the words for it.
  required final Set<String> today,

  /// Tomorrow.
  required final Set<String> tomorrow,

  /// The day after tomorrow, where the language has a word for it.
  final Set<String> dayAfterTomorrow = const {},

  /// The weekdays' names and short forms, to `DateTime.monday` to `sunday`.
  required final Map<String, int> weekdays,

  /// The months' names and short forms, to 1 to 12.
  required final Map<String, int> months,

  /// The units counted, singular and plural: `in 3 days`, `every week`.
  required final Map<String, RepeatUnit> units,

  /// Recurrences in a word: `daily`.
  required final Map<String, RepeatUnit> adverbs,

  /// What starts a recurrence: `every`, `ev`. Followed by `!`, it counts
  /// from when the task was done.
  required final Set<String> every,

  /// Counted words standing for a number: `other` and `second` for 2.
  required final Map<String, int> ordinals,

  /// Monday to Friday: `every weekday`.
  required final Set<String> workdays,

  /// Saturday and Sunday: `weekend`, `every weekend`.
  required final Set<String> weekend,

  /// What starts the next one: `next monday`, `next week`.
  required final Set<String> next,

  /// What starts a span from now: `in 3 days`.
  required final Set<String> inWords,

  /// What may stand before a time: `at 7pm`.
  required final Set<String> at,

  /// What may stand before a day: `on Monday`, `on 1st March`.
  final Set<String> on = const {},

  /// What starts a duration: `for 2h`.
  final Set<String> forWords = const {},

  /// A duration's units, each to its minutes: `h` to 60, `min` to 1.
  final Map<String, int> durationUnits = const {},

  /// What joins weekdays: `mon and fri`.
  required final Set<String> and,

  /// What may follow a 24-hour time: `18 Uhr`.
  final Set<String> oClock = const {},

  /// Twelve-hour times' halves: `am` to 0, `pm` to 12.
  final Map<String, int> meridiem = const {},

  /// What may follow a day's number: `7th`, `7.`.
  final Set<String> daySuffixes = const {},
}) {
  /// The table of [language] (its code, `de`), where there is one.
  static QuickAddWords? of(String language) => switch (language) {
    'en' => en,
    'de' => de,
    _ => null,
  };

  /// The tables quick add reads where the app speaks [language]: its own,
  /// then English.
  static List<QuickAddWords> forLanguage(String language) => [
    if (of(language) case final words? when words != en) words,
    en,
  ];

  /// English.
  static const en = QuickAddWords(
    today: {'today', 'tod'},
    tomorrow: {'tomorrow', 'tom', 'tmr'},
    weekdays: {
      'monday': DateTime.monday,
      'mon': DateTime.monday,
      'tuesday': DateTime.tuesday,
      'tue': DateTime.tuesday,
      'tues': DateTime.tuesday,
      'wednesday': DateTime.wednesday,
      'wed': DateTime.wednesday,
      'thursday': DateTime.thursday,
      'thu': DateTime.thursday,
      'thurs': DateTime.thursday,
      'friday': DateTime.friday,
      'fri': DateTime.friday,
      'saturday': DateTime.saturday,
      'sat': DateTime.saturday,
      'sunday': DateTime.sunday,
      'sun': DateTime.sunday,
    },
    months: {
      'january': 1,
      'jan': 1,
      'february': 2,
      'feb': 2,
      'march': 3,
      'mar': 3,
      'april': 4,
      'apr': 4,
      'may': 5,
      'june': 6,
      'jun': 6,
      'july': 7,
      'jul': 7,
      'august': 8,
      'aug': 8,
      'september': 9,
      'sep': 9,
      'sept': 9,
      'october': 10,
      'oct': 10,
      'november': 11,
      'nov': 11,
      'december': 12,
      'dec': 12,
    },
    units: {
      'day': RepeatUnit.day,
      'days': RepeatUnit.day,
      'week': RepeatUnit.week,
      'weeks': RepeatUnit.week,
      'month': RepeatUnit.month,
      'months': RepeatUnit.month,
      'year': RepeatUnit.year,
      'years': RepeatUnit.year,
    },
    adverbs: {
      'daily': RepeatUnit.day,
      'weekly': RepeatUnit.week,
      'monthly': RepeatUnit.month,
      'yearly': RepeatUnit.year,
      'annually': RepeatUnit.year,
    },
    every: {'every', 'ev', 'each'},
    ordinals: {
      'other': 2,
      'second': 2,
      'third': 3,
      'fourth': 4,
      'fifth': 5,
      'sixth': 6,
    },
    workdays: {'weekday', 'workday'},
    weekend: {'weekend'},
    next: {'next'},
    inWords: {'in'},
    at: {'at'},
    on: {'on'},
    forWords: {'for'},
    durationUnits: {
      'h': 60,
      'hr': 60,
      'hrs': 60,
      'hour': 60,
      'hours': 60,
      'm': 1,
      'min': 1,
      'mins': 1,
      'minute': 1,
      'minutes': 1,
    },
    and: {'and', '&'},
    meridiem: {'am': 0, 'pm': 12},
    daySuffixes: {'st', 'nd', 'rd', 'th'},
  );

  /// German. Weekdays by their whole names alone: their short forms (`so`,
  /// `do`, `die`, `mit`) are everyday words.
  static const de = QuickAddWords(
    today: {'heute'},
    tomorrow: {'morgen'},
    dayAfterTomorrow: {'übermorgen'},
    weekdays: {
      'montag': DateTime.monday,
      'dienstag': DateTime.tuesday,
      'mittwoch': DateTime.wednesday,
      'donnerstag': DateTime.thursday,
      'freitag': DateTime.friday,
      'samstag': DateTime.saturday,
      'sonnabend': DateTime.saturday,
      'sonntag': DateTime.sunday,
    },
    months: {
      'januar': 1,
      'jan': 1,
      'jänner': 1,
      'februar': 2,
      'feb': 2,
      'märz': 3,
      'mär': 3,
      'april': 4,
      'apr': 4,
      'mai': 5,
      'juni': 6,
      'jun': 6,
      'juli': 7,
      'jul': 7,
      'august': 8,
      'aug': 8,
      'september': 9,
      'sep': 9,
      'sept': 9,
      'oktober': 10,
      'okt': 10,
      'november': 11,
      'nov': 11,
      'dezember': 12,
      'dez': 12,
    },
    units: {
      'tag': RepeatUnit.day,
      'tage': RepeatUnit.day,
      'tagen': RepeatUnit.day,
      'woche': RepeatUnit.week,
      'wochen': RepeatUnit.week,
      'monat': RepeatUnit.month,
      'monate': RepeatUnit.month,
      'monaten': RepeatUnit.month,
      'jahr': RepeatUnit.year,
      'jahre': RepeatUnit.year,
      'jahren': RepeatUnit.year,
    },
    adverbs: {
      'täglich': RepeatUnit.day,
      'wöchentlich': RepeatUnit.week,
      'monatlich': RepeatUnit.month,
      'jährlich': RepeatUnit.year,
    },
    every: {'jeden', 'jede', 'jedes', 'alle'},
    ordinals: {
      'zweiten': 2,
      'zweite': 2,
      'dritten': 3,
      'dritte': 3,
      'vierten': 4,
      'vierte': 4,
    },
    workdays: {'werktag', 'wochentag'},
    weekend: {'wochenende'},
    next: {'nächsten', 'nächste', 'nächster', 'kommenden', 'kommende'},
    inWords: {'in'},
    at: {'um'},
    on: {'am'},
    forWords: {'für'},
    durationUnits: {
      'h': 60,
      'std': 60,
      'stunde': 60,
      'stunden': 60,
      'min': 1,
      'minute': 1,
      'minuten': 1,
    },
    and: {'und'},
    oClock: {'uhr'},
    daySuffixes: {'.'},
  );
}
