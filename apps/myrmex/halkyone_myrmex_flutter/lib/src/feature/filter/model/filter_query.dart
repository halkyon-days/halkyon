import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_search.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';

/// What a filter's [FilterQuery] looks tasks up in: the day, and the names
/// tasks refer to by ID.
final class const FilterWorld({
  required final Day today,
  final Map<String, ({String name, String? parentId})> projects = const {},
  final Map<String, String> sections = const {},
  final Map<String, String> labels = const {},

  /// The person's membership in each shared project's space, by the
  /// project's ID (ADR 0052, D7); none in their own.
  final Map<String, String> membership = const {},

  /// The members of each shared project's space, by the project's ID and
  /// their membership, as the device keeps them.
  final Map<String, Map<String, ({String? handle, String name})>> members =
      const {},
});

/// What reading a filter's text came to.
sealed class const FilterParsed();

/// Read.
final class const FilterRead(final FilterQuery query) extends FilterParsed;

/// Not read: [near] is what it stopped at, empty where the text ended too
/// soon.
final class const FilterUnread(final String near) extends FilterParsed;

/// A filter's question to a task (ADR 0033, D35): words joined by `&` and
/// `|`, `&` binding closer, turned round by `!`, grouped by parentheses, as
/// Todoist writes them; English and German alike, whichever language the
/// person types, as a filter syncs to devices in another. Answered on the
/// device alone: the instance reads no task (D5). Done tasks are never
/// matched. Who a task is assigned to and by is Todoist's too (ADR 0052,
/// D9): `assigned to: me`, `others` or a member's handle or name,
/// `assigned by:` the same, `assigned`; a task of the person's own project
/// is assigned to nobody.
final class const FilterQuery._(final _Test _test) {
  /// Reads [text].
  static FilterParsed parse(String text) => _Reader(text).read();

  /// Whether [task] answers, in [world].
  bool matches(OpenTask task, FilterWorld world) =>
      !task.content.completed && _test(task, world);
}

/// The tasks of [tasks] that [query] matches, those with a date first, the
/// nearest first, then by time, priority and place.
List<OpenTask> tasksOfFilter(
  FilterQuery query,
  Iterable<OpenTask> tasks,
  FilterWorld world,
) =>
    [
      for (final task in tasks)
        if (query.matches(task, world)) task,
    ]..sort((a, b) {
      final (ad, bd) = (a.content.date?.day, b.content.date?.day);
      if (ad != bd) {
        if (ad == null) {
          return 1;
        }
        if (bd == null) {
          return -1;
        }
        return ad.compareTo(bd);
      }
      return byTime(a, b);
    });

typedef _Test = bool Function(OpenTask task, FilterWorld world);

/// Words with no value, in both languages, folded as [folded] does.
final Map<String, _Test> _words = {
  for (final MapEntry(key: names, :value) in _namedWords.entries)
    for (final name in names) folded(name): value,
};

Day? _dayOf(OpenTask task) => task.content.date?.day;

final _namedWords = <List<String>, _Test>{
  ['today', 'heute']: (task, world) => _dayOf(task) == world.today,
  ['tomorrow', 'morgen']: (task, world) => _dayOf(task) == world.today.plus(1),
  ['yesterday', 'gestern']: (task, world) =>
      _dayOf(task) == world.today.plus(-1),
  ['overdue', 'od', 'überfällig']: (task, world) => switch (_dayOf(task)) {
    final day? => day < world.today,
    null => false,
  },
  ['no date', 'ohne datum']: (task, _) => task.content.date == null,
  ['no time', 'ohne zeit', 'ohne uhrzeit']: (task, _) =>
      task.content.date != null && task.content.date!.time == null,
  ['recurring', 'wiederkehrend']: (task, _) =>
      task.content.date?.repeat != null,
  ['deadline', 'frist']: (task, _) => task.content.deadline != null,
  ['no deadline', 'ohne deadline', 'ohne frist']: (task, _) =>
      task.content.deadline == null,
  ['no labels', 'ohne labels']: (task, _) => task.content.labelIds.isEmpty,
  // Assigned to anyone (ADR 0052, D9); `!assigned` to nobody.
  ['assigned', 'zugewiesen']: (task, _) => task.content.assigneeId != null,
  ['subtask', 'sub-task', 'unteraufgabe']: (task, _) =>
      task.content.parentId != null,
  ['p1']: (task, _) => task.content.priority == Priority.p1,
  ['p2']: (task, _) => task.content.priority == Priority.p2,
  ['p3']: (task, _) => task.content.priority == Priority.p3,
  ['p4']: (task, _) => task.content.priority == Priority.none,
};

