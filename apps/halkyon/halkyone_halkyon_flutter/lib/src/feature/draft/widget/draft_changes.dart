import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/draft_reviews.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft_review.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/bloc/draft_review_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/content_changes_view.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A draft's changes as a tree (Halkyon's ADR 0065, D16, D17): the shared
/// studyset's topics with what the draft adds, changes and removes, a tick
/// on each where the person decides; in suggestion mode the index of its
/// changes, each picked ([onPick]) to be shown where it is.
class const DraftChangesTree({
  required final DraftReview review,
  required final DraftReviewState state,
  required final ValueChanged<DraftKey> onPick,
  final ScrollController? controller,
  super.key,
}) extends StatefulWidget {
  @override
  State<DraftChangesTree> createState() => _DraftChangesTreeState();
}

class _DraftChangesTreeState() extends State<DraftChangesTree> {
  /// What is unfolded: entries by their key, groups by [_groupId].
  late final Set<String> _open = _initiallyOpen(widget.review);

  static String _groupId(DraftKey parent, DraftItemKind kind) =>
      '$parent|${kind.name}';

  /// What unfolds at first: the topics and paths holding something of the
  /// draft's, and its groups of up to 20.
  static Set<String> _initiallyOpen(DraftReview review) {
    bool holds(DraftEntry entry) =>
        review.descendantsOf(entry.key).any((inside) => inside.takeable);
    return {
      for (final entry in review.entries)
        if (holds(entry)) ...{
          entry.key.toString(),
          for (final MapEntry(:key, :value) in _groups(review, entry).entries)
            if (value.length <= 20 &&
                value.any(
                  (item) => item.mark != DraftMark.existing || holds(item),
                ))
              _groupId(entry.key, key),
        },
    };
  }

  /// What [entry], a topic, holds of each kind but topics, in the order a
  /// studyset's material shows them.
  static Map<DraftItemKind, List<DraftEntry>> _groups(
    DraftReview review,
    DraftEntry entry,
  ) {
    if (entry.key.kind != DraftItemKind.studyset) {
      return const {};
    }
    final children = review.childrenOf(entry.key);
    return {
      for (final kind in const [
        DraftItemKind.path,
        DraftItemKind.card,
        DraftItemKind.note,
        DraftItemKind.pdf,
      ])
        if (children.where((child) => child.key.kind == kind).toList()
            case final List<DraftEntry> ofKind when ofKind.isNotEmpty)
          kind: ofKind,
    };
  }

  /// The rows shown, as unfolded.
  List<_Row> _rows(DraftReview review, Set<String> open) {
    final rows = <_Row>[];
    void addEntry(DraftEntry entry, int depth) {
      final children = review.childrenOf(entry.key);
      rows.add(_EntryRow(entry, depth, folds: children.isNotEmpty));
      if (!open.contains(entry.key.toString())) {
        return;
      }
      if (entry.key.kind != DraftItemKind.studyset) {
        for (final child in children) {
          addEntry(child, depth + 1);
        }
        return;
      }
      for (final child in children) {
        if (child.key.kind == DraftItemKind.studyset) {
          addEntry(child, depth + 1);
        }
      }
      for (final MapEntry(key: kind, value: entries) in _groups(
        review,
        entry,
      ).entries) {
        final id = _groupId(entry.key, kind);
        rows.add(_GroupRow(id, kind, entries, depth + 1));
        if (open.contains(id)) {
          for (final item in entries) {
            addEntry(item, depth + 2);
          }
        }
      }
    }

    for (final top in review.childrenOf(null)) {
      addEntry(top, 0);
    }
    return rows;
  }

  void _fold(String id) => setState(() {
    if (!_open.remove(id)) {
      _open.add(id);
    }
  });

  @override
  Widget build(BuildContext context) {
    final review = widget.review;
    final state = widget.state;
    final rows = _rows(review, _open);
    final thread = state.thread!;
    return ListView.builder(
      controller: widget.controller,
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: rows.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _Message(name: thread.writer.name, body: thread.body);
        }
        return switch (rows[index - 1]) {
          final _EntryRow row => _EntryTile(
            row: row,
            review: review,
            state: state,
            open: _open.contains(row.entry.key.toString()),
            onFold: () => _fold(row.entry.key.toString()),
            onTick: (on) =>
                context.read<DraftReviewCubit>().tick([row.entry.key], on: on),
            onTap: () => widget.onPick(row.entry.key),
          ),
          final _GroupRow row => _GroupTile(
            row: row,
            review: review,
            state: state,
            open: _open.contains(row.id),
            onFold: () => _fold(row.id),
            onTick: (on) => context.read<DraftReviewCubit>().tick([
              for (final entry in row.entries) entry.key,
            ], on: on),
          ),
        };
      },
    );
  }
}

/// A row of the tree: an item, or a topic's items of one kind.
sealed class _Row();

final class _EntryRow(
  final DraftEntry entry,
  final int depth, {
  required final bool folds,
}) extends _Row;

