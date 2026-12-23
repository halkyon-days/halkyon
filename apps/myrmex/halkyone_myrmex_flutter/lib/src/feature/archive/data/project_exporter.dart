import 'dart:typed_data';

import 'package:halkyone_myrmex_flutter/src/feature/archive/model/project_archive.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/model/attachment.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/data/comment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/model/comment.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/data/label_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/model/label.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/project_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_tree.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/stored_project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/data/section_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/model/section.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';

/// Why a project isn't exported.
enum ProjectExportRefusal() {
  /// It is the Inbox, which is never shared (ADR 0052, D3) and holds what
  /// isn't sorted yet.
  inbox,

  /// A file attached in it can't be had now: not on this device, and no
  /// connection, or not uploaded yet by the device that added it.
  fileMissing,
}

/// A project not exported, for [reason].
final class const ProjectExportRefused(final ProjectExportRefusal reason)
    implements Exception {
  @override
  String toString() => 'ProjectExportRefused(${reason.name})';
}

/// What exporting everything made (ADR 0055, D11): an archive per
/// top-level project, the Inbox's where it holds anything, and the names of
/// the projects left out, as a file attached in them can't be had now
/// (`inboxLeftOut` for the Inbox).
typedef ProjectsExport = ({
  List<ProjectArchive> projects,
  ProjectArchive? inbox,
  List<String> leftOut,
  bool inboxLeftOut,
});

/// Writes a project out as a [ProjectArchive] (ADR 0052, D17): it with its
/// sub-projects, theirs too, their sections, tasks and sub-tasks, the
/// comments on those tasks, the files attached to them, opened, and the
/// labels they carry; each as the person sees it, their own settings laid
/// over what is shared. What doesn't open here is left out: nothing tells
/// where it belongs.
class ProjectExporter({
  required final ProjectRepository projects,
  required final SectionRepository sections,
  required final TaskRepository tasks,
  required final CommentRepository comments,
  required final AttachmentRepository attachments,
  required final LabelRepository labels,
}) {
  /// The project [projectId] as an archive; throws [ProjectExportRefused]
  /// where it isn't exported.
  Future<ProjectArchive> export(String projectId) async {
    final allProjects = await projects.all();
    if (allProjects.any((p) => p.id == projectId && p.inbox)) {
      throw const ProjectExportRefused(ProjectExportRefusal.inbox);
    }
    return await _archive(
      projectId,
      allProjects,
      {projectId, ...descendantsOf(allProjects, projectId)},
    );
  }

  /// Every top-level project the person has, as Browse lists them, each
  /// with what is in it, and the Inbox's tasks and sections where it has
  /// any, for the Inbox of the account it is imported into (ADR 0055,
  /// D11). A project whose files can't be had now is left out and named,
  /// the rest exported.
  Future<ProjectsExport> exportAll() async {
    final allProjects = await projects.all();
    final archives = <ProjectArchive>[];
    final leftOut = <String>[];
    for (final (:project, :depth, hasChildren: _) in projectTree(
      allProjects,
    )) {
      if (depth > 0) {
        continue;
      }
      try {
        archives.add(
          await _archive(
            project.id,
            allProjects,
            {project.id, ...descendantsOf(allProjects, project.id)},
          ),
        );
      } on ProjectExportRefused {
        leftOut.add(project.content!.name);
      }
    }
    ProjectArchive? inbox;
    var inboxLeftOut = false;
    if (allProjects.where((p) => p.inbox).firstOrNull case final stored?) {
      try {
        // The Inbox alone: a project under it stands at the top level in
        // Browse, and is exported there.
        final archive = await _archive(stored.id, allProjects, {stored.id});
        if (archive.tasks.isNotEmpty || archive.sections.isNotEmpty) {
          inbox = archive;
        }
      } on ProjectExportRefused {
        inboxLeftOut = true;
      }
    }
    return (
      projects: archives,
      inbox: inbox,
      leftOut: leftOut,
      inboxLeftOut: inboxLeftOut,
    );
  }

  /// The projects [tree] of [allProjects], [projectId] at its top, with
  /// what is in them.
  Future<ProjectArchive> _archive(
    String projectId,
    List<StoredProject> allProjects,
    Set<String> tree,
  ) async {
    final archivedProjects = <Archived<ProjectContent>>[
      for (final project in allProjects)
        if (project.content case final content? when tree.contains(project.id))
          (id: project.id, content: content),
    ];
    final archivedSections = <Archived<SectionContent>>[
      for (final section in await sections.all())
        if (section.content case final content?
            when tree.contains(content.projectId))
          (id: section.id, content: content),
    ];
    final archivedTasks = <Archived<TaskContent>>[
      for (final task in await tasks.all())
        if (task.content case final content?
            when tree.contains(content.projectId))
          (id: task.id, content: content),
    ];
    final taskIds = {for (final task in archivedTasks) task.id};
    final archivedComments = <Archived<CommentContent>>[
      for (final comment in await comments.all())
        if (comment.content case final content?
            when taskIds.contains(content.taskId))
          (id: comment.id, content: content),
    ];
    final archivedAttachments = <Archived<AttachmentContent>>[];
    final files = <String, Uint8List>{};
    for (final attachment in await attachments.all()) {
      final content = attachment.content;
      if (content == null || !taskIds.contains(content.taskId)) {
        continue;
      }
      final file = await attachments.fileOf(attachment, asked: true);
      if (file == null) {
        throw const ProjectExportRefused(ProjectExportRefusal.fileMissing);
      }
      archivedAttachments.add((id: attachment.id, content: content));
      files[content.sha256] = file;
    }
    final labelIds = {
      for (final task in archivedTasks) ...task.content.labelIds,
    };
    return ProjectArchive(
      topId: projectId,
      projects: archivedProjects,
      sections: archivedSections,
      tasks: archivedTasks,
      comments: archivedComments,
      attachments: archivedAttachments,
      labels: <Archived<LabelContent>>[
        for (final label in await labels.all())
          if (label.content case final content?
              when labelIds.contains(label.id))
            (id: label.id, content: content),
      ],
      files: files,
    );
  }
}
