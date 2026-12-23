import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/model/filter_query.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/repeat.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';

/// Filters' language (ADR 0033, D35), on the device alone.
void main() {
  const today = Day(2026, 11, 6);
  const world = FilterWorld(
    today: today,
    projects: {
      'work': (name: 'Halkyon Work', parentId: null),
      'docs': (name: 'Docs', parentId: 'work'),
      'home': (name: 'Zuhause', parentId: null),
    },
    sections: {'errands': 'Errands'},
    labels: {'l1': 'Einkauf', 'l2': 'waiting'},
  );

  OpenTask task({
    String project = 'home',
    String? section,
    String? parent,
    String title = 'Task',
    String description = '',
    TaskDate? date,
    Day? deadline,
    Priority priority = Priority.none,
    List<String> labels = const [],
    DateTime? done,
  }) => (
    id: title,
    content: TaskContent(
      title: title,
      description: noteOf(description),
      projectId: project,
      sectionId: section,
      parentId: parent,
      date: date,
      deadline: deadline,
      priority: priority,
      labelIds: labels,
      completedAt: done,
    ),
  );

  FilterQuery query(String text) => switch (FilterQuery.parse(text)) {
    FilterRead(:final query) => query,
    FilterUnread(:final near) => fail('$text not read, near "$near"'),
  };

  bool hits(String text, OpenTask task) => query(text).matches(task, world);

  group('dates', () {
    final due = task(date: const TaskDate(today));
    final tomorrow = task(date: TaskDate(today.plus(1)));
    final late = task(date: TaskDate(today.plus(-1)));
    final none = task();

    test('today, tomorrow, yesterday', () {
      expect(hits('today', due), isTrue);
      expect(hits('today', tomorrow), isFalse);
      expect(hits('tomorrow', tomorrow), isTrue);
      expect(hits('yesterday', late), isTrue);
    });

    test('overdue is what is dated before today', () {
      expect(hits('overdue', late), isTrue);
      expect(hits('od', late), isTrue);
      expect(hits('overdue', due), isFalse);
      expect(hits('overdue', none), isFalse);
    });

    test('a number of days starts today, and leaves out the overdue', () {
      expect(hits('7 days', due), isTrue);
      expect(hits('7 days', task(date: TaskDate(today.plus(6)))), isTrue);
      expect(hits('7 days', task(date: TaskDate(today.plus(7)))), isFalse);
      expect(hits('next 7 days', late), isFalse);
    });

    test('no date, and a day named', () {
      expect(hits('no date', none), isTrue);
      expect(hits('no date', due), isFalse);
      expect(hits('2026-11-06', due), isTrue);
      expect(hits('before: 2026-11-07', due), isTrue);
      expect(hits('after: 2026-11-06', due), isFalse);
      expect(hits('after: 2026-11-05', due), isTrue);
      expect(hits('before: 2026-11-07', none), isFalse);
    });

    test('a time, and a recurrence', () {
      expect(hits('no time', due), isTrue);
      expect(hits('no time', none), isFalse);
      expect(
        hits('no time', task(date: const TaskDate(today, time: 60))),
        isFalse,
      );
      expect(hits('recurring', due), isFalse);
      expect(
        hits(
          'recurring',
          task(
            date: const TaskDate(
              today,
              repeat: Repeat(RepeatUnit.day),
            ),
          ),
        ),
        isTrue,
      );
    });

    test('a deadline', () {
      expect(hits('deadline', task(deadline: today)), isTrue);
      expect(hits('deadline', none), isFalse);
      expect(hits('no deadline', none), isTrue);
    });
  });

  group('what a task belongs to', () {
    test('priorities, p4 being none', () {
      expect(hits('p1', task(priority: Priority.p1)), isTrue);
      expect(hits('p1', task(priority: Priority.p2)), isFalse);
      expect(hits('p4', task()), isTrue);
      expect(hits('p4', task(priority: Priority.p3)), isFalse);
    });

    test('a project by its name, with spaces, whatever the case', () {
      expect(hits('#halkyon work', task(project: 'work')), isTrue);
      expect(hits('#Halkyon Work', task(project: 'docs')), isFalse);
    });

    test('## takes in its sub-projects', () {
      expect(hits('##Halkyon Work', task(project: 'docs')), isTrue);
      expect(hits('##Halkyon Work', task()), isFalse);
    });

    test('a section, a label, and no labels', () {
      expect(hits('/errands', task(section: 'errands')), isTrue);
      expect(hits('/errands', task()), isFalse);
      expect(hits('@einkauf', task(labels: ['l1'])), isTrue);
      expect(hits('@einkauf', task(labels: ['l2'])), isFalse);
      expect(hits('no labels', task()), isTrue);
      expect(hits('no labels', task(labels: ['l1'])), isFalse);
    });

    test('* stands for anything in a name', () {
      expect(hits('#Halkyon*', task(project: 'work')), isTrue);
      expect(hits('@*ing', task(labels: ['l2'])), isTrue);
      expect(hits('@*ing', task(labels: ['l1'])), isFalse);
    });

    test('a name that is no project matches nothing, and is no mistake', () {
      expect(hits('#Nowhere', task()), isFalse);
    });

    test('sub-tasks, and words in a task', () {
      expect(hits('subtask', task(parent: 'x')), isTrue);
      expect(hits('!subtask', task(parent: 'x')), isFalse);
      expect(hits('search: milk', task(title: 'Buy MILK')), isTrue);
      expect(hits('search: milk', task(description: 'milk')), isTrue);
      expect(hits('search: milk', task(title: 'Buy eggs')), isFalse);
    });
  });

  group('putting them together', () {
    final urgent = task(priority: Priority.p1, date: const TaskDate(today));
    final later = task(priority: Priority.p1);

    test('& and |, & first', () {
      expect(hits('today & p1', urgent), isTrue);
      expect(hits('today & p1', later), isFalse);
      expect(hits('today | p1', later), isTrue);
      expect(hits('p2 | today & p1', urgent), isTrue);
      expect(hits('p2 | today & p3', urgent), isFalse);
    });

    test('! and parentheses', () {
      expect(hits('!today', later), isTrue);
      expect(hits('!today', urgent), isFalse);
      expect(hits('!!today', urgent), isTrue);
      expect(hits('(p2 | p1) & today', urgent), isTrue);
      expect(hits('!(p1 & today)', urgent), isFalse);
    });

    test('never what is done', () {
      expect(
        hits('p1', task(priority: Priority.p1, done: DateTime(2026))),
        isFalse,
      );
      expect(hits('!p2', task(done: DateTime(2026))), isFalse);
    });
  });

  group('German', () {
    test('its words read as the English ones', () {
      final due = task(date: const TaskDate(today));
      expect(hits('heute', due), isTrue);
      expect(hits('Morgen', task(date: TaskDate(today.plus(1)))), isTrue);
      expect(hits('überfällig', task(date: TaskDate(today.plus(-1)))), isTrue);
      expect(hits('ohne datum', task()), isTrue);
      expect(hits('7 tage', due), isTrue);
      expect(hits('nächste 7 tage', due), isTrue);
      expect(hits('ohne labels', task()), isTrue);
      expect(hits('wiederkehrend', due), isFalse);
      expect(hits('frist', task(deadline: today)), isTrue);
      expect(hits('suche: milch', task(title: 'Milch')), isTrue);
    });
  });

  group('what it refuses, saying where', () {
    String? near(String text) => switch (FilterQuery.parse(text)) {
      FilterRead() => null,
      FilterUnread(:final near) => near,
    };

    test('a word it does not know', () {
      expect(near('today & someday'), 'someday');
      expect(near('banana'), 'banana');
    });

    test('nothing at all, and what is left dangling', () {
      expect(near(''), '');
      expect(near('   '), '');
      expect(near('today &'), '');
      expect(near('| today'), '| today');
      expect(near('(today'), '');
      expect(near('today)'), ')');
      expect(near('#'), '#');
      expect(near('before: soon'), 'before: soon');
      expect(near('0 days'), '0 days');
    });
  });

  group('the tasks a filter shows', () {
    test('dated first, the nearest first, then by priority', () {
      final tasks = [
        task(title: 'none', priority: Priority.p1),
        task(title: 'later', date: TaskDate(today.plus(2))),
        task(title: 'soon', date: const TaskDate(today)),
      ];
      expect(
        [
          for (final task in tasksOfFilter(query('p1 | !p1'), tasks, world))
            task.id,
        ],
        ['soon', 'later', 'none'],
      );
    });
  });

  group('who it is assigned to (ADR 0052, D9)', () {
    const people = FilterWorld(
      today: today,
      projects: {
        'garden': (name: 'Garden', parentId: null),
        'home': (name: 'Zuhause', parentId: null),
      },
      membership: {'garden': 'm-me'},
      members: {
        'garden': {
          'm-me': (handle: 'me', name: 'Me Myself'),
          'm-bob': (handle: 'bob', name: 'Bob Builder'),
          'm-cleo': (handle: null, name: 'Cleo'),
        },
      },
    );
    OpenTask assigned({String? to, String? by, String project = 'garden'}) => (
      id: 't',
      content: TaskContent(
        title: 't',
        projectId: project,
        assigneeId: to,
        assignedBy: by,
      ),
    );
    bool hit(String text, OpenTask task) => query(text).matches(task, people);

    test('to me, to others, to nobody', () {
      final mine = assigned(to: 'm-me', by: 'm-bob');
      final bobs = assigned(to: 'm-bob', by: 'm-me');
      final nobodys = assigned();
      final own = assigned(project: 'home');
      for (final text in ['assigned to: me', 'zugewiesen an: mich']) {
        expect(hit(text, mine), isTrue, reason: text);
        expect(hit(text, bobs), isFalse, reason: text);
        expect(hit(text, nobodys), isFalse, reason: text);
        // Todoist's: nobody is assigned a task of one's own project.
        expect(hit(text, own), isFalse, reason: text);
      }
      for (final text in ['assigned to: others', 'zugewiesen an: andere']) {
        expect(hit(text, bobs), isTrue, reason: text);
        expect(hit(text, mine), isFalse, reason: text);
        expect(hit(text, nobodys), isFalse, reason: text);
      }
      for (final text in ['assigned', 'zugewiesen']) {
        expect(hit(text, mine), isTrue, reason: text);
        expect(hit(text, bobs), isTrue, reason: text);
        expect(hit(text, nobodys), isFalse, reason: text);
        expect(hit('!$text', nobodys), isTrue, reason: text);
        expect(hit('!$text', own), isTrue, reason: text);
      }
    });

    test('to someone by their handle or name, * for anything', () {
      final bobs = assigned(to: 'm-bob');
      final cleos = assigned(to: 'm-cleo');
      expect(hit('assigned to: bob', bobs), isTrue);
      expect(hit('assigned to: @bob', bobs), isTrue);
      expect(hit('assigned to: Bob Builder', bobs), isTrue);
      expect(hit('zugewiesen an: bob*', bobs), isTrue);
      expect(hit('assigned to: cleo', cleos), isTrue);
      expect(hit('assigned to: bob', cleos), isFalse);
    });

    test('by me, by someone', () {
      final byMe = assigned(to: 'm-bob', by: 'm-me');
      final byBob = assigned(to: 'm-me', by: 'm-bob');
      for (final text in ['assigned by: me', 'zugewiesen von: mir']) {
        expect(hit(text, byMe), isTrue, reason: text);
        expect(hit(text, byBob), isFalse, reason: text);
      }
      expect(hit('assigned by: bob', byBob), isTrue);
      expect(hit('assigned by: bob', byMe), isFalse);
    });

    test('combined with the rest', () {
      expect(
        hit('#Garden & assigned to: me', assigned(to: 'm-me')),
        isTrue,
      );
      expect(
        hit('assigned to: me | assigned to: bob', assigned(to: 'm-bob')),
        isTrue,
      );
    });

    test('an empty name is not read', () {
      expect(FilterQuery.parse('assigned to:'), isA<FilterUnread>());
      expect(FilterQuery.parse('assigned by:  '), isA<FilterUnread>());
    });
  });
}