final class _GroupRow(
  final String id,
  final DraftItemKind kind,
  final List<DraftEntry> entries,
  final int depth,
) extends _Row;

/// What the writer said as they submitted it.
class const _Message({required final String name, required final String body})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: theme.textTheme.labelLarge),
          if (body.isNotEmpty) Text(body),
        ],
      ),
    );
  }
}

class const _EntryTile({
  required final _EntryRow row,
  required final DraftReview review,
  required final DraftReviewState state,
  required final bool open,
  required final VoidCallback onFold,
  required final ValueChanged<bool> onTick,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final entry = row.entry;
    final tick = review.tickOf(state.ticked, entry.key);
    final tickable =
        entry.takeable ||
        review.descendantsOf(entry.key).any((inside) => inside.takeable);
    return _Line(
      depth: row.depth,
      selected: state.selected == entry.key,
      onTap: onTap,
      fold: row.folds ? (open: open, onFold: onFold) : null,
      tick: state.decidable && tickable
          ? (value: tick, onChanged: () => onTick(tick != true))
          : null,
      icon: _kindIcon(entry.key.kind),
      title: entry.title,
      muted: entry.mark == DraftMark.existing,
      struck: entry.mark == DraftMark.removed,
      badges: [
        switch (entry.mark) {
          DraftMark.added => _Badge(
            l10n.draftNew,
            theme.colorScheme.primaryContainer,
          ),
          DraftMark.changed => _Badge(
            l10n.draftChanged,
            theme.colorScheme.tertiaryContainer,
          ),
          DraftMark.removed => _Badge(
            l10n.draftRemoved,
            theme.colorScheme.errorContainer,
          ),
          DraftMark.existing => null,
        },
        if (entry.changedSince)
          _Badge(l10n.draftChangedSince, theme.colorScheme.errorContainer),
        if (entry.refused case final refused?)
          Tooltip(
            message: _refusal(l10n, refused),
            child: Icon(
              LucideIcons.ban,
              size: 16,
              color: theme.colorScheme.error,
            ),
          ),
      ].nonNulls.toList(),
    );
  }
}

class const _GroupTile({
  required final _GroupRow row,
  required final DraftReview review,
  required final DraftReviewState state,
  required final bool open,
  required final VoidCallback onFold,
  required final ValueChanged<bool> onTick,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final takeable = [
      for (final entry in row.entries) ...[
        if (entry.takeable) entry.key,
        for (final inside in review.descendantsOf(entry.key))
          if (inside.takeable) inside.key,
      ],
    ];
    final tick = DraftReview.tickOfAll(state.ticked, takeable);
    return _Line(
      depth: row.depth,
      selected: false,
      onTap: onFold,
      fold: (open: open, onFold: onFold),
      tick: state.decidable && takeable.isNotEmpty
          ? (value: tick, onChanged: () => onTick(tick != true))
          : null,
      icon: _kindIcon(row.kind),
      title: '${_groupName(l10n, row.kind)} (${row.entries.length})',
      muted: false,
      struck: false,
      badges: const [],
    );
  }
}

