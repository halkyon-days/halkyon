import 'dart:developer';

import 'package:halkyone_myrmex_flutter/src/core/sealed/same_time_id.dart';
import 'package:halkyone_myrmex_flutter/src/feature/archive/model/project_archive.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/data/comment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/data/label_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/model/label.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/project_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/data/section_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';

/// Reads a [ProjectArchive] back into the person's projects (ADR 0052, D17),
/// under new IDs: its project at the top level, after the person's own, its
/// sub-projects, sections, tasks, comments and files linked as they were,
/// each task with the person's labels of the same name, made where they
/// have none, and each file sealed anew for its row. Every task keeps what
/// it had, its reminders too, and gets no automatic one; each new ID keeps
/// the time of the one it replaces, so when a task was added stays as it
/// was ([addedAt]).
///
/// Failing partway, it deletes what it wrote, the labels it made too, and
/// throws what failed: an archive is taken whole or not at all.
class ProjectImporter({
  required final ProjectRepository projects,
  required final SectionRepository sections,
  required final TaskRepository tasks,
  required final CommentRepository comments,
  required final AttachmentRepository attachments,
  required final LabelRepository labels,
}) {
  /// Writes [archive], its project in the shared [space] where given, with
  /// all it holds (a project shared, ADR 0052, D17); returns its project's
  /// new ID. [intoInbox], for the Inbox's archive of a file of everything
  /// (ADR 0055, D11), writes what its top holds into the person's own
  /// Inbox instead, beside what it has, and returns the Inbox's ID.
  Future<String> import(
    ProjectArchive archive, {
    String? space,
    bool intoInbox = false,
  }) async {
    final made = _Made();
    try {
      return await _write(
        archive,
        made,
        space,
        inbox: intoInbox ? await projects.ensureInbox() : null,
      );
    } on Object {
      await _takeBack(made);
      rethrow;
    }
  }

  Future<String> _write(
    ProjectArchive archive,
    _Made made,
    String? space, {
    required String? inbox,
  }) async {
    final ids = <String, String>{archive.topId: ?inbox};
    String newId(String old) => ids[old] ??= sameTimeId(old);

    // The person's labels of the same name, else new ones.
    final existing = {
      for (final label in await labels.all())
        if (label.content case final content?)
          content.name.toLowerCase(): label.id,
    };
    var lastLabel = _last([
      for (final label in await labels.all()) label.content?.position,
    ]);
    for (final (:id, :content) in archive.labels) {
      if (existing[content.name.toLowerCase()] case final mine?) {
        ids[id] = mine;
      } else {
        lastLabel += 1;
        final label = await labels.add(
          LabelContent(
            name: content.name,
            color: content.color,
            position: lastLabel,
            favorite: content.favorite,
          ),
        );
        made.labels.add(label);
        ids[id] = label;
      }
    }

    // Projects, each after its parent: the top at the top level, last.
    final topPosition =
        _last([
          for (final project in await projects.all())
            if (project.content case final content?
                when content.parentId == null && !project.inbox)
              content.position,
        ]) +
        1;
    final inArchive = {for (final project in archive.projects) project.id};
    for (final (:id, :content) in _parentsFirst(
      archive.projects,
      parentOf: (project) => project.parentId,
    )) {
      if (inbox != null && id == archive.topId) {
        // The person's Inbox takes its place.
        continue;
      }
      final top = id == archive.topId || !inArchive.contains(content.parentId);
      made.projects.add(
        await projects.save(
          content.copyWith(
            parentId: () => top ? null : newId(content.parentId!),
            position: top ? topPosition : content.position,
          ),
          id: newId(id),
          // The top in [space], the rest in their parents'.
          space: top ? space : null,
        ),
      );
    }

    for (final (:id, :content) in archive.sections) {
      made.sections.add(
        await sections.add(
          content.copyWith(projectId: newId(content.projectId)),
          id: newId(id),
        ),
      );
    }

    final sectionIds = {for (final section in archive.sections) section.id};
    final taskIds = {for (final task in archive.tasks) task.id};
    for (final (:id, :content) in _parentsFirst(
      archive.tasks,
      parentOf: (task) => task.parentId,
    )) {
      made.tasks.add(
        await tasks.addAsIs(
          content.copyWith(
            projectId: newId(content.projectId),
            sectionId: () => sectionIds.contains(content.sectionId)
                ? newId(content.sectionId!)
                : null,
            parentId: () => taskIds.contains(content.parentId)
                ? newId(content.parentId!)
                : null,
            labelIds: [
              for (final label in content.labelIds) ?ids[label],
            ],
          ),
          id: newId(id),
        ),
      );
    }

    for (final (:id, :content) in archive.comments) {
      made.comments.add(
        await comments.add(
          content.on(newId(content.taskId)),
          id: newId(id),
        ),
      );
    }

    final commentIds = {for (final comment in archive.comments) comment.id};
    for (final (:id, :content) in archive.attachments) {
      made.attachments.add(
        await attachments.add(
          (
            name: content.name,
            mimeType: content.mimeType,
            bytes: archive.files[content.sha256]!,
          ),
          taskId: newId(content.taskId),
          commentId: commentIds.contains(content.commentId)
              ? newId(content.commentId!)
              : null,
          id: newId(id),
          addedAt: content.addedAt,
        ),
      );
    }
    return ids[archive.topId]!;
  }

  /// Deletes what [made] names, each kind on its own, so that one failing
  /// leaves none of the others behind.
  Future<void> _takeBack(_Made made) async {
    Future<void> attempt(Future<void> Function() step) async {
      try {
        await step();
      } on Object catch (error, st) {
        log(
          "Taking back an import that failed didn't fully work",
          name: 'ProjectImporter',
          error: error,
          stackTrace: st,
        );
      }
    }

    await attempt(() => attachments.delete(made.attachments));
    await attempt(() => comments.delete(made.comments));
    await attempt(() => tasks.deleteAll(made.tasks));
    await attempt(() => sections.delete(made.sections));
    for (final project in made.projects.reversed) {
      await attempt(() => projects.delete(project));
    }
    for (final label in made.labels) {
      await attempt(() => labels.delete(label));
    }
  }
}

/// What an import wrote, by kind.
class _Made() {
  final labels = <String>[];
  final projects = <String>[];
  final sections = <String>[];
  final tasks = <String>[];
  final comments = <String>[];
  final attachments = <String>[];
}

/// [rows] with each after the row its [parentOf] names, where that is among
/// them; the rest in their order.
List<Archived<T>> _parentsFirst<T>(
  List<Archived<T>> rows, {
  required String? Function(T content) parentOf,
}) {
  final byId = {for (final row in rows) row.id: row};
  final placed = <String>{};
  final ordered = <Archived<T>>[];
  void place(Archived<T> row, Set<String> visiting) {
    if (placed.contains(row.id) || !visiting.add(row.id)) {
      return;
    }
    if (byId[parentOf(row.content)] case final parent?) {
      place(parent, visiting);
    }
    placed.add(row.id);
    ordered.add(row);
  }

  for (final row in rows) {
    place(row, {});
  }
  return ordered;
}

/// The largest of [positions], 0 for none.
double _last(Iterable<double?> positions) => positions.fold(
  0,
  (last, position) => position != null && position > last ? position : last,
);
