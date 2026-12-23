import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/report_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/widget/export_studyset.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/widget/feedback_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/widget/feedback_threads.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/widget/share_button.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/studyset_study_options_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/studyset_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/delete_studyset.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_info.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_move_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_privacy.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

// What a studyset's options are and do, the same wherever a menu of it
// opens (decided 2026-10-12): its card in the library, its own screen, a
// topic beside it; through the StudysetListBloc above them.

/// One of a studyset's options.
enum StudysetOption() {
  edit,
  move,
  studyOptions,

  /// Making it a favourite, or no longer one: its star (the developer's,
  /// 17 Nov 2026).
  favourite,
  unfavourite,
  importContent,
  exportContent,
  reset,
  archive,
  unarchive,
  delete,
  info,
  reportToAuthor,
  feedback,
  discussions,
}

/// An option as its menus show it: what it is, its icon and its name, and
/// whether it destroys (deleting), in the error colour.
typedef StudysetOptionEntry = ({
  StudysetOption option,
  IconData icon,
  String label,
  bool destroys,
});

/// [studyset]'s options, in order: edit, move, its study options, adding
/// it to the favourites or removing it (a topic too: the developer's, 17
/// Nov 2026), import and export content, reset its progress (Add readings
/// to hints moved to the card browser's menu: the developer's, 27 Nov
/// 2026), archive or unarchive, delete,
/// what there is to know about it; at the top level, making it private or
/// not (ADR 0019); for a copy of a published studyset, reporting to its
/// author, its reports and suggestions, and the discussions within it (ADR
/// 0013). A locked studyset, whose key doesn't open here, can only be
/// deleted. A Viewer's shared studyset changes nothing of its content, and
/// the top of a shared one neither moves nor archives (Halkyon's ADR 0044,
/// D23, D29, D30); its Delete, a Viewer's too, opens its Share sheet at the
/// way out for the person (the developer's, 27 Nov 2026).
List<StudysetOptionEntry> studysetOptions(
  AppLocalizations l10n,
  Studyset studyset,
) {
  StudysetOptionEntry entry(
    StudysetOption option,
    IconData icon,
    String label, {
    bool destroys = false,
  }) => (option: option, icon: icon, label: label, destroys: destroys);
  if (studyset.isLocked) {
    // Where its key isn't on this device, it isn't lost (the reading of 22
    // Oct): it can still be archived, as that writes no content.
    return [
      if (!studyset.keysOnDevice && studyset.isArchived)
        entry(
          StudysetOption.unarchive,
          LucideIcons.archiveRestore,
          l10n.studysetMenuUnarchive,
        )
      else if (!studyset.keysOnDevice)
        entry(
          StudysetOption.archive,
          LucideIcons.archive,
          l10n.studysetMenuArchive,
        ),
      entry(
        StudysetOption.delete,
        LucideIcons.trash2,
        l10n.studysetMenuDelete,
        destroys: true,
      ),
    ];
  }
  // A Viewer reads and studies alone (Halkyon's ADR 0044, D30); the top of
  // a shared studyset is left or deleted in its Share sheet, for everyone,
  // and stays at the top level (D23, D29), so neither moves nor archives.
  final changes = !studyset.viewOnly;
  final sharedTop = studyset.isShared && studyset.parentId == null;
  return [
    if (changes)
      entry(StudysetOption.edit, LucideIcons.pencil, l10n.studysetMenuEdit),
    if (changes && !sharedTop)
      entry(
        StudysetOption.move,
        LucideIcons.folderInput,
        l10n.studysetMenuMove,
      ),
    entry(
      StudysetOption.studyOptions,
      LucideIcons.slidersHorizontal,
      l10n.studyOptionsTitle,
    ),
    // Wherever the card's heart is offered, a Viewer's studyset too.
    if (studyset.isStarred)
      entry(
        StudysetOption.unfavourite,
        LucideIcons.heartOff,
        l10n.studysetUnfavorite,
      )
    else
      entry(StudysetOption.favourite, LucideIcons.heart, l10n.studysetFavorite),
    if (changes)
      entry(
        StudysetOption.importContent,
        LucideIcons.fileInput,
        l10n.studysetImportContent,
      ),
    entry(
      StudysetOption.exportContent,
      LucideIcons.fileOutput,
      l10n.studysetMenuExport,
    ),
    entry(StudysetOption.reset, LucideIcons.rotateCcw, l10n.studysetMenuReset),
    if (changes && !sharedTop) ...[
      if (studyset.isArchived)
        entry(
          StudysetOption.unarchive,
          LucideIcons.archiveRestore,
          l10n.studysetMenuUnarchive,
        )
      else
        entry(
          StudysetOption.archive,
          LucideIcons.archive,
          l10n.studysetMenuArchive,
        ),
      entry(
        StudysetOption.delete,
        LucideIcons.trash2,
        l10n.studysetMenuDelete,
        destroys: true,
      ),
    ],
    if (sharedTop)
      entry(
        StudysetOption.delete,
        LucideIcons.trash2,
        l10n.studysetMenuDelete,
        destroys: true,
      ),
    // Making it private or not is in Edit, with what it means one tap
    // away, not a shortcut here (the developer's review of 3 Nov 2026).
    entry(StudysetOption.info, LucideIcons.info, l10n.moreInfo),
    if (fromRelease(studyset.content.published)) ...[
      entry(
        StudysetOption.reportToAuthor,
        LucideIcons.flag,
        l10n.reportToAuthor,
      ),
      entry(
        StudysetOption.feedback,
        LucideIcons.messagesSquare,
        l10n.studysetFeedback,
      ),
      entry(
        StudysetOption.discussions,
        LucideIcons.messageCircleQuestionMark,
        l10n.discussionsTitle,
      ),
    ],
  ];
}

