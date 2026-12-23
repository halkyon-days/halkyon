import 'dart:math';

import 'package:clock/clock.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/row_spaces.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/same_time_id.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/data/own_setting_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/model/own_setting.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/sealed_task_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';

/// The person's tasks (ADR 0033, D6), kept by their [TaskGateway]: sealed rows
/// on Serverpod's engine, which project a task is in, its date and whether it
/// is done in its sealed payload, so the instance learns none of it.
///
/// A task given a time, added so or a time added to it, without reminders
/// of its own gets the person's automatic one ([automaticReminder], minutes
/// before its time, D4); one that had a time keeps what the person left it.
class TaskRepository(
  final TaskGateway _rows, {

  /// The person's automatic reminder, read as it is needed; none: never.
  final Future<int?> Function()? automaticReminder,

  /// Told the tasks deleted, whose comments go with them (D36).
  final Future<void> Function(Set<String> taskIds)? onDeleted,

  /// Told the tasks moved across spaces by their copies' IDs (ADR 0052,
  /// D18), once the copies are written: their comments and files are
  /// copied onto them, the originals going with their tasks. Where it
  /// throws, the copies are taken back and nothing is moved.
  final Future<void> Function(Map<String, String> taskIds)? moveAlong,

  /// What the person keeps of tasks in shared projects for themselves (ADR
  /// 0052, D5); none: nothing is shared.
  final OwnSettingRepository? own,

  /// Which shared space each row is in (ADR 0052, D15); none: none is
  /// shared. A task of a project in one goes in its space, with its key,
  /// and keeps what is each member's own ([TaskOwn]) in [own]'s rows, laid
  /// over it as it is read and split from it as it is written.
  final RowSpaces? spaces,

  /// The person's membership in a shared space, as the device keeps its
  /// members (ADR 0052, D7, D8): who completes or assigns a task there;
  /// none where it isn't known yet.
  final String? Function(String space)? memberIn,
}) {
  /// The tasks in sealed rows on Serverpod's engine ([SealedTaskGateway]).
  factory sealed(
    SealedRowGateway rows,
    MyrmexKeys keys, {
    Future<int?> Function()? automaticReminder,
    Future<void> Function(Set<String> taskIds)? onDeleted,
    Future<void> Function(Map<String, String> taskIds)? moveAlong,
    OwnSettingRepository? own,
    RowSpaces? spaces,
    String? Function(String space)? memberIn,
  }) => TaskRepository(
    SealedTaskGateway(rows, keys, spaces: spaces),
    automaticReminder: automaticReminder,
    onDeleted: onDeleted,
    moveAlong: moveAlong,
    own: own,
    spaces: spaces,
    memberIn: memberIn,
  );

  /// The ID each task moved across spaces here has now, by the one it had
  /// (D18), so that what still holds the old one (an Undo, a sheet open)
  /// changes the task where it is.
  final _movedTo = <String, String>{};

  /// Fires when the tasks changed, here or on the person's other devices.
  Stream<void> get changes => _rows.changes;

  /// Every task, by when it was made; one that doesn't open here with its
  /// content null.
  Future<List<StoredTask>> all() async {
    final mine = (await own?.all())?.tasks ?? const {};
    return [
      for (final (:id, :content) in await _rows.all())
        StoredTask(id, switch ((content, mine[id])) {
          (final content?, final kept?) => kept.applyTo(content),
          _ => content,
        }),
    ];
  }

  /// Keeps a new task and returns its ID; throws [KeysMissing] where this
  /// device can't seal.
  Future<String> add(TaskContent content) async =>
      await _insert(await _reminded(content, before: null));

  /// Keeps [content] as it is, under [id] where given: a task imported
  /// (ADR 0052, D17), which gets no automatic reminder, as it had what the
  /// person gave it. Throws [KeysMissing] where this device can't seal.
  Future<String> addAsIs(TaskContent content, {String? id}) =>
      _insert(content, id: id);

  /// Keeps [content] as a new task; in a shared project, its own part in
  /// the person's own row.
  Future<String> _insert(TaskContent content, {String? id}) async {
    final space = await _spaceOf(content);
    if (!_apart(space)) {
      return await _rows.insert(content, id: id, space: space);
    }
    final kept = await _rows.insert(
      sharedTaskOf(content),
      id: id,
      space: space,
    );
    await own!.put(TaskOwn.of(kept, content));
    return kept;
  }

  /// Whether a task in [space] (null: the person's own) keeps its own part
  /// apart.
  bool _apart(String? space) => own != null && space != null;

  /// The shared space of [content]'s project, whose tasks go there and keep
  /// each member's own part apart; null for the person's own.
  Future<String?> _spaceOf(TaskContent content) async =>
      await spaces?.of('project', content.projectId);

  Future<void> update(String id, TaskContent content) =>
      updateAll({id: content});

  /// Replaces the content of each task [contents] names, read once and
  /// written together (the tasks chosen, D14), so that a hundred tasks
  /// aren't opened a hundred times; throws [KeysMissing] where this device
  /// can't seal, with none written.
  Future<void> updateAll(Map<String, TaskContent> contents) async {
    await _write(
      contents,
      contents.values.any(_mayRemind) ? await all() : null,
    );
  }

  /// Writes [wanted], the automatic reminder added where a task gains a
  /// time ([tasks]: every task as it is, read where one may need it); a
  /// task whose project is in another space than the task is moved there
  /// ([_moveAcross]).
  Future<void> _write(
    Map<String, TaskContent> wanted,
    List<StoredTask>? tasks,
  ) async {
    final contents = {
      for (final MapEntry(:key, :value) in wanted.entries) _now(key): value,
    };
    final was = {
      for (final task in tasks ?? const <StoredTask>[]) task.id: task.content,
    };
    int? minutes;
    var asked = false;
    final written = <String, TaskContent>{};
    for (final MapEntry(key: id, value: content) in contents.entries) {
      if (!_mayRemind(content) || was[id]?.date?.time != null) {
        written[id] = content;
        continue;
      }
      final here = await _remindsHere(content);
      if (!here.gives) {
        written[id] = content;
        continue;
      }
      if (!asked) {
        minutes = await automaticReminder!();
        asked = true;
      }
      written[id] = switch (minutes) {
        final minutes? => content.copyWith(
          reminders: [minutes],
          automaticGiven: here.asAssignee ? true : null,
        ),
        null => content,
      };
    }
    // a row never changes its space, so a task is copied across
    final across = <String, TaskContent>{};
    for (final MapEntry(key: id, value: content) in written.entries) {
      if (spaces case final spaces?
          when await spaces.of('task', id) != await _spaceOf(content)) {
        across[id] = content;
      }
    }
    if (across.isNotEmpty) {
      await _moveAcross(across, tasks ?? await all());
      written.removeWhere((id, _) => across.containsKey(id));
    }
    final shared = {
      for (final MapEntry(key: id, value: content) in written.entries)
        if (_apart(await _spaceOf(content))) id,
    };
    // A shared task's row is written only where its shared part changed:
    // a member's own reminders or labels alone touch nobody else's copy,
    // and a Viewer keeps theirs (ADR 0052, D5, D10, D12).
    final stored = shared.isEmpty
        ? const <String, TaskContent>{}
        : {
            for (final task in tasks ?? await all())
              if (shared.contains(task.id)) task.id: ?task.content,
          };
    await own?.putAll([
      for (final MapEntry(key: id, value: content) in written.entries)
        if (shared.contains(id)) TaskOwn.of(id, content),
    ]);
    await _rows.updateAll({
      for (final MapEntry(key: id, value: content) in written.entries)
        if (!shared.contains(id))
          id: content
        else if (stored[id] case final was
            when was == null || sharedTaskOf(was) != sharedTaskOf(content))
          id: sharedTaskOf(content),
    });
  }

  /// Moves the tasks [moving] into the spaces of their projects (D18): a
  /// row never changes its space (Halkyon's ADR 0044, D14), so each is
  /// written anew there under an ID at the time of its own, its sub-tasks
  /// with it ([tasks]: every task as it is), [moveAlong] copies its
  /// comments and files onto the copy, and the original goes with them.
  /// Where a copy fails, those written are taken back and nothing moves.
  Future<void> _moveAcross(
    Map<String, TaskContent> moving,
    List<StoredTask> tasks,
  ) async {
    // Its sub-tasks go with it into its project, wherever they were not
    // moved too.
    final all = {for (final task in tasks) task.id: ?task.content};
    for (var grew = true; grew;) {
      grew = false;
      for (final MapEntry(key: id, value: content) in all.entries) {
        if (moving[content.parentId] case final parent?
            when !moving.containsKey(id)) {
          moving[id] = content.copyWith(
            projectId: parent.projectId,
            sectionId: () => null,
          );
          grew = true;
        }
      }
    }
    final ids = {for (final id in moving.keys) id: sameTimeId(id)};
    final written = <String>{};
    try {
      // Parents first, so that a copy's parent is in its space before it.
      final placed = <String>{};
      while (placed.length < moving.length) {
        for (final MapEntry(key: id, value: content) in moving.entries) {
          final parent = content.parentId;
          if (placed.contains(id) ||
              (moving.containsKey(parent) && !placed.contains(parent))) {
            continue;
          }
          written.add(
            await _insert(
              content.copyWith(parentId: () => ids[parent] ?? parent),
              id: ids[id],
            ),
          );
          placed.add(id);
        }
      }
      await moveAlong?.call(ids);
    } on Object {
      await _gone(written);
      rethrow;
    }
    for (final MapEntry(key: from, value: to) in ids.entries) {
      _movedTo[from] = to;
    }
    await _gone(ids.keys.toSet());
  }

  /// The ID the task [id] has now, where it moved across spaces on this
  /// device (ADR 0052, D18), else [id]: what a task's sheet follows.
  String idNow(String id) => _now(id);

  /// The ID the task [id] has now, where it moved across spaces here.
  String _now(String id) {
    var now = id;
    for (String? next = _movedTo[now]; next != null; next = _movedTo[now]) {
      now = next;
    }
    return now;
  }

  /// Whether [content] may get the automatic reminder: it has a time and
  /// no reminder of its own.
  bool _mayRemind(TaskContent content) =>
      automaticReminder != null &&
      content.date?.time != null &&
      content.reminders.isEmpty;

  /// [content] with the automatic reminder where it gains a time ([before]
  /// had none).
  Future<TaskContent> _reminded(
    TaskContent content, {
    required TaskContent? before,
  }) async {
    if (!_mayRemind(content) || before?.date?.time != null) {
      return content;
    }
    final here = await _remindsHere(content);
    if (!here.gives) {
      return content;
    }
    return switch (await automaticReminder!()) {
      final minutes? => content.copyWith(
        reminders: [minutes],
        automaticGiven: here.asAssignee ? true : null,
      ),
      null => content,
    };
  }

  /// Whether the person's automatic reminder is theirs to give [content]
  /// here (ADR 0052, D10): in their own project or a shared task assigned
  /// to nobody, as they set its time; one assigned to them, as its
  /// assignee; one assigned to another, never: the assignee's device gives
  /// them theirs ([remindAssigned]).
  Future<({bool gives, bool asAssignee})> _remindsHere(
    TaskContent content,
  ) async {
    if (content.assigneeId == null) {
      return (gives: true, asAssignee: false);
    }
    final me = await _memberFor(content);
    return (gives: me != null && content.assigneeId == me, asAssignee: true);
  }

  /// Gives the person their automatic reminder on the open tasks of shared
  /// projects assigned to them with a time (ADR 0052, D10), where they set
  /// none of their own, and marks each given, so that one they take off
  /// stays off; the mark goes once a task is assigned to another or loses
  /// its time, so that being assigned it again reminds them again. Writes
  /// their own rows alone ([own]); run after each sync.
  Future<void> remindAssigned() async {
    if (own == null || spaces == null) {
      return;
    }
    int? minutes;
    var asked = false;
    final settings = <TaskOwn>[];
    for (final task in await all()) {
      final content = task.content;
      if (content == null || content.completed) {
        continue;
      }
      final space = await _spaceOf(content);
      final me = space == null ? null : memberIn?.call(space);
      if (me == null) {
        continue;
      }
      final theirs = content.assigneeId == me && content.date?.time != null;
      if (!theirs) {
        if (content.automaticGiven) {
          settings.add(
            TaskOwn.of(task.id, content.copyWith(automaticGiven: false)),
          );
        }
        continue;
      }
      if (content.automaticGiven) {
        continue;
      }
      if (!asked) {
        minutes = await automaticReminder?.call();
        asked = true;
      }
      final none = content.reminders.isEmpty && content.reminderTimes.isEmpty;
      settings.add(
        TaskOwn.of(
          task.id,
          content.copyWith(
            automaticGiven: true,
            reminders: none && minutes != null ? [minutes] : null,
          ),
        ),
      );
    }
    if (settings.isNotEmpty) {
      await own!.putAll(settings);
    }
  }

  /// Marks [task] done now, or not done where [done] is false, and returns
  /// every task it changed as it was before, for [restore] to undo it.
  ///
  /// A recurring task (ADR 0033, D7) done moves on to its next day
  /// ([completedContent]), its sub-tasks open again, as Todoist's do; where
  /// not [reopenSubTasks] (the person's setting, D4), they stay as they are.
  Future<List<StoredTask>> complete(
    StoredTask task, {
    bool done = true,
    bool reopenSubTasks = true,
  }) => completeAll([task], done: done, reopenSubTasks: reopenSubTasks);

  /// Marks every one of [chosen] done, as [complete] does each, the tasks
  /// read once and written together (D14); returns every task it changed
  /// as it was before, for [restore] to undo it.
  Future<List<StoredTask>> completeAll(
    Iterable<StoredTask> chosen, {
    bool done = true,
    bool reopenSubTasks = true,
  }) async {
    final now = clock.now();
    final tasks = await all();
    final open = openTasks(tasks);
    final writes = <String, TaskContent>{};
    final before = <StoredTask>[];
    for (final task in chosen) {
      final content = task.content;
      if (content == null || writes.containsKey(task.id)) {
        continue;
      }
      final next = completedContent(
        content,
        now: now,
        done: done,
        by: await _memberFor(content),
      );
      writes[task.id] = next;
      before.add(task);
      final movedOn = done && next.date != content.date;
      if (!movedOn || !reopenSubTasks) {
        continue;
      }
      final below = withSubTasks({task.id}, open)..remove(task.id);
      for (final sub in open) {
        if (below.contains(sub.id) &&
            sub.content.completed &&
            !writes.containsKey(sub.id)) {
          writes[sub.id] = sub.content.copyWith(completedAt: () => null);
          before.add(StoredTask(sub.id, sub.content));
        }
      }
    }
    await _write(writes, tasks);
    return before;
  }

  /// Assigns the tasks [ids] to the member [member] of their shared project
  /// (ADR 0052, D7), by their membership's ID, the person named as who
  /// assigned them; unassigns them where [member] is null.
  Future<void> assign(Iterable<String> ids, String? member) async {
    final tasks = await all();
    final chosen = ids.map(_now).toSet();
    final writes = <String, TaskContent>{};
    for (final task in tasks) {
      if ((task.content, chosen.contains(task.id)) case (
        final content?,
        true,
      )) {
        final by = member == null ? null : await _memberFor(content);
        writes[task.id] = content.copyWith(
          assigneeId: () => member,
          assignedBy: () => by,
        );
      }
    }
    await _write(writes, tasks);
  }

  /// The person's membership in the shared space of [content]'s project;
  /// none for their own, or where it isn't known.
  Future<String?> _memberFor(TaskContent content) async {
    final space = await _spaceOf(content);
    return space == null ? null : memberIn?.call(space);
  }

  /// Writes [tasks] back as they were, undoing what [complete] changed.
  Future<void> restore(List<StoredTask> tasks) => updateAll({
    for (final task in tasks) task.id: ?task.content,
  });

  /// Moves the tasks [ids] to the project [projectId] with their sub-tasks,
  /// theirs too, out of any section; one whose parent stays behind becomes
  /// a task of its own there ([movedTo]).
  Future<void> move(Iterable<String> ids, String projectId) async {
    final tasks = await all();
    await _write(movedTo(openTasks(tasks), ids, projectId), tasks);
  }

  /// Places the task [id] at [position] in [sectionId] of its project,
  /// under [parentId] where given (dragged there, the developer's, 1 Nov,
  /// ADR 0033, D16), its sub-tasks, theirs too, into that section with it;
  /// returns what it changed, as it was, for [restore] to undo. A task is
  /// never placed under itself or under one of its sub-tasks.
  Future<List<StoredTask>> place(
    String id, {
    required String? sectionId,
    required double position,
    String? parentId,
  }) async {
    final tasks = await all();
    final open = openTasks(tasks);
    if (parentId != null && withSubTasks({id}, open).contains(parentId)) {
      throw ArgumentError.value(parentId, 'parentId', 'is $id or under it');
    }
    final writes = placedAt(
      open,
      id,
      sectionId: sectionId,
      parentId: parentId,
      position: position,
    );
    await _write(writes, tasks);
    return [
      for (final task in tasks)
        if (writes.containsKey(task.id)) task,
    ];
  }

  /// Copies the task [id] with its sub-tasks, theirs too, each as it is,
  /// the copy right after it among its siblings, and returns the copy's ID
  /// (the developer's, 1 Nov: the task's menu's Duplicate, as Todoist's).
  Future<String> duplicate(String id) async {
    final tasks = await all();
    final contents = {for (final task in tasks) task.id: ?task.content};
    final original = contents[id];
    if (original == null) {
      throw StateError('No task $id here');
    }
    final after = [
      for (final content in contents.values)
        if (content.parentId == original.parentId &&
            content.projectId == original.projectId &&
            content.sectionId == original.sectionId &&
            content.position > original.position)
          content.position,
    ];
    final position = after.isEmpty
        ? original.position + 1
        : (original.position + after.reduce(min)) / 2;
    final copy = await add(original.copyWith(position: position));
    Future<void> copyBelow(String from, String to) async {
      for (final entry in contents.entries.toList()) {
        if (entry.value.parentId == from) {
          final childCopy = await add(
            entry.value.copyWith(parentId: () => to),
          );
          await copyBelow(entry.key, childCopy);
        }
      }
    }

    await copyBelow(id, copy);
    return copy;
  }

  /// Deletes the task [id] with its sub-tasks, theirs too, together.
  Future<void> delete(String id) => deleteAll([id]);

  /// Deletes the tasks [ids] with their sub-tasks, theirs too, together,
  /// the tasks read once (the tasks chosen, D14).
  Future<void> deleteAll(Iterable<String> ids) async {
    final tasks = await all();
    await _gone(_withDescendants({...ids}, tasks));
  }

  /// Deletes every task in the project [projectId] (or, given, only those
  /// in its section [sectionId]), with their sub-tasks, together.
  Future<void> deleteIn(String projectId, {String? sectionId}) async {
    final tasks = await all();
    await _gone(
      _withDescendants({
        for (final task in tasks)
          if (task.content case final content?
              when content.projectId == projectId &&
                  (sectionId == null || content.sectionId == sectionId))
            task.id,
      }, tasks),
    );
  }

  Future<void> _gone(Set<String> ids) async {
    await _rows.delete(ids);
    await own?.forget(taskIds: ids);
    await onDeleted?.call(ids);
  }

  /// Closes what it holds open.
  Future<void> dispose() => _rows.dispose();

  /// [ids] and every task below them.
  static Set<String> _withDescendants(Set<String> ids, List<StoredTask> all) {
    final found = {...ids};
    var grew = true;
    while (grew) {
      grew = false;
      for (final task in all) {
        if (task.content?.parentId case final parent?
            when found.contains(parent) && found.add(task.id)) {
          grew = true;
        }
      }
    }
    return found;
  }
}
