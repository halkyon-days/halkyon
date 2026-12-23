import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/model/attachment.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/model/comment.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/model/label.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/model/section.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';

/// One row of an archive: its ID where it was exported, and what it held.
typedef Archived<T> = ({String id, T content});

/// A project with its sub-projects as an archive holds it (ADR 0052, D17):
/// their sections, tasks and sub-tasks, comments and attachments, the
/// labels their tasks carry, and each attachment's file, opened, by the
/// hash of its bytes; everything as the person saw it, their own settings
/// laid over it. IDs are those of the rows exported, which an import
/// replaces.
final class const ProjectArchive({
  /// The project exported, at the top of [projects].
  required final String topId,
  required final List<Archived<ProjectContent>> projects,
  final List<Archived<SectionContent>> sections = const [],
  final List<Archived<TaskContent>> tasks = const [],
  final List<Archived<CommentContent>> comments = const [],
  final List<Archived<AttachmentContent>> attachments = const [],
  final List<Archived<LabelContent>> labels = const [],

  /// Each attachment's file, opened, by its SHA-256
  /// ([AttachmentContent.sha256]).
  final Map<String, Uint8List> files = const {},
}) with Equatable {
  /// The project exported.
  ProjectContent get top =>
      projects.firstWhere((project) => project.id == topId).content;

  @override
  List<Object?> get props => [
    topId,
    projects,
    sections,
    tasks,
    comments,
    attachments,
    labels,
    files.keys.toSet(),
  ];
}

/// Why an archive isn't read.
enum ArchiveRefusal() {
  /// It is no archive of a project's: not a zip, or none of Myrmex's.
  notAnArchive,

  /// A newer Myrmex made it, or it is damaged: something in it doesn't
  /// read here, so none of it is taken.
  unreadable,

  /// A file of an attachment is missing from it, or isn't what its
  /// attachment says.
  fileMissing,
}

/// An archive not read, for [reason].
final class const ArchiveRefused(final ArchiveRefusal reason)
    implements Exception {
  @override
  String toString() => 'ArchiveRefused(${reason.name})';
}
