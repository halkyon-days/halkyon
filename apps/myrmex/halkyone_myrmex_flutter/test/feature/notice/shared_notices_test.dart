import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_core/halkyone_core.dart' show MemoryDocumentShelf;
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/model/comment.dart';
import 'package:halkyone_myrmex_flutter/src/feature/notice/data/shared_notices.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/data/reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';

import '../../support/memory_reminder_gateway.dart';

/// What others did on the person's tasks in shared projects, told on the
/// device after a sync (ADR 0052, D11; ADR 0054, D8): a task newly assigned
/// to them by another, and comments by others on tasks assigned to them,
/// against what was told before; nothing on the first run, so that what
/// was there before isn't told.
void main() {
  const space = 'space';
  const me = 'me-account';
  late MemoryDocumentShelf shelf;
  late SpaceFaces faces;
  late MemoryReminderGateway system;
  late List<StoredTask> tasks;
  late List<StoredComment> comments;

  SpaceMember member(String id, String name, {bool you = false}) => SpaceMember(
    id: id,
    handle: null,
    displayName: name,
    role: SpaceRole.editor,
    joinedAt: null,
    invited: false,
    you: you,
  );

  setUp(() async {
    shelf = MemoryDocumentShelf();
    faces = SpaceFaces(MemorySpaceFaceStore());
    await faces.open();
    await faces.keep(
      space,
      [
        member('m-me', 'Me', you: true),
        member('m-bob', 'Bob'),
      ],
      accounts: {'m-me': me, 'm-bob': 'bob-account'},
    );
    system = MemoryReminderGateway();
    tasks = [];
    comments = [];
  });

  SharedNotices notices() => SharedNotices(
    DocumentNoticeStore(shelf.document('notices.json')),
    tasks: () async => tasks,
    comments: () async => comments,
    spaceOf: (task) async => task.startsWith('own') ? null : space,
    memberIn: (space) => 'm-me',
    faces: faces,
    me: me,
    texts: () async => lookupAppLocalizations(const Locale('en')),
    system: system,
  );

  StoredTask task(
    String id, {
    String? assignee = 'm-me',
    String? by = 'm-bob',
    bool done = false,
  }) => StoredTask(
    id,
    TaskContent(
      title: 'Task $id',
      projectId: 'p',
      assigneeId: assignee,
      assignedBy: assignee == null ? null : by,
      completedAt: done ? DateTime.utc(2026, 11, 19) : null,
    ),
  );

  StoredComment comment(String id, String on, String text, {String? by}) =>
      StoredComment(
        id,
        CommentContent(
          taskId: on,
          text: noteOf(text),
          writtenAt: DateTime.utc(2026, 11, 19),
        ),
        writtenBy: by,
      );

  List<({String taskId, String title, String body})> shown() => [
    for (final TaskNotice(:taskId, :title, :body) in system.shown)
      (taskId: taskId, title: title, body: body),
  ];

  test('tells nothing on the first run, what was there before kept as '
      'told', () async {
    tasks = [task('t1')];
    comments = [comment('c1', 't1', 'Oak', by: 'bob-account')];

    await notices().tell();
    await notices().tell();

    expect(system.shown, isEmpty);
  });

  test('tells a task newly assigned to the person by another, once, in '
      'the Shared projects channel', () async {
    await notices().tell();
    tasks = [task('t1')];

    await notices().tell();
    await notices().tell();

    expect(shown(), [
      (taskId: 't1', title: 'Task t1', body: 'Bob assigned this to you'),
    ]);
    expect(system.shownChannel, 'Shared projects');
  });

  test('tells no task the person assigned themselves, assigned to another '
      'or nobody, done, or in their own projects', () async {
    await notices().tell();
    tasks = [
      task('t1', by: 'm-me'),
      task('t2', assignee: 'm-bob'),
      task('t3', assignee: null),
      task('t4', done: true),
      task('own1'),
    ];

    await notices().tell();

    expect(system.shown, isEmpty);
  });

  test('tells a task assigned to the person again, after it was '
      "another's", () async {
    tasks = [task('t1')];
    await notices().tell();
    tasks = [task('t1', assignee: 'm-bob', by: 'm-me')];
    await notices().tell();
    tasks = [task('t1')];

    await notices().tell();

    expect(shown().map((notice) => notice.taskId), ['t1']);
  });

  test("tells others' comments on the person's tasks, each once, its "
      'first line, one notice a task with every new comment', () async {
    tasks = [task('t1'), task('t2', assignee: 'm-bob', by: 'm-me')];
    await notices().tell();
    comments = [
      comment('c1', 't1', 'Oak, not pine\nOr walnut', by: 'bob-account'),
      comment('c2', 't1', 'Mine', by: me),
      comment('c3', 't1', 'Unproven'),
      comment('c4', 't2', "On Bob's task", by: 'bob-account'),
      comment('c5', 't1', 'And stain it', by: 'bob-account'),
    ];

    await notices().tell();
    await notices().tell();

    expect(shown(), [
      (
        taskId: 't1',
        title: 'Task t1',
        body: 'Bob: Oak, not pine\nBob: And stain it',
      ),
    ]);
  });

  test('says "Someone" for a member the device doesn\'t know, and puts '
      'the assignment before the comments', () async {
    await notices().tell();
    tasks = [task('t1', by: 'm-gone')];
    comments = [comment('c1', 't1', 'Hello', by: 'gone-account')];

    await notices().tell();

    expect(shown(), [
      (
        taskId: 't1',
        title: 'Task t1',
        body: 'Someone assigned this to you\nSomeone: Hello',
      ),
    ]);
  });

  test("a notice's ID is its task's, the same in every run", () async {
    await notices().tell();
    tasks = [task('t1')];
    await notices().tell();
    comments = [comment('c1', 't1', 'Hello', by: 'bob-account')];
    await notices().tell();

    expect(system.shown, hasLength(2));
    expect(system.shown.first.id, system.shown.last.id);
    expect(system.shown.first.id, noticeId('t1'));
  });
}
