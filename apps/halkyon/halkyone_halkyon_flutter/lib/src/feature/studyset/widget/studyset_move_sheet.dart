import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Where to move a studyset: into the studyset `parentId`, or to the top
/// level when that is null; or into a new studyset with the content `into`,
/// made at the top level as the studyset moves.
typedef MoveDestination = ({String? parentId, StudysetContent? into});

/// Asks where to move [studyset] among [all] the person's studysets: into
/// another one, shown as the tree with the archived ones last, into a new
/// one, or to the top level while it is inside another. Completes with the
/// destination once the person moves it, or with null when they close the
/// sheet.
///
/// The studyset itself, marked as the current one, and everything inside it
/// can't be chosen: a studyset inside itself would be a cycle. Choosing
/// where it is already moves nothing. A new studyset to move into is made
/// only once the person moves: closing the sheet leaves none behind.
Future<MoveDestination?> showMoveSheet(
  BuildContext context, {
  required Studyset studyset,
  required List<Studyset> all,
}) => showAdaptiveSheet<MoveDestination>(
  context,
  builder: (context) => _MoveSheet(moving: studyset, all: all),
);

/// Asks where to move [count] cards of the studyset [from], among [all]:
/// into another studyset, or into a new one; [from] itself, marked as the
/// current one, can't be chosen. Completes as [showMoveSheet] does (never
/// with the top level: cards belong in a studyset).
Future<MoveDestination?> showCardMoveSheet(
  BuildContext context, {
  required int count,
  required Studyset from,
  required List<Studyset> all,
}) => showAdaptiveSheet<MoveDestination>(
  context,
  builder: (context) => _MoveSheet(cardsFrom: from, cardCount: count, all: all),
);

/// Moves [moving], a studyset; or [cardCount] cards of [cardsFrom].
class const _MoveSheet({
  required final List<Studyset> all,
  final Studyset? moving,
  final Studyset? cardsFrom,
  final int cardCount = 0,
}) extends StatefulWidget {
  @override
  State<_MoveSheet> createState() => _MoveSheetState();
}

class _MoveSheetState() extends State<_MoveSheet> {
  MoveDestination? _destination;

  /// A new studyset to move into, made in this sheet.
  StudysetContent? _new;

  /// The studysets whose children show.
  final _open = <String>{};

  /// The studyset and everything inside it, which can't take it; the
  /// studyset cards are in, which has them already.
  late final _excluded = {
    ...switch (widget.moving) {
      final moving? => subtreeOf(moving.id, widget.all),
      null => [widget.cardsFrom!.id],
    },
  };

  /// The studysets left out, each with what is inside: those locked here,
  /// which nothing can be moved into (it would be sealed with a key this
  /// device lacks) and which show no title (the reading of 22 Oct); those
  /// in another space than what moves, as a row stays in its space
  /// (Halkyon's ADR 0044, D14), and those the person only views (D30).
  late final _hidden = {
    for (final studyset in widget.all)
      if (studyset.isLocked ||
          studyset.sharedIn != _current.sharedIn ||
          studyset.viewOnly)
        ...subtreeOf(studyset.id, widget.all),
  };

  /// Whether what moves is in a shared space, out of which it can't go: not
  /// to the top level, nor into a new studyset, which are the person's own.
  bool get _inSharedSpace => _current.isShared;

  /// What is moved now: the studyset, or the one the cards are in.
  Studyset get _current => widget.moving ?? widget.cardsFrom!;

  Future<void> _create() async {
    final content = await showStudysetSheet(context);
    if (content != null && mounted) {
      setState(() {
        _new = content;
        _destination = (parentId: null, into: content);
      });
    }
  }