/// [studyset]'s options as a ⋮ (or [icon]) button's menu, each chosen
/// handed to [onSelected].
class const StudysetOptionsButton({
  required final Studyset studyset,
  required final ValueChanged<StudysetOption> onSelected,
  final Widget icon = const Icon(LucideIcons.ellipsisVertical),
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = Theme.of(context).colorScheme.error;
    return PopupMenuButton<StudysetOption>(
      icon: icon,
      tooltip: l10n.studysetOptions,
      onOpened: tick,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final entry in studysetOptions(l10n, studyset))
          PopupMenuItem(
            value: entry.option,
            child: ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(entry.icon, color: entry.destroys ? error : null),
              title: Text(
                entry.label,
                style: TextStyle(color: entry.destroys ? error : null),
              ),
            ),
          ),
      ],
    );
  }
}

/// Does [option] for [studyset], with [all] the person's studysets (read
/// when not given). [onImport] imports content into it, as where the menu
/// is can; [onDeleted] runs once it is deleted, as to close its screen.
Future<void> doStudysetOption(
  BuildContext context,
  StudysetOption option,
  Studyset studyset, {
  required VoidCallback onImport,
  List<Studyset>? all,
  VoidCallback? onDeleted,
}) async {
  final l10n = AppLocalizations.of(context);
  Future<List<Studyset>> everything() async =>
      all ?? await PersonDependencies.of(context).studysets.all();
  switch (option) {
    case StudysetOption.edit:
      final studysets = await everything();
      if (context.mounted) {
        await editStudyset(context, studyset, studysets);
      }
    case StudysetOption.move:
      final studysets = await everything();
      if (context.mounted) {
        await moveStudyset(context, studyset, studysets);
      }
    case StudysetOption.studyOptions:
      await changeStudyOptions(context, studyset);
    case StudysetOption.favourite || StudysetOption.unfavourite:
      // As the card's heart writes it, through the list above the menu.
      toggleFavourite(context, studyset);
    case StudysetOption.importContent:
      onImport();
    case StudysetOption.exportContent:
      await exportStudyset(context, studyset);
    case StudysetOption.reset:
      await resetStudysetProgress(context, studyset);
    case StudysetOption.archive || StudysetOption.unarchive:
      archiveStudyset(
        context,
        studyset,
        archive: option == StudysetOption.archive,
      );
    // The top of a shared studyset goes for everyone, or the person leaves
    // it: where its members are, its Share sheet (D29), pointed to.
    case StudysetOption.delete
        when studyset.isShared && studyset.parentId == null:
      final studysets = await everything();
      if (context.mounted) {
        await openVisibility(
          context,
          studyset: studyset,
          all: studysets,
          published: false,
          openPublish: () =>
              showShareSheet(context, studyset: studyset, all: studysets),
          pointToDeleting: true,
        );
      }
    case StudysetOption.delete:
      deleteStudysetWithUndo(context, studyset, onDeleted: onDeleted);
    case StudysetOption.info:
      await showStudysetInfo(context, studyset);
    case StudysetOption.reportToAuthor:
      if (studyset.content.published case final origin?) {
        await reportStudysetToAuthor(context, origin);
      }
    case StudysetOption.feedback:
      if (studyset.content.published case final origin?) {
        await showStudysetFeedback(
          context,
          publicId: origin.publication,
          title: l10n.studysetFeedback,
        );
      }
    case StudysetOption.discussions:
      if (studyset.content.published case final origin?) {
        // Those within this topic of the release (the whole studyset for
        // its top), named by its own title.
        await context.push(
          RoutePaths.discussions(
            origin.publication,
            topic: origin.item,
            version: origin.version,
            title: studyset.content.title,
          ),
        );
      }
  }
}