final _days = RegExp(r'^(?:next |nachste )?(\d{1,4}) (?:days?|tage?)$');
final _before = RegExp(r'^(?:before|vor):\s*(.+)$');
final _after = RegExp(r'^(?:after|nach):\s*(.+)$');
final _search = RegExp(r'^(?:search|suche):\s*(.+)$');
final _assignedTo = RegExp(r'^(?:assigned to|zugewiesen an):\s*(.+)$');
final _assignedBy = RegExp(r'^(?:assigned by|zugewiesen von):\s*(.+)$');

/// The person, in either language, as `assigned to:` and `assigned by:`
/// name them.
const _me = {'me', 'mich', 'mir', 'ich'};

/// Everyone else, as `assigned to:` names them.
const _others = {'others', 'andere'};

/// Whether a member of a task's project is called [name]: the person, by
/// one of [_me]; anyone else, by their handle, with or without `@`, or their
/// name, `*` for anything.
bool Function(OpenTask task, FilterWorld world, String? member) _memberNamed(
  String name,
) {
  if (_me.contains(name)) {
    return (task, world, member) =>
        member != null && member == world.membership[task.content.projectId];
  }
  final matches = _namePattern(name.startsWith('@') ? name.substring(1) : name);
  return (task, world, member) {
    final face = world.members[task.content.projectId]?[member];
    return face != null &&
        ((face.handle != null && matches(face.handle!)) || matches(face.name));
  };
}

/// A name with `*` for anything, as a test of a folded name.
bool Function(String name) _namePattern(String pattern) {
  final parts = folded(pattern).split('*').map(RegExp.escape).join('.*');
  final expression = RegExp('^$parts\$', dotAll: true);
  return (name) => expression.hasMatch(folded(name));
}

/// Reads a filter's text, by descent: `|` over `&` over `!` and parentheses
/// over a term, which runs up to the next operator as a name may hold
/// spaces.
class _Reader(final String _text) {
  var _at = 0;

  FilterParsed read() {
    try {
      final test = _or();
      _skipSpaces();
      if (_at < _text.length) {
        throw _Stopped(_text.substring(_at).trim());
      }
      return FilterRead(FilterQuery._(test));
    } on _Stopped catch (stopped) {
      return FilterUnread(stopped.near);
    }
  }

  void _skipSpaces() {
    while (_at < _text.length && _text[_at].trim().isEmpty) {
      _at++;
    }
  }

  /// Takes [char] if it comes next.
  bool _next(String char) {
    _skipSpaces();
    if (_at < _text.length && _text[_at] == char) {
      _at++;
      return true;
    }
    return false;
  }

  _Test _or() {
    var left = _and();
    while (_next('|')) {
      final (first, second) = (left, _and());
      left = (task, world) => first(task, world) || second(task, world);
    }
    return left;
  }

  _Test _and() {
    var left = _not();
    while (_next('&')) {
      final (first, second) = (left, _not());
      left = (task, world) => first(task, world) && second(task, world);
    }
    return left;
  }

  _Test _not() {
    if (_next('!')) {
      final test = _not();
      return (task, world) => !test(task, world);
    }
    if (_next('(')) {
      final test = _or();
      if (!_next(')')) {
        throw _Stopped(_text.substring(_at).trim());
      }
      return test;
    }
    return _term();
  }

