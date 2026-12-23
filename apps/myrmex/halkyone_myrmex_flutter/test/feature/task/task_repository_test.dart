import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/data/comment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/model/comment.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/data/filter_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/model/saved_filter.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/data/label_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/model/label.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/data/section_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/model/section.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/repeat.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_sealed_row_gateway.dart';

/// The person's tasks, sections and labels, sealed on the way to the
/// instance and opened on the way back (ADR 0033, D5, D6), with libsodium.
void main() {
  final crypto = SodiumAccountCrypto();
  late UnlockedAccountKeys alice;
  late UnlockedAccountKeys bob;
  late MemoryContentKeyGateway keyRows;
  late MemorySealedRowGateway rows;
  final opened = <MyrmexKeys>[];

  const milk = TaskContent(
    title: 'Buy milk',
    projectId: 'inbox',
    date: TaskDate(Day(2026, 11, 2), time: 9 * 60),
    priority: Priority.p1,
  );

  Future<MyrmexKeys> keysOf(UnlockedAccountKeys? account) async {
    final keys = MyrmexKeys(
      keyRows,
      SodiumContentCipher(),
      () async => account,
    );
    opened.add(keys);
    await keys.refresh();
    return keys;
  }

  Future<TaskRepository> device(UnlockedAccountKeys? account) async =>
      TaskRepository.sealed(rows, await keysOf(account));

  setUpAll(() async {
    alice = (await crypto.newAccount('alice password')).keys;
    bob = (await crypto.newAccount('bob password')).keys;
  });

  setUp(() {
    keyRows = MemoryContentKeyGateway();
    rows = MemorySealedRowGateway();
  });

  tearDown(() {
    for (final keys in opened) {
      keys.dispose();
    }
    opened.clear();
  });

  test('a task made on one device reads on another of the account, edited, '
      'done and deleted there', () async {
    final phone = await device(alice);
    final id = await phone.add(milk);
    final laptop = await device(alice);
    expect(await laptop.all(), [StoredTask(id, milk)]);

    final at = DateTime(2026, 11, 2, 9, 30);
    final done = (await laptop.all()).single;
    await withClock(Clock.fixed(at), () => laptop.complete(done));
    expect(
      (await phone.all()).single.content,
      milk.copyWith(completedAt: () => at),
    );
    await phone.complete((await phone.all()).single, done: false);
    expect((await laptop.all()).single.content?.completed, isFalse);

    await laptop.delete(id);
    expect(await phone.all(), isEmpty);
  });

  test('a recurring task done moves on with its deadline, its time kept and '
      'its sub-tasks open again; undone, all of it is as it was', () async {
    final phone = await device(alice);
    final weekly = milk.copyWith(
      date: () => milk.date!.repeating(
        const Repeat(RepeatUnit.week, left: 2),
      ),
      deadline: () => const Day(2026, 11, 3),
    );
    final id = await phone.add(weekly);
    final doneAt = DateTime(2026, 10, 30);
    final sub = TaskContent(
      title: 'Oat',
      projectId: 'inbox',
      parentId: id,
      completedAt: doneAt,
    );
    final subId = await phone.add(sub);
    final other = await phone.add(milk.copyWith(completedAt: () => doneAt));

    final at = DateTime(2026, 11, 2, 9, 30);
    final before = await withClock(
      Clock.fixed(at),
      () => phone.complete(StoredTask(id, weekly)),
    );

    final after = {for (final t in await phone.all()) t.id: t.content};
    expect(
      after[id],
      weekly.copyWith(
        date: () => const TaskDate(
          Day(2026, 11, 9),
          time: 9 * 60,
          repeat: Repeat(RepeatUnit.week, left: 1),
        ),
        deadline: () => const Day(2026, 11, 10),
        completions: [at],
      ),
    );
    expect(after[subId]?.completed, isFalse);
    expect(after[other]?.completed, isTrue);

    await phone.restore(before);
    expect(
      {for (final t in await phone.all()) t.id: t.content},
      {
        id: weekly,
        subId: sub,
        other: milk.copyWith(completedAt: () => doneAt),
      },
    );
  });

  test('a recurring task done leaves its sub-tasks done where the person '
      'turned resetting them off (D4)', () async {
    final phone = await device(alice);
    final weekly = milk.copyWith(
      date: () => milk.date!.repeating(const Repeat(RepeatUnit.week)),
    );
    final id = await phone.add(weekly);
    final doneAt = DateTime(2026, 10, 30);
    final subId = await phone.add(
      TaskContent(
        title: 'Oat',
        projectId: 'inbox',
        parentId: id,
        completedAt: doneAt,
      ),
    );

    final before = await withClock(
      Clock.fixed(DateTime(2026, 11, 2, 9, 30)),
      () => phone.complete(StoredTask(id, weekly), reopenSubTasks: false),
    );

    final after = {for (final t in await phone.all()) t.id: t.content};
    expect(after[id]?.date?.day, const Day(2026, 11, 9));
    expect(after[subId]?.completedAt, doneAt);
    expect([for (final t in before) t.id], [id]);
  });

  group('the automatic reminder (D4)', () {
    Future<TaskRepository> reminding(int? minutes) async =>
        TaskRepository.sealed(
          rows,
          await keysOf(alice),
          automaticReminder: () async => minutes,
        );

    const untimed = TaskContent(
      title: 'Call',
      projectId: 'inbox',
      date: TaskDate(Day(2026, 11, 2)),
    );

    test(
      'a task added with a time and no reminder of its own gets it',
      () async {
        final phone = await reminding(30);
        final timed = await phone.add(milk);
        final own = await phone.add(milk.copyWith(reminders: [10]));
        final dayOnly = await phone.add(untimed);
        final contents = {for (final t in await phone.all()) t.id: t.content};
        expect(contents[timed]?.reminders, [30]);
        expect(contents[own]?.reminders, [10]);
        expect(contents[dayOnly]?.reminders, isEmpty);
      },
    );

    test('a task given a time gets it; one that had a time keeps what the '
        'person left it, none too', () async {
      final phone = await reminding(0);
      final id = await phone.add(untimed);
      await phone.update(
        id,
        untimed.copyWith(
          date: () => const TaskDate(Day(2026, 11, 2), time: 540),
        ),
      );
      var content = (await phone.all()).single.content!;
      expect(content.reminders, [0]);

      await phone.update(id, content.copyWith(reminders: const []));
      await phone.update(
        id,
        content.copyWith(
          reminders: const [],
          date: () => const TaskDate(Day(2026, 11, 3), time: 600),
        ),
      );
      content = (await phone.all()).single.content!;
      expect(content.reminders, isEmpty);
    });

    test('none set, nothing is added', () async {
      final phone = await reminding(null);
      await phone.add(milk);
      expect((await phone.all()).single.content?.reminders, isEmpty);
    });
  });

  test('a recurring task done its last time is done, its sub-tasks as they '
      'were', () async {
    final phone = await device(alice);
    final last = milk.copyWith(
      date: () => milk.date!.repeating(
        const Repeat(RepeatUnit.day, until: Day(2026, 11, 2)),
      ),
    );
    final id = await phone.add(last);
    final at = DateTime(2026, 11, 2, 9, 30);
    await withClock(
      Clock.fixed(at),
      () => phone.complete(StoredTask(id, last)),
    );
    expect(
      (await phone.all()).single.content,
      last.copyWith(completedAt: () => at),
    );
  });

  test(
    'deleting a task deletes its sub-tasks and theirs, and no other',
    () async {
      final phone = await device(alice);
      final parent = await phone.add(milk);
      final child = await phone.add(
        const TaskContent(title: 'Oat', projectId: 'inbox').copyWith(
          parentId: () => parent,
        ),
      );
      await phone.add(
        const TaskContent(title: 'Barista', projectId: 'inbox').copyWith(
          parentId: () => child,
        ),
      );
      final other = await phone.add(milk);

      await phone.delete(parent);

      expect([for (final task in await phone.all()) task.id], [other]);
    },
  );

  test('a task placed elsewhere in its project takes its sub-tasks into its '
      'section; under another task it becomes its sub-task; restoring what '
      'it returns undoes it', () async {
    final tasks = await device(alice);
    final pack = await tasks.add(
      const TaskContent(title: 'Pack', projectId: 'inbox', position: 1),
    );
    final socks = await tasks.add(
      TaskContent(title: 'Socks', projectId: 'inbox', parentId: pack),
    );
    final trip = await tasks.add(
      const TaskContent(title: 'Trip', projectId: 'inbox', position: 2),
    );

    final before = await tasks.place(pack, sectionId: 's', position: 0.5);
    var all = {for (final t in await tasks.all()) t.id: t.content!};
    expect(all[pack]!.sectionId, 's');
    expect(all[pack]!.position, 0.5);
    expect(all[pack]!.parentId, isNull);
    expect(all[socks]!.sectionId, 's', reason: 'its sub-task along');
    expect(all[socks]!.parentId, pack);
    expect(all[trip]!.sectionId, isNull, reason: 'the others stay');

    await tasks.place(trip, sectionId: 's', parentId: pack, position: 3);
    all = {for (final t in await tasks.all()) t.id: t.content!};
    expect(all[trip]!.parentId, pack);
    expect(all[trip]!.sectionId, 's');

    await tasks.restore(before);
    all = {for (final t in await tasks.all()) t.id: t.content!};
    expect(all[pack]!.sectionId, isNull);
    expect(all[pack]!.position, 1);
    expect(all[socks]!.sectionId, isNull);
  });

  test('a task is never placed under itself or its own sub-task', () async {
    final tasks = await device(alice);
    final pack = await tasks.add(
      const TaskContent(title: 'Pack', projectId: 'inbox'),
    );
    final socks = await tasks.add(
      TaskContent(title: 'Socks', projectId: 'inbox', parentId: pack),
    );

    expect(
      () => tasks.place(pack, sectionId: null, parentId: socks, position: 0),
      throwsArgumentError,
    );
    expect(
      () => tasks.place(pack, sectionId: null, parentId: pack, position: 0),
      throwsArgumentError,
    );
    final all = {for (final t in await tasks.all()) t.id: t.content!};
    expect(all[pack]!.parentId, isNull, reason: 'nothing written');
  });

  test('moving tasks to a project takes their sub-tasks along, out of any '
      'section, and a sub-task moved without its parent becomes a task of '
      'its own', () async {
    final tasks = await device(alice);
    final pack = await tasks.add(
      const TaskContent(title: 'Pack', projectId: 'inbox', sectionId: 's'),
    );
    await tasks.add(
      TaskContent(title: 'Socks', projectId: 'inbox', parentId: pack),
    );
    final trip = await tasks.add(
      const TaskContent(title: 'Trip', projectId: 'inbox'),
    );
    final tickets = await tasks.add(
      TaskContent(title: 'Tickets', projectId: 'inbox', parentId: trip),
    );
    await tasks.add(const TaskContent(title: 'Stay', projectId: 'inbox'));

    await tasks.move([pack, tickets], 'travel');

    final all = {for (final t in await tasks.all()) t.content!.title: t};
    expect(all['Pack']!.content!.projectId, 'travel');
    expect(all['Pack']!.content!.sectionId, isNull);
    expect(all['Socks']!.content!.projectId, 'travel');
    expect(all['Socks']!.content!.parentId, pack, reason: 'kept under it');
    expect(all['Tickets']!.content!.projectId, 'travel');
    expect(all['Tickets']!.content!.parentId, isNull, reason: 'left behind');
    expect(all['Trip']!.content!.projectId, 'inbox');
    expect(all['Stay']!.content!.projectId, 'inbox');
  });

  test('duplicating a task copies it with its sub-tasks, theirs too, right '
      'after it among its siblings', () async {
    final tasks = await device(alice);
    final first = await tasks.add(milk.copyWith(position: 1));
    await tasks.add(milk.copyWith(title: 'Next', position: 2));
    final sub = await tasks.add(
      const TaskContent(
        title: 'Oat',
        projectId: 'inbox',
        position: 1,
      ).copyWith(parentId: () => first),
    );
    await tasks.add(
      TaskContent(
        title: 'Bottles',
        projectId: 'inbox',
        parentId: sub,
        completedAt: DateTime(2026, 11, 2),
      ),
    );

    final copy = await tasks.duplicate(first);

    final all = {for (final t in await tasks.all()) t.id: t.content!};
    expect(all, hasLength(7));
    expect(all[copy]!.title, 'Buy milk');
    expect(all[copy]!.position, 1.5, reason: 'between it and the next');
    final copiedSub = all.entries.singleWhere(
      (e) => e.value.parentId == copy,
    );
    expect(copiedSub.value.title, 'Oat');
    expect(copiedSub.key, isNot(sub));
    final copiedBottles = all.values.singleWhere(
      (t) => t.parentId == copiedSub.key,
    );
    expect(copiedBottles.title, 'Bottles');
    expect(copiedBottles.completed, isTrue, reason: 'copied as it was');
  });

  test("deleting a project's or a section's tasks deletes only theirs, "
      'with their sub-tasks', () async {
    final phone = await device(alice);
    final inSection = await phone.add(
      const TaskContent(title: 'A', projectId: 'home', sectionId: 's'),
    );
    await phone.add(
      TaskContent(title: 'A1', projectId: 'home', parentId: inSection),
    );
    final aboveSections = await phone.add(
      const TaskContent(title: 'B', projectId: 'home'),
    );
    final elsewhere = await phone.add(milk);

    await phone.deleteIn('home', sectionId: 's');
    expect(
      {for (final task in await phone.all()) task.id},
      {
        aboveSections,
        elsewhere,
      },
    );

    await phone.deleteIn('home');
    expect([for (final task in await phone.all()) task.id], [elsewhere]);
  });

  test('nothing the instance gets is readable: no title, no project, no '
      'date, not whether it is done', () async {
    final phone = await device(alice);
    final id = await phone.add(milk);
    await phone.complete(StoredTask(id, milk));

    final sealed = rows.byId.values.single;
    expect(sealed.keyId, isNotNull);
    final text = utf8.decode(
      Uint8List.sublistView(sealed.payload),
      allowMalformed: true,
    );
    for (final word in ['milk', 'inbox', '2026', 'completedAt', 'title']) {
      expect(text, isNot(contains(word)), reason: word);
    }
  });

  test("another person's task, a readable one, or one moved to another row "
      'shows locked, never as theirs', () async {
    final id = await (await device(alice)).add(milk);
    final sealed = rows.byId[id]!;
    rows.byId
      ..['moved'] = sealed
      ..['readable'] = (
        keyId: null,
        nonce: null,
        payload: ByteData.sublistView(
          Uint8List.fromList(
            utf8.encode('{"schemaVersion":1,"title":"X","projectId":"p"}'),
          ),
        ),
      );

    expect(
      (await (await device(bob)).all()).where((task) => task.content != null),
      isEmpty,
    );
    expect(
      {
        for (final task in await (await device(alice)).all())
          task.id: task.content,
      },
      {id: milk, 'moved': null, 'readable': null},
    );
  });

  test('a device without the keys reads nothing and writes nothing', () async {
    await (await device(alice)).add(milk);
    final stranger = await device(null);

    expect((await stranger.all()).single.content, isNull);
    await expectLater(stranger.add(milk), throwsA(isA<KeysMissing>()));
    await expectLater(
      stranger.update(rows.byId.keys.single, milk),
      throwsA(isA<KeysMissing>()),
    );
    expect(rows.byId, hasLength(1));
  });

  test('sections and labels are sealed and opened alike, and locked for '
      'anyone else', () async {
    final sections = SectionRepository.sealed(rows, await keysOf(alice));
    const section = SectionContent(name: 'Everyday life', projectId: 'home');
    final id = await sections.add(section);
    expect((await sections.all()).single.content, section);
    expect(
      (await SectionRepository.sealed(
        rows,
        await keysOf(bob),
      ).all()).single.content,
      isNull,
    );
    await sections.delete([id]);
    expect(await sections.all(), isEmpty);

    final labels = LabelRepository.sealed(rows, await keysOf(alice));
    const label = LabelContent(name: 'errand');
    await labels.add(label);
    expect((await labels.all()).single.content, label);
    expect(
      (await LabelRepository.sealed(
        rows,
        await keysOf(bob),
      ).all()).single.content,
      isNull,
    );
    await expectLater(
      LabelRepository.sealed(rows, await keysOf(null)).add(label),
      throwsA(isA<KeysMissing>()),
    );

    final filters = FilterRepository.sealed(rows, await keysOf(alice));
    const filter = FilterContent(name: 'Urgent', query: 'p1');
    await filters.add(filter);
    expect((await filters.all()).last.content, filter);
    expect(
      (await FilterRepository.sealed(
        rows,
        await keysOf(bob),
      ).all()).last.content,
      isNull,
    );
    await expectLater(
      FilterRepository.sealed(rows, await keysOf(null)).add(filter),
      throwsA(isA<KeysMissing>()),
    );

    final comments = CommentRepository.sealed(rows, await keysOf(alice));
    final comment = CommentContent(
      taskId: 't1',
      text: noteOf('Ask the vet'),
      writtenAt: DateTime.utc(2026, 11, 6),
    );
    await comments.add(comment);
    expect((await comments.all()).last.content, comment);
    expect(
      (await CommentRepository.sealed(
        rows,
        await keysOf(bob),
      ).all()).last.content,
      isNull,
    );
    await expectLater(
      CommentRepository.sealed(rows, await keysOf(null)).add(comment),
      throwsA(isA<KeysMissing>()),
    );
  });

  test('a task deleted takes the comments on it and its sub-tasks along, '
      'and no others', () async {
    final keys = await keysOf(alice);
    final comments = CommentRepository.sealed(MemorySealedRowGateway(), keys);
    final tasks = TaskRepository.sealed(
      MemorySealedRowGateway(),
      keys,
      onDeleted: comments.deleteOn,
    );
    final parent = await tasks.add(
      const TaskContent(title: 'Parent', projectId: 'p'),
    );
    final sub = await tasks.add(
      TaskContent(title: 'Sub', projectId: 'p', parentId: parent),
    );
    final other = await tasks.add(
      const TaskContent(title: 'Other', projectId: 'p'),
    );
    final at = DateTime.utc(2026, 11, 6);
    for (final id in [parent, sub, other]) {
      await comments.add(
        CommentContent(taskId: id, text: noteOf(id), writtenAt: at),
      );
    }

    await tasks.delete(parent);

    expect(
      [for (final comment in await comments.all()) comment.content?.taskId],
      [other],
    );
  });

  group('the tasks chosen together (D14) are read once and written in one '
      'go', () {
    late TaskRepository tasks;
    late List<String> ids;
    var changes = 0;

    setUp(() async {
      tasks = TaskRepository.sealed(
        rows,
        await keysOf(alice),
        automaticReminder: () async => 15,
      );
      ids = [
        for (final title in ['Water', 'Post', 'Cook'])
          await tasks.add(TaskContent(title: title, projectId: 'inbox')),
      ];
      await tasks.add(
        TaskContent(title: 'Pot', projectId: 'inbox', parentId: ids.first),
      );
      changes = 0;
      tasks.changes.listen((_) => changes++);
      rows.reads = 0;
    });

    test('deleting takes them and their sub-tasks', () async {
      await tasks.deleteAll(ids.take(2));
      await pumpEventQueue();

      expect(rows.reads, 1);
      expect(changes, 1);
      expect([for (final t in await tasks.all()) t.content?.title], ['Cook']);
    });

    test('changing each, a time gained bringing the automatic reminder; '
        'where this device holds no keys, none is written', () async {
      const timed = TaskDate(Day(2026, 11, 2), time: 540);
      final contents = {
        for (final t in await tasks.all())
          if (ids.take(2).contains(t.id))
            t.id: t.content!.copyWith(date: () => timed),
      };
      rows.reads = 0;

      await tasks.updateAll(contents);
      await pumpEventQueue();

      expect(rows.reads, 1);
      expect(changes, 1);
      final after = {for (final t in await tasks.all()) t.id: t.content!};
      expect(after[ids[0]]?.date, timed);
      expect(after[ids[0]]?.reminders, [15]);
      expect(after[ids[1]]?.reminders, [15]);
      expect(after[ids[2]]?.date, isNull);

      final locked = TaskRepository.sealed(rows, await keysOf(null));
      final before = Map.of(rows.byId);
      await expectLater(
        locked.updateAll({
          for (final id in ids)
            id: const TaskContent(title: 'X', projectId: 'p'),
        }),
        throwsA(isA<KeysMissing>()),
      );
      expect(rows.byId, before);
    });

    test('completing them, undone together', () async {
      final at = DateTime(2026, 11, 2, 9);
      final chosen = (await tasks.all()).where((t) => ids.contains(t.id));
      rows.reads = 0;

      final before = await withClock(
        Clock.fixed(at),
        () => tasks.completeAll(chosen),
      );
      await pumpEventQueue();

      expect(rows.reads, 1);
      expect(changes, 1);
      expect(
        {
          for (final t in await tasks.all())
            t.content!.title: t.content!.completedAt,
        },
        {'Water': at, 'Post': at, 'Cook': at, 'Pot': null},
      );

      await tasks.restore(before);
      expect(
        [for (final t in await tasks.all()) t.content!.completed],
        everyElement(isFalse),
      );
    });

    test('moving them', () async {
      await tasks.move(ids, 'travel');
      await pumpEventQueue();

      expect(rows.reads, 1);
      expect(changes, 1);
      expect(
        [for (final t in await tasks.all()) t.content!.projectId],
        everyElement('travel'),
      );
    });
  });
}
