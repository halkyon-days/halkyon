import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/core/sync/uuid_time.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft_review.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/file_size.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/content_counts_line.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/item_actions.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/suggestion_mode.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/bloc/pdf_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/model/deadline_status.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/model/pdf_chapter.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/widget/deadline_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/widget/file_kind_icon.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/content_tab_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/material_menu.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// The studyset's files, the PDFs for now, as [PdfListBloc] above lists
/// them: in the order chosen from the Sort menu ([PdfListToolbar], beside
/// their tab), each with what it holds, how far it is read and its reading
/// deadline, opening on a tap. With none, it says how to add one. While
/// [reordering] in the person's own order, each has a handle to drag it
/// elsewhere instead of its options. Slivers, for a scrolling view to hold:
/// the files are built as they scroll into view.
class const SliverPdfList({
  required final String studysetId,
  final bool reordering = false,

  /// The space around the files in the scrolling view.
  final EdgeInsets padding = EdgeInsets.zero,

  /// How many files show at most, the first ones; all for null. Reordering
  /// shows them all.
  final int? limit,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocBuilder<PdfListBloc, PdfListState>(
    builder: (context, state) {
      final l10n = AppLocalizations.of(context);
      final theme = Theme.of(context);
      if (!state.loaded) {
        return SliverCentered(
          padding: padding,
          child: const AppLoadingIndicator(),
        );
      }
      if (state.failed && state.rows.isEmpty) {
        // Read once, they show; nothing to add until then.
        return SliverCentered(
          padding: padding,
          child: Text(l10n.filesReadFailed),
        );
      }
      if (state.rows.isEmpty) {
        return SliverCentered(
          padding: padding,
          child: EmptyListMessage(
            icon: LucideIcons.folder,
            title: l10n.filesEmpty,
            hint: l10n.filesEmptyHint,
          ),
        );
      }
      final rows = state.rows;
      if (reordering && state.sort == PdfSort.custom) {
        return SliverPadding(
          padding: padding,
          sliver: SliverReorderableList(
            itemCount: rows.length,
            onReorderItem: (from, to) => context.read<PdfListBloc>().add(
              PdfListEventMoveRequested(rows[from].source.id, to),
            ),
            proxyDecorator: liftWhileDragged,
            itemBuilder: (context, index) => ListTile(
              key: ValueKey(rows[index].source.id),
              leading: Icon(
                fileKindIcon(rows[index].source.content.kind),
                color: theme.colorScheme.primary,
              ),
              title: CutText(
                rows[index].source.content.title,
                maxLines: 1,
              ),
              trailing: ReorderGrip(index: index),
            ),
          ),
        );
      }
      return SliverPadding(
        padding: padding,
        sliver: SliverList.separated(
          itemCount: math.min(rows.length, limit ?? rows.length),
          itemBuilder: (context, index) => _PdfTile(
            key: ValueKey(rows[index].source.id),
            studysetId: studysetId,
            row: rows[index],
          ),
          separatorBuilder: (context, _) => const Divider(height: 1),
        ),
      );
    },
  );
}

/// Beside the files' tab, once there are files: Sort, and where there are
/// two or more Reorder (Done while reordering, alone). Where room runs short
/// they fold into a ⋮ menu one by one, as far as [folded] says: 0 Reorder
/// with its word, 1 an icon, 2 both in the menu.
class const PdfListToolbar({
  required final bool reordering,
  required final VoidCallback onReorder,
  final int folded = 0,
  super.key,
}) extends StatelessWidget {
  /// How far the tools fold at most.
  static const mostFolded = 2;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<PdfListBloc>().state;
    const menu = MaterialMenu(tab: StudysetTab.files);
    if (!state.loaded || state.rows.isEmpty) {
      // Its About, whatever the tab holds.
      return menu;
    }
    // A Viewer puts nothing in another order (Halkyon's ADR 0044, D35).
    final canReorder =
        state.rows.length >= 2 && !StudysetAccess.of(context).viewOnly;
    if (reordering || (canReorder && folded < mostFolded)) {
      final reorder = ReorderToggle(
        reordering: reordering,
        labelled: folded == 0,
        tooltip: l10n.studysetReorderFiles,
        onToggle: onReorder,
      );
      if (reordering) {
        return reorder;
      }
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SortMenu(sort: state.sort),
          reorder,
          menu,
        ],
      );
    }
    if (folded < mostFolded) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SortMenu(sort: state.sort),
          menu,
        ],
      );
    }
    return MaterialMenu(
      tab: StudysetTab.files,
      folded: [
        SubmenuButton(
          leadingIcon: const Icon(LucideIcons.arrowDownUp),
          menuChildren: _sortItems(context, state.sort),
          child: Text(l10n.filesSort),
        ),
        if (canReorder)
          MenuItemButton(
            leadingIcon: const Icon(LucideIcons.arrowUpDown),
            onPressed: onReorder,
            child: Text(l10n.studysetReorder),
          ),
      ],
    );
  }
}