/// One line of the tree: indented by [depth], its fold, its tick, its
/// kind's icon, its title and what the draft does to it.
class const _Line({
  required final int depth,
  required final bool selected,
  required final VoidCallback onTap,
  required final ({bool open, VoidCallback onFold})? fold,
  required final ({bool? value, VoidCallback onChanged})? tick,
  required final IconData icon,
  required final String title,
  required final bool muted,
  required final bool struck,
  required final List<Widget> badges,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colour = muted ? theme.colorScheme.onSurfaceVariant : null;
    return Material(
      color: selected
          ? theme.colorScheme.secondaryContainer
          : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsetsDirectional.only(start: 8 + depth * 20.0, end: 8),
          child: SizedBox(
            height: 44,
            child: Row(
              children: [
                if (fold case (:final open, :final onFold))
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      open ? LucideIcons.chevronDown : LucideIcons.chevronRight,
                      size: 18,
                    ),
                    onPressed: onFold,
                  )
                else
                  const SizedBox(width: 40),
                if (tick case (:final value, :final onChanged))
                  Checkbox(
                    tristate: true,
                    value: value,
                    onChanged: (_) => onChanged(),
                  ),
                const SizedBox(width: 4),
                Icon(icon, size: 18, color: colour),
                const SizedBox(width: 8),
                Expanded(
                  child: CutText(
                    title,
                    maxLines: 1,
                    style: TextStyle(
                      color: colour,
                      decoration: struck ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
                for (final badge in badges) ...[
                  const SizedBox(width: 6),
                  badge,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _Badge(final String label, final Color colour)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: colour,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Text(label, style: Theme.of(context).textTheme.labelSmall),
    ),
  );
}

/// An item of the draft as it would be, beside what there is now where it
/// changes something.
class const DraftItemPreview({
  required final DraftEntry entry,
  required final DraftReview review,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          [
            draftKindName(l10n, entry.key.kind),
            switch (entry.mark) {
              DraftMark.added => l10n.draftNew,
              DraftMark.changed => l10n.draftChanged,
              DraftMark.removed => l10n.draftRemoved,
              DraftMark.existing => null,
            },
          ].nonNulls.join(' · '),
          style: muted,
        ),
        if (entry.refused case final refused?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _refusal(l10n, refused),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
        if (entry.changedSince)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(l10n.draftChangedSinceInfo),
          ),
        if (entry.movedTo case final to?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(l10n.draftMovesTo(review[to]?.title ?? to.id)),
          ),
        if (entry.mark == DraftMark.changed &&
            entry.proposed != null &&
            entry.current != null) ...[
          const SizedBox(height: 12),
          // What it changes, marked in place or side by side (D17).
          ChangesView(now: entry.current!, proposed: entry.proposed!),
        ] else if (entry.proposed ?? entry.current case final content?) ...[
          const SizedBox(height: 12),
          DraftContentView(content),
        ],
      ],
    );
  }
}

/// What an item holds, shown as its screens show it.
class const DraftContentView(final Object content, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget title(String text) => Text(text, style: theme.textTheme.titleMedium);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: switch (content) {
        final CardContent card => [
          HalkyonContentView(content: card.front),
          const Divider(height: 24),
          HalkyonContentView(content: card.back),
        ],
        final NoteContent note => [
          title(note.title),
          const SizedBox(height: 8),
          HalkyonContentView(content: note.body),
        ],
        final StudysetContent studyset => [
          if (studyset.secondaryTitle case final tagline?)
            Text(tagline, style: muted),
          title(studyset.title),
          const SizedBox(height: 8),
          HalkyonContentView(content: studyset.description),
          if ([
                studyset.license,
                studyset.licenseHolder,
                studyset.licenseYear?.toString(),
              ].nonNulls.join(' · ')
              case final String licence when licence.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(licence, style: muted),
            ),
          if (studyset.bibliography.isNotEmpty)
            Text(
              l10n.draftWorksCited(studyset.bibliography.length),
              style: muted,
            ),
        ],
        final LearningPathContent path => [
          if (path.secondaryTitle case final tagline?)
            Text(tagline, style: muted),
          title(path.title),
          const SizedBox(height: 8),
          HalkyonContentView(content: path.description),
        ],
        final StepContent step => [
          if (step.title.isNotEmpty) title(step.title),
          const SizedBox(height: 8),
          HalkyonContentView(content: step.body),
        ],
        final PdfSourceContent pdf => [
          title(pdf.title),
          if (pdf.fileName.isNotEmpty) Text(pdf.fileName, style: muted),
          if (pdf.pageCount case final pages?)
            Text(l10n.draftPages(pages), style: muted),
        ],
        _ => const [],
      },
    );
  }
}

/// The draft's progress while it is accepted, with Cancel (D16).
class const DraftAccepting({
  required final DraftProgress? progress,
  required final VoidCallback onCancel,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (:done, :total) = progress ?? (done: 0, total: 1);
    return Stack(
      children: [
        const ModalBarrier(dismissible: false, color: Colors.black26),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.draftAccepting(done, total)),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(value: done / total),
                    const SizedBox(height: 12),
                    Text(
                      l10n.draftAcceptingInfo,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        onPressed: onCancel,
                        child: Text(l10n.commonCancel),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

IconData _kindIcon(DraftItemKind kind) => switch (kind) {
  DraftItemKind.studyset => LucideIcons.folder,
  DraftItemKind.card => LucideIcons.layers,
  DraftItemKind.note => LucideIcons.stickyNote,
  DraftItemKind.path => LucideIcons.route,
  DraftItemKind.step => LucideIcons.footprints,
  DraftItemKind.pdf => LucideIcons.fileText,
};

/// What an item of [kind] is called.
String draftKindName(AppLocalizations l10n, DraftItemKind kind) =>
    switch (kind) {
      DraftItemKind.studyset => l10n.draftKindTopic,
      DraftItemKind.card => l10n.draftKindCard,
      DraftItemKind.note => l10n.draftKindNote,
      DraftItemKind.path => l10n.draftKindPath,
      DraftItemKind.step => l10n.draftKindStep,
      DraftItemKind.pdf => l10n.draftKindFile,
    };

String _groupName(AppLocalizations l10n, DraftItemKind kind) => switch (kind) {
  DraftItemKind.card => l10n.studysetTabFlashcards,
  DraftItemKind.note => l10n.studysetTabNotes,
  DraftItemKind.path => l10n.studysetTabPaths,
  DraftItemKind.pdf => l10n.studysetTabFiles,
  DraftItemKind.studyset => l10n.studysetTopics,
  DraftItemKind.step => l10n.draftKindStep,
};

String _refusal(AppLocalizations l10n, DraftRefusal refused) =>
    switch (refused) {
      DraftRefusal.gone => l10n.draftGone,
      DraftRefusal.cantMove => l10n.draftCantMove,
    };
