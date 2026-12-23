import 'dart:convert';
import 'dart:developer';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_core/halkyone_core.dart' show StoredDocument;
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/model/comment.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/data/reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/model/reminder_plan.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';

/// What the device told the person already: the tasks assigned to them by
/// others, and the comments by others on their tasks, by ID.
typedef ToldNotices = ({Set<String> assigned, Set<String> comments});

/// Where the device keeps what it told the person.
abstract interface class NoticeStore() {
  /// What was told; none before the first run.
  Future<ToldNotices?> read();

  /// Keeps [told].
  Future<void> write(ToldNotices told);
}

/// [NoticeStore] as JSON on the person's shelf (`notices.json`); one that
/// can't be read counts as none, so that nothing is told twice at once.
class DocumentNoticeStore(final StoredDocument _document)
    implements NoticeStore {
  @override
  Future<ToldNotices?> read() async {
    try {
      final text = await _document.read();
      if (text == null) {
        return null;
      }
      if (jsonDecode(text) case {
        'assigned': final List<Object?> assigned,
        'comments': final List<Object?> comments,
      }) {
        return (
          assigned: {...assigned.whereType<String>()},
          comments: {...comments.whereType<String>()},
        );
      }
    } on Object catch (error) {
      log('What was told is unreadable', name: 'Notices', error: error);
    }
    return null;
  }

  @override
  Future<void> write(ToldNotices told) => _document.write(
    jsonEncode({
      'assigned': [...told.assigned],
      'comments': [...told.comments],
    }),
  );
}

/// The system's notification ID of the notice on the task [taskId]: the
/// same in every run, so that a later one takes its place.
int noticeId(String taskId) => reminderId(taskId, 'notice');

/// Tells the person, after each sync, what others did on their tasks in
/// shared projects (ADR 0052, D11; ADR 0054, D8): a task newly assigned to
/// them by another, and the comments by others, their writers proven (D8),
/// on tasks assigned to them; each once, against what it told before, and
/// nothing on its first run, so that what was there before isn't told.
/// One notice a task, its title the task's, a line for each.
class SharedNotices(
  final NoticeStore _store, {
  required final Future<List<StoredTask>> Function() tasks,
  required final Future<List<StoredComment>> Function() comments,

  /// The shared space of a task, by its ID; none for the person's own.
  required final Future<String?> Function(String taskId) spaceOf,

  /// The person's membership in a shared space, as last read.
  required final String? Function(String space) memberIn,
  required final SpaceFaces faces,

  /// The person's account ID.
  required final String me,

  /// The app's words in the device's language.
  required final Future<AppLocalizations> Function() texts,
  required final ReminderGateway system,
}) {
  /// Finds what is new since the last run, tells it and keeps it as told.
  Future<void> tell() async {
    final told = await _store.read();
    final mine = <String, ({StoredTask task, String space})>{};
    final assigned = <String, String>{};
    for (final task in await tasks()) {
      final content = task.content;
      if (content == null) {
        continue;
      }
      final space = await spaceOf(task.id);
      final membership = space == null ? null : memberIn(space);
      if (space == null ||
          membership == null ||
          content.assigneeId != membership) {
        continue;
      }
      mine[task.id] = (task: task, space: space);
      final by = content.assignedBy;
      if (!content.completed && by != null && by != membership) {
        assigned[task.id] = by;
      }
    }
    final commented = <String, List<StoredComment>>{};
    for (final comment in await comments()) {
      if ((comment.content?.taskId, comment.writtenBy)
          case (
            final taskId?,
            final writer?,
          )
          when writer != me && mine.containsKey(taskId)) {
        (commented[taskId] ??= []).add(comment);
      }
    }
    final now = (
      assigned: assigned.keys.toSet(),
      comments: {
        for (final list in commented.values)
          for (final comment in list) comment.id,
      },
    );
    if (told != null) {
      await _show(told, now, mine, assigned, commented);
    }
    // What is no longer so is forgotten: assigned again, it is told again.
    await _store.write((
      assigned: now.assigned,
      comments: told == null
          ? now.comments
          : {...told.comments.where(now.comments.contains), ...now.comments},
    ));
  }

  Future<void> _show(
    ToldNotices told,
    ToldNotices now,
    Map<String, ({StoredTask task, String space})> mine,
    Map<String, String> assigned,
    Map<String, List<StoredComment>> commented,
  ) async {
    final newlyAssigned = now.assigned.difference(told.assigned);
    final newComments = now.comments.difference(told.comments);
    if (newlyAssigned.isEmpty && newComments.isEmpty) {
      return;
    }
    final l10n = await texts();
    final notices = <TaskNotice>[];
    for (final MapEntry(key: taskId, value: (:task, :space)) in mine.entries) {
      String nameOf(SpaceFace? face) =>
          face == null ? l10n.noticeSomeone : memberNameOf(face);
      final lines = [
        if (newlyAssigned.contains(taskId))
          l10n.noticeAssigned(
            nameOf(
              faces
                  .of(space)
                  .where((face) => face.member == assigned[taskId])
                  .firstOrNull,
            ),
          ),
        for (final comment in commented[taskId] ?? const <StoredComment>[])
          if (newComments.contains(comment.id))
            l10n.noticeComment(
              nameOf(faces.byAccount(space, comment.writtenBy!)),
              comment.content!.text.plainText.trim().split('\n').first,
            ),
      ];
      if (lines.isNotEmpty) {
        notices.add((
          id: noticeId(taskId),
          taskId: taskId,
          title: task.content!.title,
          body: lines.join('\n'),
        ));
      }
    }
    await system.show(notices, channel: l10n.noticesChannel);
  }
}
