import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft_review.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/item_actions.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/suggestion_mode.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/bloc/path_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/path_info.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The studyset [studysetId]'s learning paths, from the [PathListBloc]
/// above: each opens to be worked through; completed ones are dimmed; with
/// none, it says so in the middle of the tab. While [reordering], each has
/// a handle to drag it elsewhere instead of its options. Slivers, for a
/// scrolling view to hold: the paths are built as they scroll into view.
class const SliverPathList({
  required final String studysetId,
  final bool reordering = false,

  /// The space around the paths in the scrolling view.
  final EdgeInsets padding = EdgeInsets.zero,

  /// Whether the path of an id shows, narrowed by the tab's filters, given
  /// the list as it stands; all for null.
  final bool Function(String id, PathListState state)? shows,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<PathListBloc, PathListState>(
        builder: (context, state) => switch (state.importProgress) {
          // An import shows how far it has come above the paths it adds.
          final progress? => SliverMainAxisGroup(
            slivers: [
              SliverPadding(
                padding: padding.copyWith(bottom: 0),
                sliver: SliverToBoxAdapter(
                  child: _ImportProgress(progress: progress),
                ),
              ),
              if (state.paths.isNotEmpty)
                _paths(context, state, padding.copyWith(top: 0)),
            ],
          ),
          null => _paths(context, state, padding),
        },
      );

  Widget _paths(BuildContext context, PathListState state, EdgeInsets padding) {
    final l10n = AppLocalizations.of(context);
    if (!state.loaded) {
      return SliverCentered(
        padding: padding,
        child: const AppLoadingIndicator(),
      );
    }
    if (state.failed && state.paths.isEmpty) {
      // Read once, they show; nothing to add until then.
      return SliverCentered(
        padding: padding,
        child: Text(l10n.pathsReadFailed),
      );
    }
    if (state.paths.isEmpty) {
      // At the top, as a studyset's other empty tabs say it.
      return SliverCentered(
        padding: padding,
        alignment: Alignment.topCenter,
        child: EmptyListMessage(
          icon: LucideIcons.route,
          title: l10n.pathsEmpty,
          hint: l10n.pathsEmptyHint,
        ),
      );
    }
    final paths = [
      for (final path in state.paths)
        if (shows?.call(path.id, state) ?? true) path,
    ];
    if (paths.isEmpty) {
      return SliverCentered(
        padding: padding,
        child: Text(
          AppLocalizations.of(context).pathFilterNothing,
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
          itemCount: paths.length,
          onReorderItem: (from, to) => context.read<PathListBloc>().add(
            PathListEventMoveRequested(paths[from].id, to),
          ),
          proxyDecorator: liftWhileDragged,
          itemBuilder: (context, index) {
            final path = paths[index];
            return ListTile(
              key: ValueKey(path.id),
              leading: const Icon(LucideIcons.route),
              title: TitleWithKicker(
                title: path.content.title,
                kicker: path.content.secondaryTitle,
                titleMaxLines: 1,
              ),
              trailing: ReorderGrip(index: index),
            );
          },
        ),
      );
    }
    return SliverPadding(
      padding: padding,
      sliver: SliverList.separated(
        itemCount: paths.length,
        itemBuilder: (context, index) => _PathTile(
          key: ValueKey(paths[index].id),
          studysetId: studysetId,
          path: paths[index],
          completed: state.completed.contains(paths[index].id),
        ),
        separatorBuilder: (context, _) => const Divider(height: 1),
      ),
    );
  }
}

/// How far an import has come: the path being stored, which of how many,
/// and a bar filling as its steps are stored.
class const _ImportProgress({required final PathImportProgress progress})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            liveRegion: true,
            child: CutText(
              progress.path == 0
                  ? l10n.pathImportReading(progress.paths)
                  : l10n.pathImportStoring(
                      progress.path,
                      progress.paths,
                      progress.title,
                    ),
              style: theme.textTheme.bodyMedium,
              maxLines: 2,
            ),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: progress.done,
            minHeight: 4,
            borderRadius: BorderRadius.circular(2),
          ),
        ],
      ),
    );
  }
}