  /// What [destination] is called in the footer.
  String _nameOf(MoveDestination destination) => switch (destination) {
    (into: final into?, parentId: _) => into.title,
    (into: null, parentId: null) => AppLocalizations.of(
      context,
    ).studysetMoveTopLevel,
    (into: null, parentId: final parentId?) =>
      widget.all
              .where((each) => each.id == parentId)
              .firstOrNull
              ?.content
              .title ??
          '',
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // Where it is now: a studyset's parent, or the cards' own studyset.
    final current = switch (widget.moving) {
      final moving? => moving.parentId,
      null => widget.cardsFrom!.id,
    };
    final destination = _destination;
    final canMove =
        destination != null &&
        (destination.into != null ||
            (destination.parentId != current &&
                (widget.moving != null || destination.parentId != null)));
    final roots = [
      for (final root in topLevel(widget.all))
        if (!_hidden.contains(root.id)) root,
    ];
    final archived = [
      for (final studyset in roots)
        if (studyset.isArchived) studyset,
    ];
    final newOne = _new;
    return SheetScaffold(
      title: widget.moving == null
          ? l10n.cardBrowserMoveTitle(widget.cardCount)
          : l10n.studysetMoveTitle,
      // Where it goes above, and below it New studyset at the left, Move
      // at the right (the developer's, 19 Dec 2026: New studyset stood atop
      // the list).
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CutText(
            canMove
                ? l10n.studysetMoveDestination(_nameOf(destination))
                : l10n.studysetMoveSelectDestination,
            maxLines: 1,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (!_inSharedSpace)
                Flexible(
                  child: TextButton.icon(
                    onPressed: _create,
                    icon: const Icon(LucideIcons.plus, size: 18),
                    label: CutText(l10n.studysetMoveNew, maxLines: 1),
                  ),
                ),
              const Spacer(),
              FilledButton.icon(
                onPressed: canMove
                    ? () => Navigator.of(context).pop(destination)
                    : null,
                icon: const Icon(LucideIcons.cornerDownRight, size: 18),
                label: Text(l10n.studysetMoveConfirm),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Only for a studyset inside another: at the top level already, it
          // would move nowhere, and cards need a studyset.
          if (widget.moving != null && current != null && !_inSharedSpace) ...[
            _Row(
              depth: 0,
              title: l10n.studysetMoveTopLevelRow,
              selected:
                  destination != null &&
                  destination.into == null &&
                  destination.parentId == null,
              onTap: () =>
                  setState(() => _destination = (parentId: null, into: null)),
              trailing: Padding(
                padding: const EdgeInsets.all(12),
                child: Icon(
                  LucideIcons.house,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const Divider(height: 1),
          ],
          if (newOne != null)
            _Row(
              depth: 0,
              title: newOne.title,
              selected: destination?.into != null,
              onTap: () =>
                  setState(() => _destination = (parentId: null, into: newOne)),
            ),
          for (final studyset in roots)
            if (!studyset.isArchived) ..._branch(studyset, 0),
          if (archived.isNotEmpty) ...[
            const _ArchivedHeading(),
            for (final studyset in archived) ..._branch(studyset, 0),
          ],
        ],
      ),
    );
  }

  /// [studyset]'s row and, while it is open, its children's, indented by
  /// [depth].
  List<Widget> _branch(Studyset studyset, int depth) {
    final l10n = AppLocalizations.of(context);
    final children = [
      for (final child in childrenOf(studyset.id, widget.all))
        if (!_hidden.contains(child.id)) child,
    ];
    final open = _open.contains(studyset.id);
    final excluded = _excluded.contains(studyset.id);
    return [
      _Row(
        depth: depth,
        title: studyset.content.title,
        current: studyset.id == _current.id,
        archived: studyset.isArchived,
        selected:
            _destination?.into == null && _destination?.parentId == studyset.id,
        onTap: excluded
            ? null
            : () => setState(
                () => _destination = (parentId: studyset.id, into: null),
              ),
        trailing: children.isEmpty
            ? null
            : IconButton(
                icon: Icon(
                  open ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                ),
                tooltip: open
                    ? l10n.studysetMoveHideInside
                    : l10n.studysetMoveShowInside,
                onPressed: () => setState(
                  () =>
                      open ? _open.remove(studyset.id) : _open.add(studyset.id),
                ),
              ),
      ),
      if (open)
        for (final child in children) ..._branch(child, depth + 1),
    ];
  }
}

/// A place to move to, indented by [depth]: a round mark, filled while
/// [selected], and [title]; a lighter "(current)" for the studyset being
/// moved, and a mark for an archived one. Without [onTap] it can't be
/// chosen, and shows so. [trailing] opens what is inside, or keeps the
/// rows aligned when there is nothing.
class const _Row({
  required final int depth,
  required final String title,
  required final bool selected,
  required final VoidCallback? onTap,
  final bool current = false,
  final bool archived = false,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final excluded = onTap == null;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    return Material(
      color: selected
          ? colors.primaryContainer.withValues(alpha: 0.4)
          : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(8.0 + depth * 20, 4, 4, 4),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(
                  selected ? LucideIcons.circleDot : LucideIcons.circle,
                  size: 20,
                  color: excluded
                      ? colors.onSurfaceVariant.withValues(alpha: 0.5)
                      : selected
                      ? colors.primary
                      : colors.outline,
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Flexible(
                        child: CutText(
                          title,
                          maxLines: 1,
                          style: TextStyle(
                            color: excluded || archived
                                ? colors.onSurfaceVariant
                                : colors.onSurface,
                          ),
                        ),
                      ),
                      if (current)
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Text(l10n.studysetMoveCurrent, style: muted),
                        ),
                      if (archived)
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.circlePause,
                                size: 14,
                                color: colors.onSurfaceVariant,
                              ),
                              const SizedBox(width: 3),
                              Text(l10n.studysetMoveArchived, style: muted),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              trailing ?? const SizedBox(width: 48),
            ],
          ),
        ),
      ),
    );
  }
}

/// The heading of the archived studysets, last in the tree.
class const _ArchivedHeading() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 4),
      child: Row(
        children: [
          Icon(LucideIcons.circlePause, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            AppLocalizations.of(context).studysetMoveArchived,
            style: theme.textTheme.labelMedium?.copyWith(color: color),
          ),
          const SizedBox(width: 8),
          Expanded(child: Divider(color: theme.colorScheme.outlineVariant)),
        ],
      ),
    );
  }
}