/// The ways to sort the files, [sort] checked.
List<Widget> _sortItems(BuildContext context, PdfSort sort) {
  final l10n = AppLocalizations.of(context);
  return [
    for (final option in PdfSort.values)
      MenuItemButton(
        trailingIcon: option == sort
            ? const Icon(LucideIcons.check, size: 18)
            : null,
        onPressed: () =>
            context.read<PdfListBloc>().add(PdfListEventSorted(option)),
        child: Text(switch (option) {
          PdfSort.custom => l10n.filesSortCustom,
          PdfSort.name => l10n.filesSortName,
          PdfSort.newest => l10n.filesSortNewest,
          PdfSort.oldest => l10n.filesSortOldest,
          PdfSort.largest => l10n.filesSortLargest,
        }),
      ),
  ];
}

class const _SortMenu({required final PdfSort sort}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MenuAnchor(
      menuChildren: _sortItems(context, sort),
      builder: (context, menu, _) => IconButton(
        icon: const Icon(LucideIcons.arrowDownUp),
        tooltip: l10n.filesSort,
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }
}

/// One PDF: its title; its pages, cards, notes and size; how far it is read;
/// its deadline; its actions behind the … button, or a long press or a
/// right click lifting it.
class const _PdfTile({
  required final String studysetId,
  required final PdfRow row,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SuggestionMarked(
    kind: DraftItemKind.pdf,
    inset: true,
    id: row.source.id,
    child: Builder(builder: _tile),
  );

  Widget _tile(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final source = row.source;
    final content = source.content;
    final pageCount = content.pageCount;
    final furthest = row.furthestPage;
    final deadline = content.deadline;
    final status = deadline == null
        ? null
        : DeadlineStatus.of(
            deadline,
            furthestPage: furthest ?? 0,
            today: calendarDayOf(clock.now()),
          );
    // A web source is read in the browser, beside the reading companion
    // (Halkyon's ADR 0047, D3).
    void open() {
      // Within a suggestion, shown as it would be (Halkyon's ADR 0065, D17).
      if (SuggestionMode.maybeOf(context) case final mode?) {
        mode.onOpen(DraftKey(DraftItemKind.pdf, source.id));
        return;
      }
      switch (content.address) {
        case final address? when !content.hasFile:
          unawaited(
            launchUrl(Uri.parse(address), mode: LaunchMode.externalApplication),
          );
        case _:
          unawaited(context.push(RoutePaths.pdf(source.id)));
      }
    }

    final actions = _actions(context);
    return MenuAnchor(
      menuChildren: itemActionButtons(context, actions),
      // A long press or a right click lifts it with its options (the
      // developer's feedback of 18 Dec 2026).
      builder: (context, menu, _) => LiftableItem(
        actions: actions,
        child: InkWell(
          onTap: open,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    fileKindIcon(content.kind),
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CutText(
                        content.title,
                        maxLines: 1,
                        style: theme.textTheme.titleMedium,
                      ),
                      if (content.address case final address?
                          when !content.hasFile)
                        CutText(
                          _shownAddress(address),
                          maxLines: 1,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ContentCountsLine(
                        counts: [
                          // A Markdown file's parts are no pages to count.
                          if (content.kind == FileKind.pdf)
                            (count: pageCount, label: l10n.pdfPages),
                          (
                            count: row.cards,
                            label: l10n.studysetCountFlashcards,
                          ),
                          (count: row.notes, label: l10n.studysetCountNotes),
                          (
                            count: row.byteSize,
                            label: (size) => formatFileSize(l10n, size),
                          ),
                        ],
                      ),
                      if (pageCount != null && furthest != null) ...[
                        const SizedBox(height: 6),
                        _ReadBar(
                          fraction: (furthest / pageCount)
                              .clamp(0, 1)
                              .toDouble(),
                        ),
                      ],
                      if (status != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          content.kind == FileKind.markdown
                              ? _markdownDeadlineLine(l10n, status, deadline!)
                              : _deadlineLine(l10n, status, deadline!),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: switch (status.state) {
                              DeadlineState.overdue ||
                              DeadlineState.dueToday => colors.error,
                              DeadlineState.met => theme.extras.success,
                              DeadlineState.upcoming ||
                              DeadlineState.onTrack => colors.onSurfaceVariant,
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(LucideIcons.ellipsis),
                  tooltip: l10n.pdfOptions,
                  onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _deadlineLine(
    AppLocalizations l10n,
    DeadlineStatus status,
    ReadingDeadline deadline,
  ) => switch (status.state) {
    DeadlineState.met => l10n.pdfDeadlineMet,
    DeadlineState.upcoming => l10n.pdfDeadlineUpcoming(
      status.daysUntilStart,
      status.pagesPerDay,
    ),
    DeadlineState.overdue => l10n.pdfDeadlinePassed(status.pagesLeft),
    DeadlineState.dueToday => l10n.pdfDeadlineToday(status.pagesLeft),
    DeadlineState.onTrack => l10n.pdfDeadlinePace(
      status.pagesPerDay,
      deadline.targetPage,
      status.daysLeft,
    ),
  };

  /// [_deadlineLine] for a Markdown file, in shares rather than pages.
  String _markdownDeadlineLine(
    AppLocalizations l10n,
    DeadlineStatus status,
    ReadingDeadline deadline,
  ) => switch (status.state) {
    DeadlineState.met => l10n.pdfDeadlineMet,
    DeadlineState.upcoming => l10n.markdownDeadlineUpcoming(
      status.daysUntilStart,
      status.pagesPerDay,
    ),
    DeadlineState.overdue => l10n.markdownDeadlinePassed(status.pagesLeft),
    DeadlineState.dueToday => l10n.markdownDeadlineToday(status.pagesLeft),
    DeadlineState.onTrack => l10n.markdownDeadlinePace(
      status.pagesPerDay,
      markdownShareOf(deadline.targetPage),
      status.daysLeft,
    ),
  };

  List<ItemAction> _actions(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final content = row.source.content;
    final bloc = context.read<PdfListBloc>();
    final id = row.source.id;
    final pageCount = content.pageCount;
    // A Viewer changes nothing of the file, only their own reading
    // (Halkyon's ADR 0044, D35).
    final viewOnly = StudysetAccess.of(context).viewOnly;
    return [
      if (!viewOnly) ...[
        (
          icon: LucideIcons.pencil,
          label: l10n.pdfRename,
          onChosen: () => unawaited(_rename(context)),
          destroys: false,
        ),
        // A web source has no pages to reach by a day.
        if (content.hasFile)
          (
            icon: LucideIcons.calendarClock,
            label: content.deadline == null
                ? l10n.pdfSetDeadline
                : l10n.pdfEditDeadline,
            onChosen: () async {
              switch (await chooseReadingDeadline(
                context,
                row.source,
                chapters: chaptersOfPdf(context, row.source),
              )) {
                case DeadlineSet(:final deadline):
                  bloc.add(PdfListEventDeadlineSet(id, deadline));
                case DeadlineRemoved():
                  bloc.add(PdfListEventDeadlineSet(id, null));
                case null:
                  break;
              }
            },
            destroys: false,
          ),
      ],
      if (pageCount != null && (row.furthestPage ?? 0) < pageCount)
        (
          icon: LucideIcons.bookCheck,
          label: l10n.pdfMarkFinished,
          onChosen: () => bloc.add(PdfListEventFinished(id)),
          destroys: false,
        ),
      if (row.furthestPage != null)
        (
          icon: LucideIcons.rotateCcw,
          label: l10n.pdfResetReading,
          onChosen: () async {
            if (await confirmDestructiveAction(
              context,
              title: l10n.pdfResetTitle,
              message: l10n.pdfResetMessage(content.title),
              confirmLabel: l10n.pdfResetConfirm,
            )) {
              bloc.add(PdfListEventReadingReset(id));
            }
          },
          destroys: false,
        ),
      (
        icon: LucideIcons.info,
        label: l10n.pdfMoreInfo,
        onChosen: () => unawaited(_moreInfo(context)),
        destroys: false,
      ),
      if (!viewOnly)
        (
          icon: LucideIcons.trash2,
          label: l10n.pdfDelete,
          onChosen: () => unawaited(_delete(context)),
          destroys: true,
        ),
    ];
  }

  Future<void> _rename(BuildContext context) async {
    final bloc = context.read<PdfListBloc>();
    final title = await showDialog<String>(
      context: context,
      builder: (context) => _RenameDialog(title: row.source.content.title),
    );
    if (title != null && title.trim().isNotEmpty) {
      bloc.add(PdfListEventRenamed(row.source.id, title));
    }
  }

  /// What there is to know about the PDF: when it was added, its ids, and
  /// its file.
  Future<void> _moreInfo(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final source = row.source;
    final created = uuidV7Time(source.id);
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
        ],
      ),
      (
        title: null,
        rows: [
          (label: l10n.moreInfoItemId, value: source.id, copyable: true),
          (
            label: l10n.moreInfoStudysetId,
            value: source.studysetId,
            copyable: true,
          ),
        ],
      ),
      if (!source.content.hasFile)
        (
          title: null,
          rows: [
            (
              label: l10n.webSourceAddress,
              value: source.content.address ?? '',
              copyable: true,
            ),
          ],
        )
      else
        (
          title: l10n.moreInfoFile,
          rows: [
            (
              label: l10n.pdfInfoFileName,
              value: source.content.fileName,
              copyable: false,
            ),
            (
              label: l10n.pdfInfoSize,
              value: switch (row.byteSize) {
                final size? => formatFileSize(l10n, size),
                null => l10n.pdfInfoUnknown,
              },
              copyable: false,
            ),
            if (source.content.kind == FileKind.pdf)
              (
                label: l10n.pdfInfoPages,
                value:
                    source.content.pageCount?.toString() ?? l10n.pdfInfoUnknown,
                copyable: false,
              ),
          ],
        ),
    ]);
  }

  /// Asks, then hands the deletion to the person's PDF deletions and offers
  /// to undo it for a moment; the deletion outlives this tile.
  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final deletions = PersonDependencies.of(context).pdfDeletions;
    if (!await confirmDestructiveAction(
          context,
          title: l10n.pdfDeleteTitle,
          message: l10n.pdfDeleteMessage(row.source.content.title),
          confirmLabel: l10n.pdfDeleteConfirm,
        ) ||
        !context.mounted) {
      return;
    }
    final id = row.source.id;
    deletions.delete(id);
    showUndoSnackBar(
      context,
      message: l10n.pdfDeleted,
      onUndo: () => deletions.undo(id),
    );
  }
}

/// How much of a PDF is read: a thin bar and the share in words.
class const _ReadBar({required final double fraction}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 4,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          AppLocalizations.of(context).pdfPercentRead((fraction * 100).round()),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class const _RenameDialog({required final String title})
    extends StatefulWidget {
  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState() extends State<_RenameDialog> {
  late final _field = TextEditingController(text: widget.title);

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void save() => Navigator.of(context).pop(_field.text);
    return AlertDialog(
      title: Text(l10n.pdfRenameTitle),
      content: ListenableBuilder(
        listenable: _field,
        builder: (context, _) => TextField(
          maxLength: TextLimits.title,
          buildCounter: nearLimitCounter,
          controller: _field,
          autofocus: true,
          decoration: requiredDecoration(
            context,
            InputDecoration(labelText: l10n.pdfRenameLabel),
            missing: _field.text.trim().isEmpty,
          ),
          onSubmitted: (_) => save(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(onPressed: save, child: Text(l10n.commonSave)),
      ],
    );
  }
}

/// The chapters of [source], read from its file; none when the file isn't on
/// this device or can't be read.
Future<List<PdfChapter>> chaptersOfPdf(
  BuildContext context,
  PdfSource source,
) async {
  final assets = PersonDependencies.of(context).assets;
  final engine = Dependencies.of(context).pdfEngine;
  final file = await assets.fileOf(source.content.assetId);
  if (file == null) {
    return const [];
  }
  try {
    final document = await engine.open(file.bytes);
    try {
      return await document.chapters();
    } finally {
      await document.dispose();
    }
  } on FormatException {
    return const [];
  }
}

/// A web source's [address] as its row shows it: without `https://`.
String _shownAddress(String address) =>
    address.replaceFirst(RegExp('^https?://'), '');
