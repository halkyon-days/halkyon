import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/json_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/data/label_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/model/label.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/data/section_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/model/section.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/repeat.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/model/weather_needs.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

/// Tasks', sections' and labels' payloads (ADR 0033, D6): UTF-8 JSON with
/// their schema's version, read back as written, and never read half.
void main() {
  ByteData json(Object value) =>
      ByteData.sublistView(Uint8List.fromList(utf8.encode(jsonEncode(value))));

  Map<String, Object?> written(ByteData payload) =>
      jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
          as Map<String, Object?>;

  final full = TaskContent(
    title: 'Pilates',
    projectId: 'p',
    description: noteOf('Bring the mat'),
    sectionId: 's',
    parentId: 't',
    position: 3,
    date: const TaskDate(
      Day(2026, 11, 2),
      time: 6 * 60 + 30,
      duration: Duration(minutes: 30),
      repeat: Repeat(
        RepeatUnit.week,
        every: 2,
        weekdays: {DateTime.monday, DateTime.thursday},
        until: Day(2027, 3, 1),
      ),
    ),
    deadline: const Day(2026, 11, 8),
    priority: Priority.p2,
    labelIds: const ['l1', 'l2'],
    reminders: const [30, 0],
    reminderTimes: const [
      ReminderTime(Day(2026, 11, 1), 20 * 60),
      ReminderTime(Day(2026, 11, 2), 6 * 60),
    ],
    completedAt: DateTime(2026, 11, 2, 7),
    completions: [DateTime(2026, 10, 19, 7, 5), DateTime(2026, 10, 22, 6)],
    hideDoneSubTasks: true,
    assigneeId: 'm-bob',
    assignedBy: 'm-alice',
    completedBy: 'm-bob',
    completers: {DateTime(2026, 10, 22, 6): 'm-alice'},
  );

  group('a task', () {
    test('reads back as it was written, in full or barely', () {
      expect(decodeTask(encodeTask(full)), full);
      const bare = TaskContent(title: 'Milk', projectId: 'p');
      expect(decodeTask(encodeTask(bare)), bare);
    });

    test('is written as days, minutes and numbers, and leaves out what it '
        "hasn't", () {
      expect(written(encodeTask(full)), {
        'schemaVersion': 1,
        'title': 'Pilates',
        'projectId': 'p',
        'description': noteOf('Bring the mat').toJson(),
        'sectionId': 's',
        'parentId': 't',
        'position': 3.0,
        'date': {
          'day': '2026-11-02',
          'time': 390,
          'minutes': 30,
          'repeat': {
            'unit': 'week',
            'every': 2,
            'weekdays': [1, 4],
            'until': '2027-03-01',
          },
        },
        'deadline': '2026-11-08',
        'priority': 2,
        'labelIds': ['l1', 'l2'],
        'reminders': [30, 0],
        'reminderTimes': [
          {'day': '2026-11-01', 'time': 1200},
          {'day': '2026-11-02', 'time': 360},
        ],
        'completedAt': DateTime(2026, 11, 2, 7).toUtc().toIso8601String(),
        'completions': [
          DateTime(2026, 10, 19, 7, 5).toUtc().toIso8601String(),
          DateTime(2026, 10, 22, 6).toUtc().toIso8601String(),
        ],
        'hideDoneSubTasks': true,
        'assigneeId': 'm-bob',
        'assignedBy': 'm-alice',
        'completedBy': 'm-bob',
        'completers': {
          DateTime(2026, 10, 22, 6).toUtc().toIso8601String(): 'm-alice',
        },
      });
      expect(
        written(encodeTask(const TaskContent(title: 'Milk', projectId: 'p'))),
        {
          'schemaVersion': 1,
          'title': 'Milk',
          'projectId': 'p',
          'position': 0.0,
        },
      );
    });

    test('of a newer schema, without a title or project, with a day that '
        "isn't one or a time past midnight, isn't read at all", () {
      final base = {'schemaVersion': 1, 'title': 'A', 'projectId': 'p'};
      expect(decodeTask(json(base)), isNotNull);
      for (final broken in [
        {...base, 'schemaVersion': 2},
        {'schemaVersion': 1, 'projectId': 'p'},
        {'schemaVersion': 1, 'title': 'A'},
        {
          ...base,
          'date': {'day': '2026-02-31'},
        },
        {
          ...base,
          'date': {'day': '2026-11-02', 'time': 1440},
        },
        {...base, 'deadline': 'soon'},
        {
          ...base,
          'completions': ['yesterday'],
        },
        for (final repeat in [
          {'unit': 'fortnight'},
          {'unit': 'day', 'every': 0},
          {
            'unit': 'week',
            'weekdays': [8],
          },
          {'unit': 'month', 'monthDay': 32},
          {'unit': 'month', 'monthWeek': 5},
          {'unit': 'day', 'left': -1},
          {'unit': 'day', 'until': 'never'},
        ])
          {
            ...base,
            'date': {'day': '2026-11-02', 'repeat': repeat},
          },
        {...base, 'date': 'today'},
        for (final at in [
          {'day': '2026-11-02'},
          {'day': 'soon', 'time': 60},
          {'day': '2026-11-02', 'time': 1440},
          '2026-11-02 13:00',
        ])
          {
            ...base,
            'reminderTimes': [at],
          },
      ]) {
        expect(decodeTask(json(broken)), isNull, reason: '$broken');
      }
      expect(decodeTask(ByteData(0)), isNull);
    });

    test('recurring in every way reads back as it was written', () {
      for (final repeat in const [
        Repeat(RepeatUnit.day),
        Repeat(RepeatUnit.day, every: 3, fromCompletion: true, left: 4),
        Repeat(RepeatUnit.month, monthDay: 31),
        Repeat(RepeatUnit.month, monthWeek: -1),
        Repeat(RepeatUnit.year, every: 2),
      ]) {
        final task = TaskContent(
          title: 'A',
          projectId: 'p',
          date: const TaskDate(Day(2026, 11, 2)).repeating(repeat),
        );
        expect(decodeTask(encodeTask(task)), task, reason: '$repeat');
      }
    });

    test('of the schema before reminders at a time of their own reads with '
        'none (D18)', () {
      final older = decodeTask(
        json({
          'schemaVersion': 1,
          'title': 'A',
          'projectId': 'p',
          'date': {'day': '2026-11-02', 'time': 540},
          'reminders': [30],
        }),
      );
      expect(older?.reminders, [30]);
      expect(older?.reminderTimes, isEmpty);
      expect(older?.unknown, isEmpty);
    });

    test('what a newer version wrote that this one doesn’t know is kept, '
        'and written back as it was, however the task changes here (D18)', () {
      final newer = {
        'schemaVersion': 1,
        'title': 'A',
        'projectId': 'p',
        'location': {'lat': 52.5, 'lon': 13.4},
        'note': 'kept',
      };
      final read = decodeTask(json(newer))!;
      expect(read.unknown, {
        'location': {'lat': 52.5, 'lon': 13.4},
        'note': 'kept',
      });
      final renamed = read.copyWith(title: 'B');
      expect(written(encodeTask(renamed)), {
        ...newer,
        'title': 'B',
        'position': 0.0,
      });
      expect(decodeTask(encodeTask(renamed)), renamed);
    });

    test('a field it knows wins over one kept as unknown of the same name', () {
      const task = TaskContent(
        title: 'A',
        projectId: 'p',
        unknown: {'title': 'stale', 'extra': 1},
      );
      expect(written(encodeTask(task))['title'], 'A');
      expect(written(encodeTask(task))['extra'], 1);
    });

    test('who it is assigned to, by whom, and who did it, each time too, are '
        'named by their membership (ADR 0052, D7, D8), each time by when '
        'it was done, so that an older version adding a time misses only '
        'its own', () {
      final payload = written(encodeTask(full));
      expect(payload['assigneeId'], 'm-bob');
      expect(payload['assignedBy'], 'm-alice');
      expect(payload['completedBy'], 'm-bob');
      expect(payload['completers'], {
        DateTime(2026, 10, 22, 6).toUtc().toIso8601String(): 'm-alice',
      });

      final older = decodeTask(
        json({
          ...payload,
          'completions': [
            ...payload['completions']! as List<Object?>,
            DateTime.utc(2026, 10, 25, 6).toIso8601String(),
          ],
        }),
      )!;
      expect(older.completions, hasLength(3));
      expect(older.completers, {DateTime(2026, 10, 22, 6): 'm-alice'});
      expect(
        written(encodeTask(const TaskContent(title: 'Milk', projectId: 'p'))),
        isNot(anyOf(contains('assigneeId'), contains('completers'))),
      );
    });

    test('a priority it doesn’t know is none', () {
      expect(
        decodeTask(
          json({
            'schemaVersion': 1,
            'title': 'A',
            'projectId': 'p',
            'priority': 9,
          }),
        )?.priority,
        Priority.none,
      );
    });

    test('the weather it needs (D40) reads back as written, only what it '
        'needs; needing nothing is none', () {
      const needs = TaskContent(
        title: 'Hang the washing out',
        projectId: 'p',
        weather: WeatherNeeds(dry: true, calm: true, from: 1),
      );
      expect(written(encodeTask(needs))['weather'], {
        'dry': true,
        'calm': true,
        'from': 1.0,
      });
      expect(decodeTask(encodeTask(needs)), needs);
      expect(
        written(
          encodeTask(needs.copyWith(weather: () => const WeatherNeeds())),
        ),
        isNot(contains('weather')),
      );
      expect(
        decodeTask(
          json({
            'schemaVersion': 1,
            'title': 'A',
            'projectId': 'p',
            'weather': <String, Object?>{},
          }),
        )?.weather,
        isNull,
      );
    });

    test('weather whose temperature is no number is not read at all', () {
      expect(
        decodeTask(
          json({
            'schemaVersion': 1,
            'title': 'A',
            'projectId': 'p',
            'weather': {'from': 'warm'},
          }),
        ),
        isNull,
      );
    });
  });

  group('a day', () {
    test('reads only as YYYY-MM-DD, and only a day there is', () {
      expect(Day.tryParse('2028-02-29'), const Day(2028, 2, 29));
      expect(Day.tryParse('2026-02-29'), isNull);
      expect(Day.tryParse('2026-1-2'), isNull);
      expect(const Day(2026, 1, 2).toString(), '2026-01-02');
    });

    test('counts and orders across months and a change of clocks', () {
      const first = Day(2026, 10, 24);
      expect(first.plus(8), const Day(2026, 11, 1));
      expect(first.daysUntil(const Day(2026, 11, 1)), 8);
      expect(first < const Day(2026, 11, 1), isTrue);
      expect(const Day(2026, 11, 1) > first, isTrue);
      expect(first.compareTo(first), 0);
    });
  });

  test('a description written as text before D38 reads as a note', () {
    final payload = encodeJson(1, {
      'title': 'Yoga',
      'projectId': 'p',
      'description': 'Bring the mat',
    });

    expect(decodeTask(payload)?.description.text, 'Bring the mat');
  });

  test('a section and a label read back as they were written', () {
    final section = SectionContent(
      name: 'Everyday life',
      projectId: 'p',
      description: noteOf('About everyday life'),
      position: 2,
    );
    expect(decodeSection(encodeSection(section)), section);
    const label = LabelContent(
      name: 'errand',
      color: PaletteColor.carrot,
      position: 1,
    );
    expect(decodeLabel(encodeLabel(label)), label);
    expect(decodeSection(json({'schemaVersion': 1, 'name': 'A'})), isNull);
    expect(decodeLabel(json({'schemaVersion': 2, 'name': 'A'})), isNull);
  });
}