/// Edits [studyset]'s title, colour and the like, with what it inherits
/// from the studyset it sits in among [all].
Future<void> editStudyset(
  BuildContext context,
  Studyset studyset,
  List<Studyset> all,
) async {
  final bloc = context.read<StudysetListBloc>();
  final parentId = studyset.parentId;
  final content = await showStudysetSheet(
    context,
    initial: studyset.content,
    // A top-level studyset's privacy, its topics' too (ADR 0019), changed
    // at once, once the person agreed.
    private: parentId == null ? studyset.isPrivate : null,
    onPrivate: parentId == null
        ? (private, agreed) => setStudysetPrivacy(
            context,
            studyset,
            private: private,
            onAgreed: agreed,
          )
        : null,
    insideAnother: parentId != null,
    inheritedColorName: parentId == null ? null : colorNameOf(parentId, all),
    inheritedLanguages: parentId == null
        ? (front: null, back: null)
        : languagesOf(parentId, all),
    studysetId: studyset.id,
  );
  if (content != null && content != studyset.content) {
    bloc.add(StudysetListEventContentChanged(studyset.id, content));
  }
}

/// Archives [studyset], or takes it out of the archive, and offers to undo
/// that: archiving is tidying up, not destroying, so it doesn't ask first.
void archiveStudyset(
  BuildContext context,
  Studyset studyset, {
  required bool archive,
}) {
  final l10n = AppLocalizations.of(context);
  final bloc = context.read<StudysetListBloc>()
    ..add(
      archive
          ? StudysetListEventArchiveRequested(studyset.id)
          : StudysetListEventUnarchiveRequested(studyset.id),
    );
  showUndoSnackBar(
    context,
    message: archive
        ? l10n.libraryStudysetArchived
        : l10n.libraryStudysetUnarchived,
    onUndo: () => bloc.add(
      archive
          ? StudysetListEventUnarchiveRequested(studyset.id)
          : StudysetListEventArchiveRequested(studyset.id),
    ),
  );
}

/// Reports what is wrong with the studyset [origin] names, a copy's, to
/// the author of the published one.
Future<void> reportStudysetToAuthor(
  BuildContext context,
  PublishedRef origin,
) async {
  if (await showReportSheet(context, authorOnly: true)
      case (:final report, toAuthor: _) when context.mounted) {
    await sendReportToAuthor(
      context,
      origin,
      FeedbackTargetKind.studyset,
      report,
    );
  }
}

/// Asks where [studyset] goes among [all] the person's studysets, moves it
/// there and says where it went.
Future<void> moveStudyset(
  BuildContext context,
  Studyset studyset,
  List<Studyset> all,
) async {
  final l10n = AppLocalizations.of(context);
  final bloc = context.read<StudysetListBloc>();
  final messenger = ScaffoldMessenger.of(context);
  final destination = await showMoveSheet(
    context,
    studyset: studyset,
    all: all,
  );
  if (destination == null) {
    return;
  }
  bloc.add(
    StudysetListEventMoveRequested(
      studyset.id,
      parentId: destination.parentId,
      into: destination.into,
    ),
  );
  final name = switch (destination) {
    (into: final into?, parentId: _) => into.title,
    (into: null, parentId: null) => l10n.studysetMoveTopLevel,
    (into: null, parentId: final parentId?) =>
      all.where((each) => each.id == parentId).firstOrNull?.content.title ?? '',
  };
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(l10n.studysetMoved(studyset.content.title, name))),
    );
}

/// Asks first, then moves [studyset], a topic among [all] the person's
/// studysets, to the top level, after the studysets there, and says so: a
/// studyset of its own from then on, which can be published, as only whole,
/// top-level studysets are (the developer's, 17 Nov 2026). The move is the
/// move sheet's own, so a private topic keeps a key of its own.
Future<void> moveToTopLevel(
  BuildContext context,
  Studyset studyset,
  List<Studyset> all,
) async {
  final l10n = AppLocalizations.of(context);
  final bloc = context.read<StudysetListBloc>();
  final messenger = ScaffoldMessenger.of(context);
  final parent = ancestorsOf(studyset.id, all).lastOrNull?.content.title ?? '';
  if (!await confirmDestructiveAction(
    context,
    title: l10n.studysetMoveToTopLevelTitle(studyset.content.title),
    message: l10n.studysetMoveToTopLevelBody(parent),
    confirmLabel: l10n.studysetMoveConfirm,
  )) {
    return;
  }
  bloc.add(StudysetListEventMoveRequested(studyset.id, parentId: null));
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          l10n.studysetMoved(studyset.content.title, l10n.studysetMoveTopLevel),
        ),
      ),
    );
}

