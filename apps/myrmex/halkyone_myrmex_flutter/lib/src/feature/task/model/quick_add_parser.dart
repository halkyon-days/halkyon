import 'package:equatable/equatable.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/quick_add_words.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/repeat.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';

/// What a token in quick add's text sets (ADR 0033, D15).
enum QuickAddKind() {
  project,
  label,

  /// `+EDEKA`, a location named before (D32).
  location,
  deadline,
  priority,

  /// `!30m`: so long before the task's time.
  reminder,

  /// `!1pm`, `!tomorrow 9am`: at a time of its own (D18).
  reminderTime,
  date,
  time,

  /// `for 2h` (D18).
  duration,
  repeat,
}

/// A token recognised in quick add's text, from [start] to [end].
final class const QuickAddToken(
  final QuickAddKind kind,
  final int start,
  final int end,
) with Equatable {
  @override
  List<Object?> get props => [kind, start, end];
}

/// What quick add's text says (ADR 0033, D15): the [title] left once its
/// [tokens] are taken out, and what they set; null where none set it.
final class const ParsedTask({
  required final String title,
  required final List<QuickAddToken> tokens,
  final String? projectId,
  final List<String> labelIds = const [],

  /// Labels named after `@` that don't exist yet, to be made.
  final List<String> newLabels = const [],

  /// The locations named after `+` (D32), by the IDs they were given by.
  final List<String> locationIds = const [],
  final Priority? priority,
  final Day? deadline,
  final TaskDate? date,

  /// Reminders, minutes before the task's time, as [TaskContent.reminders].
  final List<int> reminders = const [],

  /// Reminders at times of their own, as [TaskContent.reminderTimes].
  final List<ReminderTime> reminderTimes = const [],
});

/// A project's or a label's ID and the name it is typed by.
typedef NamedId = ({String id, String name});

/// Reads quick add's [text] at [now] (ADR 0033, D15): `#project` and
/// `@label` by their names (the longest matching, the case aside; an
/// unknown label to be made, an unknown project left as text), `+location`
/// as those, each once, one not named before left as text (D32), `{deadline}`,
/// `!!1` and `p1` to `p4`, `!30m` (due that long from now, or reminded that
/// long before its time), `!1pm` and `!tomorrow 9am` (reminded then, D18),
/// and dates (`on` before one taken with it), times, durations (`for 2h`,
/// with a time alone) and recurrences in [words]. Only the first of each
/// kind counts, but for reminders and labels, each of which counts once. A
/// token overlapping one of the [ignored] ranges (kept as text by the
/// person, D29) stays text; the same words elsewhere still count.
ParsedTask parseQuickAdd(
  String text, {
  required DateTime now,
  required List<QuickAddWords> words,
  List<NamedId> projects = const [],
  List<NamedId> labels = const [],
  List<NamedId> locations = const [],
  List<QuickAddRange> ignored = const [],
}) => _Parser(text, now, words, ignored).parse(projects, labels, locations);

/// A stretch of quick add's text, from `start` to `end`.
typedef QuickAddRange = ({int start, int end});

/// The [kept] ranges of [before] where they are in [after], [before]
/// edited (ADR 0033, D29): the edit found as what lies between the two
/// texts' common start and end, the ranges after it moved by how much
/// longer or shorter it made the text, a range it touches dropped (its
/// word changed). Typing right before or after a range leaves it whole.
List<QuickAddRange> shiftKept(
  List<QuickAddRange> kept,
  String before,
  String after,
) {
  if (kept.isEmpty || before == after) {
    return kept;
  }
  final shorter = before.length < after.length ? before.length : after.length;
  var prefix = 0;
  while (prefix < shorter && before[prefix] == after[prefix]) {
    prefix++;
  }
  var suffix = 0;
  while (suffix < shorter - prefix &&
      before[before.length - 1 - suffix] == after[after.length - 1 - suffix]) {
    suffix++;
  }
  final editEnd = before.length - suffix;
  final delta = after.length - before.length;
  return [
    for (final range in kept)
      if (range.end <= prefix)
        range
      else if (editEnd <= range.start)
        (start: range.start + delta, end: range.end + delta),
  ];
}

