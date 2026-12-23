import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft_review.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/item_actions.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/suggestion_mode.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/suggestion_walks.dart';
import 'package:halkyone_halkyon_flutter/src/feature/note/bloc/note_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/note/widget/edited_ago.dart';
import 'package:halkyone_halkyon_flutter/src/feature/note/widget/note_info.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The notes of the studyset [studysetId], in order, from the [NoteListBloc]
/// above: each with its title and when it was last edited, opening on a
/// tap. With none, it says so. While [reordering], each has a handle to drag
/// it elsewhere instead of its options. Slivers, for a scrolling view to
/// hold: the notes are built as they scroll into view.
class const SliverNoteList({
  required final String studysetId,
  final bool reordering = false,

  /// The space around the notes in the scrolling view.
  final EdgeInsets padding = EdgeInsets.zero,

  /// How many notes show at most, the first ones; all for null. Reordering
  /// shows them all.
  final int? limit,

  /// Whether the note of an id shows, narrowed by the tab's filters; all
  /// for null.
  final bool Function(String id)? shows,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<NoteListBloc, NoteListState>(
        builder: (context, state) {
          final l10n = AppLocalizations.of(context);
          if (!state.loaded) {
            return SliverCentered(
              padding: padding,
              child: const AppLoadingIndicator(),
            );
          }
          if (state.failed && state.notes.isEmpty) {
            // Read once, they show; nothing to add until then.
            return SliverCentered(
              padding: padding,
              child: Text(l10n.notesReadFailed),
            );
          }
          if (state.notes.isEmpty) {
            return SliverCentered(
              padding: padding,
              child: EmptyListMessage(
                icon: LucideIcons.notebookPen,
                title: l10n.notesEmpty,
                hint: l10n.notesEmptyHint,
              ),
            );
          }
          final notes = [
            for (final note in state.notes)
              if (shows?.call(note.id) ?? true) note,
          ];
          if (notes.isEmpty) {
            return SliverCentered(
              padding: padding,
              child: Text(
                l10n.noteFilterNothing,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            );
          }
          if (reordering) {
            return SliverPadding(
              padding: padding,
              sliver: SliverReorderableList(
                itemCount: notes.length,
                onReorderItem: (from, to) => context.read<NoteListBloc>().add(
                  NoteListEventMoveRequested(notes[from].id, to),
                ),
                proxyDecorator: liftWhileDragged,
                itemBuilder: (context, index) {
                  final title = notes[index].content.title;
                  return ListTile(
                    key: ValueKey(notes[index].id),
                    title: CutText(
                      title.isEmpty ? l10n.noteUntitled : title,
                      maxLines: 1,
                    ),
                    trailing: ReorderGrip(index: index),
                  );
                },
              ),
            );
          }
          return SliverMainAxisGroup(
            slivers: [
              // In a suggestion, its notes one at a time (Halkyon's ADR
              // 0065, D17).
              SliverSuggestionWalkButton(
                kind: DraftItemKind.note,
                studysetId: studysetId,
                padding: padding,
              ),
              SliverPadding(
                padding: padding,
                sliver: SliverList.separated(
                  itemCount: math.min(notes.length, limit ?? notes.length),
                  itemBuilder: (context, index) => _NoteTile(
                    key: ValueKey(notes[index].id),
                    studysetId: studysetId,
                    note: notes[index],
                  ),
                  separatorBuilder: (context, _) => const Divider(height: 1),
                ),
              ),
            ],
          );
        },
      );
}

/// One note: its title ("Untitled note" without one) and when it was last
/// edited; its options (edit, delete, more info) behind the … button, or a
/// long press.
class const _NoteTile({
  required final String studysetId,
  required final Note note,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SuggestionMarked(
    kind: DraftItemKind.note,
    inset: true,
    id: note.id,
    child: Builder(builder: _tile),
  );

  Widget _tile(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title = note.content.title;
    final editedAt = note.editedAt;
    void open() {
      if (SuggestionMode.maybeOf(context) case final mode?) {
        mode.onOpen(DraftKey(DraftItemKind.note, note.id));
      } else {
        unawaited(context.push(RoutePaths.note(studysetId, note.id)));
      }
    }

    // A Viewer opens it read-only and changes nothing (Halkyon's ADR 0044,
    // D35).
    final viewOnly = StudysetAccess.of(context).viewOnly;
    final actions = <ItemAction>[
      if (!viewOnly) ...[
        (
          icon: LucideIcons.pencil,
          label: l10n.noteEdit,
          onChosen: open,
          destroys: false,
        ),
        (
          icon: LucideIcons.trash2,
          label: l10n.noteDelete,
          onChosen: () => _delete(context),
          destroys: true,
        ),
      ],
      (
        icon: LucideIcons.info,
        label: l10n.moreInfo,
        onChosen: () =>
            unawaited(showNoteInfo(context, note, studysetId: studysetId)),
        destroys: false,
      ),
    ];
    return MenuAnchor(
      menuChildren: itemActionButtons(context, actions),
      // A long press or a right click lifts it with its options (the
      // developer's feedback of 18 Dec 2026).
      builder: (context, menu, _) => LiftableItem(
        actions: actions,
        child: ListTile(
          title: CutText(
            title.isEmpty ? l10n.noteUntitled : title,
            maxLines: 1,
          ),
          subtitle: editedAt == null
              ? null
              : Text(
                  l10n.noteEdited(editedAgo(l10n, editedAt, now: clock.now())),
                ),
          onTap: open,
          trailing: IconButton(
            icon: const Icon(LucideIcons.ellipsis),
            tooltip: l10n.noteOptions,
            onPressed: () => menu.isOpen ? menu.close() : menu.open(),
          ),
        ),
      ),
    );
  }

  /// Asks, then hands the deletion to the person's note deletions and offers
  /// to undo it for a moment; the deletion outlives this tile.
  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final deletions = PersonDependencies.of(context).noteDeletions;
    if (!await confirmDestructiveAction(
          context,
          title: l10n.noteDeleteTitle,
          message: l10n.noteDeleteMessage,
          confirmLabel: l10n.noteDeleteConfirm,
        ) ||
        !context.mounted) {
      return;
    }
    deletions.delete(note.id);
    showUndoSnackBar(
      context,
      message: l10n.noteDeleted,
      onUndo: () => deletions.undo(note.id),
    );
  }
}