/// Shows [studyset]'s study options to change them, and keeps what the
/// person saves, or goes back to the defaults.
Future<void> changeStudyOptions(BuildContext context, Studyset studyset) async {
  final bloc = context.read<StudysetListBloc>();
  final person = PersonDependencies.of(context);
  final defaultNewPerDay = (await person.settings.read()).study.newPerDay;
  // Its practice's limit, where it or a topic in it has scenarios.
  final scenarios = await person.practice.scenarioCountsByStudyset();
  final practice = subtreeOf(
    studyset.id,
    await person.studysets.all(),
  ).any(scenarios.containsKey);
  if (!context.mounted) {
    return;
  }
  final current = studyset.content.studyOptions;
  final choice = await showStudysetStudyOptionsSheet(
    context,
    current: current,
    defaultNewPerDay: defaultNewPerDay,
    practice: practice,
  );
  if (choice case (:final options) when options != current) {
    bloc.add(
      StudysetListEventContentChanged(
        studyset.id,
        studyset.content.withStudyOptions(options),
      ),
    );
  }
}

/// Asks what of [studyset]'s progress, with everything inside it, starts
/// afresh (its flashcards; reading its PDFs and its learning paths, where
/// they have progress), then starts it afresh and offers to undo that for a
/// moment.
Future<void> resetStudysetProgress(
  BuildContext context,
  Studyset studyset,
) async {
  final l10n = AppLocalizations.of(context);
  final bloc = context.read<StudysetListBloc>();
  final parts = await bloc.progressParts(studyset.id);
  if (!context.mounted) {
    return;
  }
  final chosen = await showDialog<({bool cards, bool pdfs, bool paths})>(
    context: context,
    builder: (dialogContext) => _ResetDialog(parts: parts),
  );
  if (chosen == null || !context.mounted) {
    return;
  }
  bloc.add(
    StudysetListEventResetRequested(
      studyset.id,
      cards: chosen.cards,
      pdfs: chosen.pdfs,
      paths: chosen.paths,
    ),
  );
  showUndoSnackBar(
    context,
    message: l10n.studysetResetDone,
    onUndo: () => bloc.add(const StudysetListEventResetUndone()),
  );
}

/// What of a studyset's progress starts afresh: each of [parts] that has
/// any, ticked, to untick; Reset once any is ticked.
class const _ResetDialog({required final StudysetProgressParts parts})
    extends StatefulWidget {
  @override
  State<_ResetDialog> createState() => _ResetDialogState();
}

class _ResetDialogState() extends State<_ResetDialog> {
  late var _cards = widget.parts.cards > 0;
  late var _pdfs = widget.parts.pdfs > 0;
  late var _paths = widget.parts.paths > 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (:cards, :pdfs, :paths) = widget.parts;
    final nothing = cards == 0 && pdfs == 0 && paths == 0;
    Widget part(
      String title,
      String detail, {
      required bool value,
      required ValueChanged<bool> onChanged,
    }) => CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      value: value,
      onChanged: (value) => setState(() => onChanged(value ?? false)),
      title: Text(title),
      subtitle: Text(detail),
    );
    return AlertDialog(
      title: Text(l10n.studysetResetTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              nothing ? l10n.studysetResetNothing : l10n.studysetResetMessage,
            ),
            if (!nothing) const SizedBox(height: 8),
            if (cards > 0)
              part(
                l10n.studysetResetCards,
                l10n.studysetResetCardsDetail(cards),
                value: _cards,
                onChanged: (value) => _cards = value,
              ),
            if (pdfs > 0)
              part(
                l10n.studysetResetPdfs,
                l10n.studysetResetPdfsDetail(pdfs),
                value: _pdfs,
                onChanged: (value) => _pdfs = value,
              ),
            if (paths > 0)
              part(
                l10n.studysetResetPaths,
                l10n.studysetResetPathsDetail(paths),
                value: _paths,
                onChanged: (value) => _paths = value,
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(nothing ? l10n.commonClose : l10n.commonCancel),
        ),
        if (!nothing)
          FilledButton.tonal(
            onPressed: _cards || _pdfs || _paths
                ? () => Navigator.of(
                    context,
                  ).pop((cards: _cards, pdfs: _pdfs, paths: _paths))
                : null,
            child: Text(l10n.studysetResetConfirm),
          ),
      ],
    );
  }
}

/// Makes [studyset] a favourite, or no longer one, through the list of
/// studysets above [context]; taking it away offers Undo, which gives it
/// back its place among the favourites (the developer's, 27 Nov 2026).
void toggleFavourite(BuildContext context, Studyset studyset) {
  final bloc = context.read<StudysetListBloc>()
    ..add(StudysetListEventStarToggled(studyset));
  if (studyset.starredAt case final since?) {
    showUndoSnackBar(
      context,
      message: AppLocalizations.of(context).favouritesRemoved,
      onUndo: () {
        if (!bloc.isClosed) {
          bloc.add(StudysetListEventStarRestored(studyset.id, since));
        }
      },
    );
  }
}