class _Parser(
  final String _text,
  final DateTime _now,
  final List<QuickAddWords> _words,
  final List<QuickAddRange> _ignored,
) {
  late final _today = Day.of(_now);
  final _tokens = <QuickAddToken>[];

  /// The text with each token found so far blanked out, the offsets kept.
  late var _rest = _text;

  String? _projectId;
  final _labelIds = <String>[];
  final _newLabels = <String>[];
  final _locationIds = <String>[];
  Priority? _priority;
  Day? _deadline;
  Day? _day;
  int? _time;
  Repeat? _repeat;
  Duration? _duration;
  QuickAddToken? _durationToken;

  /// `!30m`'s minutes, each with its token.
  final _reminders = <(int, QuickAddToken)>[];

  /// `!1pm`'s day where it names one, and time.
  final _reminderTimes = <(Day?, int)>[];

  bool _has(QuickAddKind kind) => _tokens.any((token) => token.kind == kind);

  bool _isIgnored(int start, int end) =>
      _ignored.any((range) => range.start < end && start < range.end);

  QuickAddToken _take(QuickAddKind kind, int start, int end) {
    final token = QuickAddToken(kind, start, end);
    _tokens.add(token);
    _rest = _rest.replaceRange(start, end, ' ' * (end - start));
    return token;
  }

  static bool _boundary(String text, int at) =>
      at < 0 || at >= text.length || text[at].trim().isEmpty;

  ParsedTask parse(
    List<NamedId> projects,
    List<NamedId> labels,
    List<NamedId> locations,
  ) {
    _symbols(projects, labels, locations);
    _reminderTimesIn();
    _durationIn();
    _phrases();
    return _result();
  }

  // The symbols, in every language.

  void _symbols(
    List<NamedId> projects,
    List<NamedId> labels,
    List<NamedId> locations,
  ) {
    final lowered = _text.toLowerCase();
    final byLength = [
      ...projects,
    ]..sort((a, b) => b.name.length.compareTo(a.name.length));
    final labelsByLength = [
      ...labels,
    ]..sort((a, b) => b.name.length.compareTo(a.name.length));
    final locationsByLength = [
      ...locations,
    ]..sort((a, b) => b.name.length.compareTo(a.name.length));
    for (var at = 0; at < _text.length; at++) {
      final char = _text[at];
      if ((char != '#' && char != '@' && char != '+') ||
          !_boundary(_text, at - 1)) {
        continue;
      }
      final named = switch (char) {
        '#' => byLength,
        '@' => labelsByLength,
        _ => locationsByLength,
      };
      NamedId? found;
      for (final candidate in named) {
        final name = candidate.name.toLowerCase();
        final end = at + 1 + name.length;
        if (name.isNotEmpty &&
            lowered.startsWith(name, at + 1) &&
            _boundary(_text, end) &&
            !_isIgnored(at, end)) {
          found = candidate;
          break;
        }
      }
      if (char == '+') {
        if (found != null) {
          if (!_locationIds.contains(found.id)) {
            _locationIds.add(found.id);
          }
          _take(QuickAddKind.location, at, at + 1 + found.name.length);
        }
      } else if (char == '#') {
        if (found != null && _projectId == null) {
          _projectId = found.id;
          _take(QuickAddKind.project, at, at + 1 + found.name.length);
        }
      } else if (found != null) {
        if (!_labelIds.contains(found.id)) {
          _labelIds.add(found.id);
        }
        _take(QuickAddKind.label, at, at + 1 + found.name.length);
      } else if (RegExp(r'@([^\s@#{}]+)').matchAsPrefix(_text, at)
          case final match? when !_isIgnored(at, match.end)) {
        final name = match.group(1)!;
        if (!_newLabels.any(
          (label) => label.toLowerCase() == name.toLowerCase(),
        )) {
          _newLabels.add(name);
        }
        _take(QuickAddKind.label, at, match.end);
      }
    }
    for (final match in RegExp(r'\{([^{}]*)\}').allMatches(_text)) {
      if (_deadline != null || _isIgnored(match.start, match.end)) {
        continue;
      }
      final inner = _wordsIn(match.group(1)!, match.start + 1);
      if (inner.isNotEmpty) {
        if (_dateAt(inner, 0) case (final day, final length)
            when length == inner.length) {
          _deadline = day;
          _take(QuickAddKind.deadline, match.start, match.end);
        }
      }
    }
    for (final match in RegExp(
      r'(?<=^|\s)(?:!!([1-4])|[pP]([1-4]))(?=\s|$)',
    ).allMatches(_text)) {
      if (_priority == null && !_isIgnored(match.start, match.end)) {
        _priority = Priority.ofNumber(
          int.parse(match.group(1) ?? match.group(2)!),
        );
        _take(QuickAddKind.priority, match.start, match.end);
      }
    }
    for (final match in RegExp(
      r'(?<=^|\s)!(\d{1,4})(m|min|h)(?=\s|$)',
    ).allMatches(_text)) {
      if (!_isIgnored(match.start, match.end)) {
        final amount = int.parse(match.group(1)!);
        _reminders.add((
          match.group(2) == 'h' ? amount * 60 : amount,
          _take(QuickAddKind.reminder, match.start, match.end),
        ));
      }
    }
  }

  /// Every `!` before a time, or before a day and a time (D18): `!1pm`,
  /// `!13:00`, `!tomorrow 9am`, `!Monday at 8:30`.
  void _reminderTimesIn() {
    final words = _wordsIn(_rest);
    for (var i = 0; i < words.length; i++) {
      final word = words[i];
      if (!word.text.startsWith('!') || word.text.length < 2) {
        continue;
      }
      final stripped = [
        ...words.take(i),
        _Word(word.text.substring(1), word.start + 1, word.end),
        ...words.skip(i + 1),
      ];
      (Day?, int, int)? found;
      if (_timeAt(stripped, i) case (final time, final length)) {
        found = (null, time, length);
      } else if (_dateAt(stripped, i) case (final day, final length)
          when i + length < words.length) {
        if (_timeAt(stripped, i + length) case (final time, final more)) {
          found = (day, time, length + more);
        }
      }
      if (found case (final day, final time, final length)) {
        final end = words[i + length - 1].end;
        if (!_isIgnored(word.start, end)) {
          _reminderTimes.add((day, time));
          _take(QuickAddKind.reminderTime, word.start, end);
          i += length - 1;
        }
      }
    }
  }

  /// The first duration (D18): `for 2h`, `for 1h30m`, `for 90 min`, `für
  /// 1,5 Std.`, a day at most; a decimal comma or point taken, which the
  /// words alone would split.
  void _durationIn() {
    final leads = {for (final words in _words) ...words.forWords};
    final units = <String, int>{
      for (final words in _words.reversed) ...words.durationUnits,
    };
    if (leads.isEmpty || units.isEmpty) {
      return;
    }
    String either(Iterable<String> options) =>
        (options.toList()..sort((a, b) => b.length.compareTo(a.length)))
            .map(RegExp.escape)
            .join('|');
    final unit =
        '(${either(units.keys)})'
        r'\.?';
    final pattern = RegExp(
      r'(?<=^|\s)(?:'
      '${either(leads)}'
      r')\s+(\d+(?:[.,]\d+)?)\s*'
      '$unit'
      r'(?:\s*(\d+)\s*'
      '$unit'
      r')?(?=$|[\s,;!?])',
      caseSensitive: false,
      unicode: true,
    );
    for (final match in pattern.allMatches(_rest)) {
      if (_isIgnored(match.start, match.end)) {
        continue;
      }
      double minutesOf(String amount, String name) =>
          double.parse(amount.replaceAll(',', '.')) *
          units[name.toLowerCase()]!;
      final minutes =
          (minutesOf(match.group(1)!, match.group(2)!) +
                  switch ((match.group(3), match.group(4))) {
                    (final amount?, final name?) => minutesOf(amount, name),
                    _ => 0,
                  })
              .round();
      if (minutes > 0 && minutes <= 24 * 60) {
        _duration = Duration(minutes: minutes);
        _durationToken = _take(QuickAddKind.duration, match.start, match.end);
        return;
      }
    }
  }

  // Words.

  static final _word = RegExp(r'[^\s,]+');

  /// The words of [text] in lower case, each with where it is, [offset]
  /// added.
  static List<_Word> _wordsIn(String text, [int offset = 0]) => [
    for (final match in _word.allMatches(text))
      _Word(
        match.group(0)!.toLowerCase(),
        offset + match.start,
        offset + match.end,
      ),
  ];

  bool _in(Set<String> Function(QuickAddWords words) table, String word) =>
      _words.any((words) => table(words).contains(word));

  T? _lookUp<T>(Map<String, T> Function(QuickAddWords words) table, String w) {
    for (final words in _words) {
      if (table(words)[w] case final value?) {
        return value;
      }
    }
    return null;
  }

  int? _weekday(String word) => _lookUp((words) => words.weekdays, word);

  int? _month(String word) => _lookUp((words) => words.months, word);

  RepeatUnit? _unit(String word) => _lookUp((words) => words.units, word);

  /// A number: its digits, or an ordinal word standing for one.
  int? _number(String word) =>
      int.tryParse(word) ?? _lookUp((words) => words.ordinals, word);

  /// A day's number, maybe followed by a suffix (`7th`, `7.`).
  int? _dayNumber(String word) {
    if (RegExp(r'^(\d{1,2})(\D*)$').firstMatch(word) case final match?) {
      final suffix = match.group(2)!;
      if (suffix.isEmpty || _in((words) => words.daySuffixes, suffix)) {
        return int.parse(match.group(1)!);
      }
    }
    return null;
  }

  void _phrases() {
    final words = _wordsIn(_rest);
    var i = 0;
    while (i < words.length) {
      final found = _longestAt(words, i);
      if (found == null) {
        i++;
        continue;
      }
      final (kind, length, apply) = found;
      final start = words[i].start;
      final end = words[i + length - 1].end;
      apply();
      _take(kind, start, end);
      i += length;
    }
  }

  /// The longest phrase starting at [words]' [i]th word whose kind isn't
  /// set yet: its kind, how many words it takes, and what setting it does.
  (QuickAddKind, int, void Function())? _longestAt(List<_Word> words, int i) {
    final candidates = <(QuickAddKind, int, void Function())>[
      if (!_has(QuickAddKind.repeat))
        if (_repeatAt(words, i) case (final repeat, final length))
          (QuickAddKind.repeat, length, () => _repeat = repeat),
      if (!_has(QuickAddKind.date))
        if (_dateAt(words, i) case (final day, final length))
          (QuickAddKind.date, length, () => _day = day),
      if (!_has(QuickAddKind.time))
        if (_timeAt(words, i) case (final time, final length))
          (QuickAddKind.time, length, () => _time = time),
    ];
    (QuickAddKind, int, void Function())? best;
    for (final candidate in candidates) {
      final end = words[i + candidate.$2 - 1].end;
      if (!_isIgnored(words[i].start, end) &&
          (best == null || candidate.$2 > best.$2)) {
        best = candidate;
      }
    }
    return best;
  }

  /// A recurrence at [i]: `daily`, or `every` (`every!` from when it was
  /// done) and a count and unit, weekdays, workdays or the weekend.
  (Repeat, int)? _repeatAt(List<_Word> words, int i) {
    final first = words[i].text;
    if (_lookUp((words) => words.adverbs, first) case final unit?) {
      return (Repeat(unit), 1);
    }
    final fromCompletion = first.endsWith('!');
    final every = fromCompletion ? first.substring(0, first.length - 1) : first;
    if (!_in((words) => words.every, every) || i + 1 >= words.length) {
      return null;
    }
    var at = i + 1;
    final next = words[at].text;
    if (_in((words) => words.workdays, next)) {
      return (
        Repeat(
          RepeatUnit.week,
          weekdays: const {1, 2, 3, 4, 5},
          fromCompletion: fromCompletion,
        ),
        2,
      );
    }
    if (_in((words) => words.weekend, next)) {
      return (
        Repeat(
          RepeatUnit.week,
          weekdays: const {DateTime.saturday, DateTime.sunday},
          fromCompletion: fromCompletion,
        ),
        2,
      );
    }
    if (_weekday(next) != null) {
      final weekdays = <int>{};
      var end = at;
      while (at < words.length) {
        if (_weekday(words[at].text) case final weekday?) {
          weekdays.add(weekday);
          end = at;
          at++;
        } else if (_in((words) => words.and, words[at].text) &&
            at + 1 < words.length &&
            _weekday(words[at + 1].text) != null) {
          at++;
        } else {
          break;
        }
      }
      return (
        Repeat(
          RepeatUnit.week,
          weekdays: weekdays,
          fromCompletion: fromCompletion,
        ),
        end - i + 1,
      );
    }
    var count = 1;
    if (_number(next) case final number? when number > 0) {
      count = number;
      at++;
    }
    if (at < words.length) {
      if (_unit(words[at].text) case final unit?) {
        return (
          Repeat(unit, every: count, fromCompletion: fromCompletion),
          at - i + 1,
        );
      }
    }
    return null;
  }

  /// The coming [weekday], today too; after today where [strictly].
  Day _coming(int weekday, {bool strictly = false}) {
    var day = strictly ? _today.plus(1) : _today;
    while (day.weekday != weekday) {
      day = day.plus(1);
    }
    return day;
  }

  /// [year], [month] and [day] where they make a day.
  static Day? _valid(int year, int month, int day) =>
      month >= 1 &&
          month <= 12 &&
          day >= 1 &&
          day <= Day(year, month, 1).daysInMonth
      ? Day(year, month, day)
      : null;

  /// A day of a month without its year: this year's, or next year's where
  /// it has passed.
  Day? _yearless(int month, int day) {
    final here = _valid(_today.year, month, day);
    if (here == null) {
      return null;
    }
    return here < _today ? _valid(_today.year + 1, month, day) : here;
  }

  /// A day at [i]: today, tomorrow, a weekday, `next` one, the weekend, `in`
  /// a span, a month's day (either way round, with or without its year),
  /// `2026-12-24` or `24.12.` (`24.12.2026`); maybe after `on` (D18).
  (Day, int)? _dateAt(List<_Word> words, int i) {
    final word = words[i].text;
    if (_in((words) => words.on, word) && i + 1 < words.length) {
      return switch (_dateAt(words, i + 1)) {
        (final day, final length) => (day, length + 1),
        null => null,
      };
    }
    String? after(int n) => i + n < words.length ? words[i + n].text : null;
    if (_in((words) => words.today, word)) {
      return (_today, 1);
    }
    if (_in((words) => words.tomorrow, word)) {
      return (_today.plus(1), 1);
    }
    if (_in((words) => words.dayAfterTomorrow, word)) {
      return (_today.plus(2), 1);
    }
    if (_weekday(word) case final weekday?) {
      return (_coming(weekday), 1);
    }
    if (_in((words) => words.weekend, word)) {
      return (_coming(DateTime.saturday), 1);
    }
    if (_in((words) => words.next, word) && after(1) != null) {
      final next = after(1)!;
      if (_weekday(next) case final weekday?) {
        return (_coming(weekday, strictly: true), 2);
      }
      switch (_unit(next)) {
        case RepeatUnit.day:
          return (_today.plus(1), 2);
        case RepeatUnit.week:
          return (_today.weekStart.plus(7), 2);
        case RepeatUnit.month:
          return (Day.of(DateTime(_today.year, _today.month + 1)), 2);
        case RepeatUnit.year:
          return (Day(_today.year + 1, 1, 1), 2);
        case null:
          break;
      }
      if (_in((words) => words.weekend, next)) {
        return (_coming(DateTime.saturday, strictly: true), 2);
      }
    }
    if (_in((words) => words.inWords, word) && after(2) != null) {
      if ((int.tryParse(after(1)!), _unit(after(2)!)) case (
        final count?,
        final unit?,
      )) {
        final day = switch (unit) {
          RepeatUnit.day => _today.plus(count),
          RepeatUnit.week => _today.plus(7 * count),
          RepeatUnit.month => Day.of(
            DateTime(_today.year, _today.month + count, _today.day),
          ),
          RepeatUnit.year => Day.of(
            DateTime(_today.year + count, _today.month, _today.day),
          ),
        };
        return (day, 3);
      }
    }
    // A month's day, either way round, maybe with its year.
    int? year(String? word) => switch (word) {
      final word? when RegExp(r'^\d{4}$').hasMatch(word) => int.parse(word),
      _ => null,
    };
    (Day, int)? dated(int month, int day, String? yearWord, int length) {
      if (year(yearWord) case final year?) {
        if (_valid(year, month, day) case final valid?) {
          return (valid, length + 1);
        }
        return null;
      }
      return switch (_yearless(month, day)) {
        final valid? => (valid, length),
        null => null,
      };
    }

    if ((_month(word), after(1)) case (final month?, final next?)) {
      if (_dayNumber(next) case final day?) {
        return dated(month, day, after(2), 2);
      }
    }
    if ((_dayNumber(word), after(1)) case (final day?, final next?)) {
      if (_month(next) case final month?) {
        return dated(month, day, after(2), 2);
      }
    }
    if (RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(word)
        case final match?) {
      if (_valid(
            int.parse(match.group(1)!),
            int.parse(match.group(2)!),
            int.parse(match.group(3)!),
          )
          case final day?) {
        return (day, 1);
      }
    }
    if (RegExp(r'^(\d{1,2})\.(\d{1,2})\.(\d{4})?$').firstMatch(word)
        case final match?) {
      final day = int.parse(match.group(1)!);
      final month = int.parse(match.group(2)!);
      final found = switch (match.group(3)) {
        final year? => _valid(int.parse(year), month, day),
        null => _yearless(month, day),
      };
      if (found != null) {
        return (found, 1);
      }
    }
    return null;
  }

  /// A time at [i], minutes after midnight: `9am`, `9:30 pm`, `18:00`,
  /// `18.00` (a dot as German and British people write it, the developer's
  /// review of 20 Nov 2026; a date ends in one, `24.12.`), `18 Uhr`, maybe
  /// after `at`.
  (int, int)? _timeAt(List<_Word> words, int i) {
    var at = i;
    final lead = _in((words) => words.at, words[i].text) ? 1 : 0;
    at += lead;
    if (at >= words.length) {
      return null;
    }
    final word = words[at].text;
    final next = at + 1 < words.length ? words[at + 1].text : null;
    int minutes(String? text) => text == null ? 0 : int.parse(text);
    (int, int)? twelve(int hour, int minute, int half, int length) =>
        hour >= 1 && hour <= 12 && minute < 60
        ? ((hour % 12 + half) * 60 + minute, lead + length)
        : null;
    (int, int)? full(int hour, int minute, int length) =>
        hour < 24 && minute < 60 ? (hour * 60 + minute, lead + length) : null;
    final clock = RegExp(r'^(\d{1,2})(?:[:.](\d{2}))?([a-z]*)$')
        .firstMatch(word);
    if (clock == null) {
      return null;
    }
    final hour = int.parse(clock.group(1)!);
    final minute = minutes(clock.group(2));
    final suffix = clock.group(3)!;
    if (suffix.isNotEmpty) {
      return switch (_lookUp((words) => words.meridiem, suffix)) {
        final half? => twelve(hour, minute, half, 1),
        null => null,
      };
    }
    if (next != null) {
      if (_lookUp((words) => words.meridiem, next) case final half?) {
        return twelve(hour, minute, half, 2);
      }
      if (_in((words) => words.oClock, next)) {
        return full(hour, minute, 2);
      }
    }
    // A bare number is no time; a colon or a dot makes one.
    return clock.group(2) != null ? full(hour, minute, 1) : null;
  }

  ParsedTask _result() {
    var day = _day;
    var time = _time;
    var reminders = const <int>[];
    final before = {for (final (minutes, _) in _reminders) minutes};
    if (before.isNotEmpty) {
      if (time != null) {
        reminders = before.toList()..sort();
      } else if (day == null) {
        // Due at the latest, each reminding that long from now.
        final latest = before.reduce((a, b) => a > b ? a : b);
        final due = _now.add(Duration(minutes: latest));
        day = Day.of(due);
        time = due.hour * 60 + due.minute;
        reminders = [for (final minutes in before) latest - minutes]..sort();
      } else {
        // A day without a time has nothing to be reminded before.
        for (final (_, token) in _reminders) {
          _tokens.remove(token);
        }
      }
    }
    if (time == null && _durationToken != null) {
      // A duration lasts from a time; without one it is text (D18).
      _tokens.remove(_durationToken);
    }
    final nowMinutes = _now.hour * 60 + _now.minute;
    Day next(int time) => time > nowMinutes ? _today : _today.plus(1);
    if (day == null && time != null) {
      day = next(time);
    }
    if (_repeat case final repeat?) {
      day = repeat.firstFrom(day ?? _today);
    }
    // A reminder's time without its day: the task's day, else the next to
    // come (D18).
    final reminderTimes = {
      for (final (named, at) in _reminderTimes)
        ReminderTime(named ?? day ?? next(at), at),
    }.toList()..sort();
    _tokens.sort((a, b) => a.start.compareTo(b.start));
    final title = StringBuffer();
    var from = 0;
    for (final token in _tokens) {
      title.write(_text.substring(from, token.start));
      from = token.end;
    }
    title.write(_text.substring(from));
    return ParsedTask(
      title: title.toString().replaceAll(RegExp(r'\s+'), ' ').trim(),
      tokens: List.unmodifiable(_tokens),
      projectId: _projectId,
      labelIds: List.unmodifiable(_labelIds),
      newLabels: List.unmodifiable(_newLabels),
      locationIds: List.unmodifiable(_locationIds),
      priority: _priority,
      deadline: _deadline,
      date: day == null
          ? null
          : TaskDate(
              day,
              time: time,
              duration: time == null ? null : _duration,
              repeat: _repeat,
            ),
      reminders: reminders,
      reminderTimes: reminderTimes,
    );
  }
}

/// A word of the text, in lower case, and where it is.
class const _Word(final String text, final int start, final int end);