  _Test _term() {
    _skipSpaces();
    final start = _at;
    while (_at < _text.length && !'&|()'.contains(_text[_at])) {
      _at++;
    }
    final term = _text.substring(start, _at).trim();
    if (term.isEmpty) {
      throw _Stopped(_text.substring(start).trim());
    }
    return _testOf(term) ?? (throw _Stopped(term));
  }

  _Test? _testOf(String term) {
    if (term.startsWith('##')) {
      return _within(term.substring(2).trim());
    }
    return switch (term[0]) {
      '#' => _named(term.substring(1).trim(), (task, world) sync* {
        if (world.projects[task.content.projectId]?.name case final name?) {
          yield name;
        }
      }),
      '/' => _named(term.substring(1).trim(), (task, world) sync* {
        if (world.sections[task.content.sectionId] case final name?) {
          yield name;
        }
      }),
      '@' => _named(term.substring(1).trim(), (task, world) sync* {
        for (final id in task.content.labelIds) {
          if (world.labels[id] case final name?) {
            yield name;
          }
        }
      }),
      _ => _wordOf(term),
    };
  }

  /// The tasks in a project named [pattern], or below one.
  _Test? _within(String pattern) {
    if (pattern.isEmpty) {
      return null;
    }
    final matches = _namePattern(pattern);
    return (task, world) {
      final seen = <String>{};
      var id = task.content.projectId as String?;
      while (id != null && seen.add(id)) {
        final project = world.projects[id];
        if (project != null && matches(project.name)) {
          return true;
        }
        id = project?.parentId;
      }
      return false;
    };
  }

  _Test? _named(
    String pattern,
    Iterable<String> Function(OpenTask task, FilterWorld world) names,
  ) {
    if (pattern.isEmpty) {
      return null;
    }
    final matches = _namePattern(pattern);
    return (task, world) => names(task, world).any(matches);
  }

  _Test? _wordOf(String term) {
    final word = folded(term).replaceAll(RegExp(r'\s+'), ' ');
    if (_words[word] case final test?) {
      return test;
    }
    if (_days.firstMatch(word) case final match?) {
      final days = int.parse(match[1]!);
      return days == 0
          ? null
          : (task, world) => switch (_dayOf(task)) {
              final day? =>
                !(day < world.today) && day < world.today.plus(days),
              null => false,
            };
    }
    if (Day.tryParse(word) case final named?) {
      return (task, _) => _dayOf(task) == named;
    }
    if (_before.firstMatch(word) case final match?) {
      return switch (Day.tryParse(match[1]!)) {
        final named? => (task, _) => switch (_dayOf(task)) {
          final day? => day < named,
          null => false,
        },
        null => null,
      };
    }
    if (_after.firstMatch(word) case final match?) {
      return switch (Day.tryParse(match[1]!)) {
        final named? => (task, _) => switch (_dayOf(task)) {
          final day? => day > named,
          null => false,
        },
        null => null,
      };
    }
    if (_assignedTo.firstMatch(word) case final match?) {
      final name = match[1]!;
      if (_others.contains(name)) {
        return (task, world) => switch (task.content.assigneeId) {
          final to? => to != world.membership[task.content.projectId],
          null => false,
        };
      }
      final named = _memberNamed(name);
      return (task, world) => named(task, world, task.content.assigneeId);
    }
    if (_assignedBy.firstMatch(word) case final match?) {
      final named = _memberNamed(match[1]!);
      return (task, world) => named(task, world, task.content.assignedBy);
    }
    if (_search.firstMatch(word) case final match?) {
      final wanted = match[1]!;
      return (task, _) => folded(
        '${task.content.title}\n${task.content.description.text}',
      ).contains(wanted);
    }
    return null;
  }
}

final class const _Stopped(final String near) implements Exception;