/// One path: its route, its secondary title above its title, dimmed once
/// completed; its options behind the … button, opening below it, or a long
/// press, opening where the finger is.
class const _PathTile({
  required final String studysetId,
  required final LearningPath path,
  required final bool completed,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SuggestionMarked(
    kind: DraftItemKind.path,
    inset: true,
    id: path.id,
    child: Builder(builder: _tile),
  );

  Widget _tile(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // A Viewer changes nothing in it (Halkyon's ADR 0044, D35); its
    // progress is the person's own.
    final viewOnly = StudysetAccess.of(context).viewOnly;
    final actions = <ItemAction>[
      if (!viewOnly)
        (
          icon: LucideIcons.pencil,
          label: l10n.pathEdit,
          onChosen: () =>
              context.push(RoutePaths.editPath(studysetId, path.id)),
          destroys: false,
        ),
      (
        icon: LucideIcons.rotateCcw,
        label: l10n.pathResetProgress,
        onChosen: () => _reset(context),
        destroys: false,
      ),
      if (!viewOnly)
        (
          icon: LucideIcons.trash2,
          label: l10n.pathDelete,
          onChosen: () => _delete(context),
          destroys: true,
        ),
      (
        icon: LucideIcons.info,
        label: l10n.moreInfo,
        onChosen: () => unawaited(
          showPathInfo(context, pathId: path.id, studysetId: studysetId),
        ),
        destroys: false,
      ),
    ];
    return MenuAnchor(
      menuChildren: itemActionButtons(context, actions),
      // A long press or a right click lifts it with its options (the
      // developer's feedback of 18 Dec 2026).
      builder: (context, menu, _) => LiftableItem(
        actions: actions,
        child: Opacity(
          opacity: completed ? 0.5 : 1,
          child: ListTile(
            leading: const Icon(LucideIcons.route),
            title: TitleWithKicker(
              title: path.content.title,
              kicker: path.content.secondaryTitle,
              titleMaxLines: 1,
            ),
            onTap: () {
              if (SuggestionMode.maybeOf(context) case final mode?) {
                mode.onOpen(DraftKey(DraftItemKind.path, path.id));
              } else {
                unawaited(context.push(RoutePaths.path(studysetId, path.id)));
              }
            },
            trailing: IconButton(
              icon: const Icon(LucideIcons.ellipsis),
              tooltip: l10n.pathOptions,
              onPressed: () {
                if (menu.isOpen) {
                  menu.close();
                  return;
                }
                // Below the button, at the tile's end.
                final box = context.findRenderObject() as RenderBox?;
                menu.open(
                  position: box == null
                      ? null
                      : Offset(box.size.width - 48, box.size.height),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Asks, then starts the path's progress afresh, and offers to undo that
  /// for a moment.
  Future<void> _reset(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<PathListBloc>();
    if (!await confirmDestructiveAction(
          context,
          title: l10n.pathResetTitle,
          message: l10n.pathResetMessage,
          confirmLabel: l10n.pathResetConfirm,
        ) ||
        !context.mounted) {
      return;
    }
    bloc.add(PathListEventResetRequested(path.id));
    showUndoSnackBar(
      context,
      message: AppLocalizations.of(context).pathProgressReset,
      onUndo: () => bloc.add(const PathListEventResetUndone()),
    );
  }

  /// Asks, then hands the deletion to the person's path deletions and offers
  /// to undo it for a moment; the deletion outlives this tile.
  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final deletions = PersonDependencies.of(context).pathDeletions;
    if (!await confirmDestructiveAction(
          context,
          title: l10n.pathDeleteTitle,
          message: l10n.pathDeleteMessage,
          confirmLabel: l10n.pathDeleteConfirm,
        ) ||
        !context.mounted) {
      return;
    }
    deletions.delete(path.id);
    showUndoSnackBar(
      context,
      message: l10n.pathDeleted,
      onUndo: () => deletions.undo(path.id),
    );
  }
}

/// Asks for a new path's title and secondary title; completes with them,
/// or with null when closed without creating.
Future<LearningPathContent?> askForNewPath(BuildContext context) =>
    showAdaptiveSheet<LearningPathContent>(
      context,
      builder: (context) => const _NewPathSheet(),
    );

class const _NewPathSheet() extends StatefulWidget {
  @override
  State<_NewPathSheet> createState() => _NewPathSheetState();
}

class _NewPathSheetState() extends State<_NewPathSheet> {
  final _title = TextEditingController();
  final _secondary = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _secondary.dispose();
    super.dispose();
  }

  void _create() {
    if (_title.text.trim().isEmpty) {
      return;
    }
    Navigator.of(context).pop(
      LearningPathContent.titled(_title.text)
          .withSecondaryTitle(_secondary.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SheetScaffold(
      title: l10n.pathCreateTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            maxLength: TextLimits.title,
            buildCounter: nearLimitCounter,
            controller: _title,
            autofocus: true,
            decoration: requiredDecoration(
              context,
              InputDecoration(labelText: l10n.pathTitleLabel),
              missing: _title.text.trim().isEmpty,
            ),
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            // A book's subtitle fits, as long as a title (the developer's,
            // 19 Dec 2026).
            maxLength: TextLimits.title,
            buildCounter: nearLimitCounter,
            controller: _secondary,
            decoration: InputDecoration(
              labelText: l10n.pathSecondaryTitleLabel,
              hintText: l10n.pathSecondaryTitleHint,
            ),
            onSubmitted: (_) => _create(),
          ),
        ],
      ),
      action: FilledButton(
        onPressed: _title.text.trim().isEmpty ? null : _create,
        child: Text(l10n.pathCreate),
      ),
    );
  }
}
