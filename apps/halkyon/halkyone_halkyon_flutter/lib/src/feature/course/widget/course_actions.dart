import 'dart:async';

import 'package:halkyone_halkyon_core/core/sync/uuid_time.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/course_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

// What a course's options are and do, the same on its card in the library
// and on its own screen (ADR 0079, A6), as a studyset's are.

/// One of a course's options.
enum CourseOption() {
  edit,
  archive,
  unarchive,
  delete,
  info,
}

/// An option as its menus show it: what it is, its icon and its name, and
/// whether it destroys (deleting), in the error colour.
typedef CourseOptionEntry = ({
  CourseOption option,
  IconData icon,
  String label,
  bool destroys,
});

/// [course]'s options, in order: edit, unless the person only follows it;
/// archive or unarchive, theirs alone; delete, where it is theirs (someone
/// else's is left from its members' sheet); what there is to know about it.
/// Share is a button beside the menu, not in it.
List<CourseOptionEntry> courseOptions(AppLocalizations l10n, Course course) => [
  if (!course.viewOnly)
    (
      option: CourseOption.edit,
      icon: LucideIcons.pencil,
      label: l10n.studysetMenuEdit,
      destroys: false,
    ),
  if (course.isArchived)
    (
      option: CourseOption.unarchive,
      icon: LucideIcons.archiveRestore,
      label: l10n.studysetMenuUnarchive,
      destroys: false,
    )
  else
    (
      option: CourseOption.archive,
      icon: LucideIcons.archive,
      label: l10n.studysetMenuArchive,
      destroys: false,
    ),
  if (course.owned)
    (
      option: CourseOption.delete,
      icon: LucideIcons.trash2,
      label: l10n.studysetMenuDelete,
      destroys: true,
    ),
  (
    option: CourseOption.info,
    icon: LucideIcons.info,
    label: l10n.moreInfo,
    destroys: false,
  ),
];

/// Does [option] for [course]. [onDeleting] runs once deleting it is
/// confirmed, before it goes, as to leave its screen.
Future<void> doCourseOption(
  BuildContext context,
  CourseOption option,
  Course course, {
  VoidCallback? onDeleting,
}) async {
  final courses = PersonDependencies.of(context).courses;
  final l10n = AppLocalizations.of(context);
  switch (option) {
    case CourseOption.edit:
      if (await showCourseSheet(context, initial: course.content)
          case final content? when content != course.content) {
        await courses.update(course.id, content);
      }
    case CourseOption.archive || CourseOption.unarchive:
      // Tidying up, not destroying: an Undo rather than a question, as a
      // studyset's.
      final archive = option == CourseOption.archive;
      final done = archive
          ? courses.archive(course.id)
          : courses.unarchive(course.id);
      showUndoSnackBar(
        context,
        message: archive ? l10n.courseArchived : l10n.courseUnarchived,
        onUndo: () => unawaited(
          archive ? courses.unarchive(course.id) : courses.archive(course.id),
        ),
      );
      await done;
    case CourseOption.delete:
      if (await confirmDestructiveAction(
        context,
        title: l10n.courseDeleteTitle(course.content.title),
        message: l10n.courseDeleteMessage,
        confirmLabel: l10n.courseDeleteConfirm,
      )) {
        onDeleting?.call();
        await courses.delete(course.id);
      }
    case CourseOption.info:
      await _showCourseInfo(context, course);
  }
}

/// What there is to know about [course]: when it was made, how far it is,
/// and its id.
Future<void> _showCourseInfo(BuildContext context, Course course) {
  final l10n = AppLocalizations.of(context);
  final created = uuidV7Time(course.id);
  return showMoreInfoSheet(context, [
    (
      title: null,
      rows: [
        if (created != null)
          (
            label: l10n.moreInfoCreated,
            value: infoTime(context, created),
            copyable: false,
          ),
        (
          label: l10n.moreInfoSteps,
          value: l10n.courseStepsDone(course.doneCount, course.steps.length),
          copyable: false,
        ),
      ],
    ),
    (
      title: null,
      rows: [(label: l10n.moreInfoCourseId, value: course.id, copyable: true)],
    ),
  ]);
}
