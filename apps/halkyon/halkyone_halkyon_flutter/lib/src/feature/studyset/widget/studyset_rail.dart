import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/item_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/suggestion_mode.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/widget/start_practising.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/studyset_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_navigation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_panel_parts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A studyset's topics: the studysets inside it, from the list's bloc
/// scoped to [parent].
///
/// On top, while there are any, "All topics": the whole studyset with
/// everything inside it, and the study it invites, in view also while the
/// topics are rearranged. Below, the topics in their order, each opening its
/// own screen on top of this one, with the study it invites and its options;
/// those with topics of their own unfold them beneath, at any depth, each
/// opening with the screens of the levels between beneath it
/// ([openStudysetWithin]). A switch rearranges the topics by dragging. New sub-studyset stays at the foot,
/// with or without topics, so the foot looks the same in every studyset
/// (decided 2026-10-08). Without topics, a word on what
/// they are for in their place.
class const StudysetRail({
  /// The studyset whose topics these are.
  required final Studyset parent,

  /// All the person's studysets, for the colours topics take.
  required final List<Studyset> all,

  /// Opens Add material, for "All topics" while nothing is due.
  final VoidCallback? onAddMaterial,

  /// Opens a topic, at any depth, in place of the rail: in the topics'
  /// sheet, which closes first. The rail opens it itself without.
  final void Function(Studyset topic)? onOpen,

  /// Studies the whole studyset or a topic in place of the rail, as
  /// [onOpen] opens one.
  final void Function(Studyset studyset)? onStudy,
  super.key,
}) extends StatefulWidget {
  @override
  State<StudysetRail> createState() => _StudysetRailState();
}

class _StudysetRailState() extends State<StudysetRail> {
  /// How many topics come in one after another; those after, with the last.
  static const _waveTopics = 12;

  var _reordering = false;
  final _scroll = ScrollController();

  /// The topics, at any depth, whose own topics show beneath them.
  final _unfolded = <String>{};

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final bloc = context.read<StudysetListBloc>();
    final parent = widget.parent.content;
    final content = await showStudysetSheet(
      context,
      insideAnother: true,
      inheritedColorName: colorNameOf(widget.parent.id, widget.all),
      inheritedLanguages: languagesOf(widget.parent.id, widget.all),
      // The licence, not who holds it nor the year: what the person writes
      // inside is theirs, from now.
      inheritedLicense: (license: parent.license, holder: null, year: null),
    );
    if (content == null || !mounted) {
      return;
    }
    if (PersonDependencies.of(context).studysets.keysMissing) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).privacyKeysMissing),
        ),
      );
      return;
    }
    bloc.add(StudysetListEventCreateRequested(content));
  }

  /// Opens [studyset]'s screen, with those of the levels between beneath.
  void _open(Studyset studyset) {
    // Within a suggestion, its topics open within it (Halkyon's ADR 0065,
    // D17).
    if (SuggestionMode.maybeOf(context) case final mode?) {
      mode.onOpenTopic(studyset.id);
      return;
    }
    if (widget.onOpen case final open?) {
      open(studyset);
      return;
    }
    openStudysetWithin(
      context,
      from: widget.parent.id,
      id: studyset.id,
      all: widget.all,
    );
  }

  Future<void> _study(Studyset studyset) async {
    if (SuggestionMode.maybeOf(context) != null) {
      return;
    }
    if (widget.onStudy case final study?) {
      study(studyset);
      return;
    }
    final bloc = context.read<StudysetListBloc>();
    await studyOrPractise(
      context,
      studyset.id,
      bloc.state.progressOf(studyset.id),
    );
    bloc.add(const StudysetListEventProgressRefreshRequested());
  }

  void _toggle(String id) => setState(
    () => _unfolded.contains(id) ? _unfolded.remove(id) : _unfolded.add(id),
  );

  /// The topics inside [id] that show while it is unfolded, [depth] levels
  /// below the rail's own, each with its own unfolded beneath it; [seen] are
  /// the levels above, so a cycle (ADR 0004) unfolds no further.
  ///
  /// Unfolded, they come in one after another, top to bottom, as the open
  /// sidebar's labels do (the developer's, 2 Dec 2026).
  List<Widget> _inner(String id, int depth, Set<String> seen) => [
    for (final (index, topic) in childrenOf(
      id,
      widget.all,
    ).where((topic) => !seen.contains(topic.id)).indexed) ...[
      SuggestionMarked(
        key: ValueKey(topic.id),
        kind: DraftItemKind.studyset,
        id: topic.id,
        child: StaggeredEntrance(
          index: index,
          child: _InnerTopic(
            topic: topic,
            depth: depth,
            unfolded: _unfolded.contains(topic.id),
            onToggle: childrenOf(topic.id, widget.all).isEmpty
                ? null
                : () => _toggle(topic.id),
            onOpen: () => _open(topic),
          ),
        ),
      ),
      if (_unfolded.contains(topic.id))
        ..._inner(topic.id, depth + 1, {...seen, topic.id}),
    ],
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return BlocBuilder<StudysetListBloc, StudysetListState>(
      builder: (context, state) {
        final topics = switch (state) {
          StudysetListStateLoaded(:final studysets) => studysets,
          _ => const <Studyset>[],
        };
        final progress = switch (state) {
          StudysetListStateLoaded(:final progress) => progress,
          _ => const <String, StudyProgress>{},
        };
        // A Viewer changes nothing in it (Halkyon's ADR 0044, D30).
        final viewOnly = widget.parent.viewOnly;
        final addMaterial = viewOnly ? null : widget.onAddMaterial;
        final newSubStudyset =
            state is StudysetListStateLoaded && !_reordering && !viewOnly;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The whole studyset, above the topics it adds up.
            if (topics.isNotEmpty)
              _AllTopics(
                parent: widget.parent,
                progress: progress[widget.parent.id],
                onStudy: () => _study(widget.parent),
                onAdd: addMaterial,
              ),
            StudysetPanelHeading(
              icon: LucideIcons.layers,
              title: l10n.studysetTopics,
              count: topics.length,
              // One topic has no order to change (the developer's, 27 Nov
              // 2026).
              trailing: (topics.length < 2 && !_reordering) || viewOnly
                  ? null
                  : IconButton(
                      icon: Icon(
                        _reordering
                            ? LucideIcons.check
                            : LucideIcons.arrowUpDown,
                      ),
                      tooltip: _reordering
                          ? l10n.studysetReorderDone
                          : l10n.studysetReorder,
                      onPressed: () =>
                          setState(() => _reordering = !_reordering),
                    ),
            ),
            Expanded(
              child: switch (state) {
                StudysetListStateLoading() => const Center(
                  child: AppLoadingIndicator(),
                ),
                StudysetListStateFailed() => Center(
                  child: Text(l10n.libraryUnreadable),
                ),
                StudysetListStateLoaded(studysets: []) => const _NoTopics(),
                StudysetListStateLoaded() when _reordering => Scrollbar(
                  controller: _scroll,
                  thumbVisibility: true,
                  child: ReorderableListView(
                    scrollController: _scroll,
                    // Room below the last topic, as the side bar's card
                    // adds none.
                    padding: const EdgeInsets.only(top: 4, bottom: 16),
                    buildDefaultDragHandles: false,
                    onReorderItem: (from, to) =>
                        context.read<StudysetListBloc>().add(
                          StudysetListEventReorderRequested(
                            topics[from].id,
                            toIndex: to,
                          ),
                        ),
                    children: [
                      for (final (index, topic) in topics.indexed)
                        ListTile(
                          key: ValueKey(topic.id),
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                          ),
                          title: TitleWithKicker(
                            title: topic.content.title,
                            kicker: topic.content.secondaryTitle,
                            titleMaxLines: 1,
                            tooltip: topic.content.title,
                          ),
                          trailing: ReorderableDragStartListener(
                            index: index,
                            child: IconButton(
                              tooltip: l10n.studysetDragToReorder,
                              icon: Icon(
                                LucideIcons.gripHorizontal,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              onPressed: () {},
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                StudysetListStateLoaded() => Scrollbar(
                  controller: _scroll,
                  thumbVisibility: true,
                  child: ListView(
                    controller: _scroll,
                    // Room below the last topic, as the side bar's card
                    // adds none.
                    padding: const EdgeInsets.only(top: 4, bottom: 16),
                    children: [
                      // Coming in as a wave, the first few one after
                      // another (the developer's feedback of 18 Dec 2026).
                      for (final (index, topic) in topics.indexed) ...[
                        StaggeredEntrance(
                          key: ValueKey(topic.id),
                          index: math.min(index, _waveTopics),
                          child: SuggestionMarked(
                            kind: DraftItemKind.studyset,
                            id: topic.id,
                            below: [
                              if (_unfolded.contains(topic.id))
                                ..._inner(topic.id, 1, {
                                  widget.parent.id,
                                  topic.id,
                                }),
                            ],
                            child: _Topic(
                              topic: topic,
                              progress: progress[topic.id],
                              unfolded: _unfolded.contains(topic.id),
                              onToggle: childrenOf(topic.id, widget.all).isEmpty
                                  ? null
                                  : () => _toggle(topic.id),
                              onOpen: () => _open(topic),
                              onStudy: () => _study(topic),
                              // The rail's context: it holds the list's bloc and
                              // outlives the topic's menu.
                              onOption: (option) => unawaited(
                                doStudysetOption(
                                  this.context,
                                  option,
                                  topic,
                                  all: widget.all,
                                  onImport: () => openStudysetWithin(
                                    this.context,
                                    from: widget.parent.id,
                                    id: topic.id,
                                    all: widget.all,
                                    importContent: true,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              },
            ),
            // At the foot, below a line, however long the list: New
            // sub-studyset once the topics are read.
            if (newSubStudyset)
              StudysetPanelFoot(
                label: l10n.studysetNewSubStudyset,
                onPressed: _create,
              ),
          ],
        );
      },
    );
  }
}

/// What a studyset holds, as its topics' lines say it: "2 paths · 14
/// flashcards · 1 file", "Empty" with nothing; a line kept free while it is
/// worked out, so the row doesn't move once it is.
class const _Holds({
  required final StudyProgress? progress,
  final TextStyle? style,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final progress = this.progress;
    if (progress == null) {
      return Text('\u00A0', style: style);
    }
    final parts = [
      if (progress.paths > 0) l10n.studysetCountPaths(progress.paths),
      if (progress.cards > 0) l10n.studysetCountFlashcards(progress.cards),
      if (progress.notes > 0) l10n.studysetCountNotes(progress.notes),
      if (progress.files > 0) l10n.studysetCountFiles(progress.files),
    ];
    return CutText(
      parts.isEmpty ? l10n.studysetEmpty : parts.join(' · '),
      maxLines: 1,
      style: style,
    );
  }
}

/// The whole studyset with everything inside it, on the primary colour:
/// the study it invites as a round icon, the only part that reacts, and what
/// it holds.
class const _AllTopics({
  required final Studyset parent,
  required final StudyProgress? progress,
  required final VoidCallback onStudy,
  required final VoidCallback? onAdd,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Container(
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: scheme.primary.withValues(alpha: 0.4)),
        ),
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Row(
          children: [
            StudyActionIcon(
              progress: progress,
              archived: parent.isArchived,
              onStudy: onStudy,
              onAdd: onAdd,
              background: scheme.primary.withValues(alpha: 0.15),
              foreground: scheme.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.studysetAllTopics,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (progress != null) ...[
                    const SizedBox(height: 2),
                    _Holds(
                      progress: progress,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onPrimaryContainer.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A topic: the study it invites, its title, what it holds, a chevron
/// unfolding its own topics where it has any ([onToggle]), and its options
/// behind "…", or a long press or a right click lifting it.
class const _Topic({
  required final Studyset topic,
  required final StudyProgress? progress,
  required final bool unfolded,
  required final VoidCallback? onToggle,
  required final VoidCallback onOpen,
  required final VoidCallback onStudy,
  required final ValueChanged<StudysetOption> onOption,
}) extends StatefulWidget {
  @override
  State<_Topic> createState() => _TopicState();
}

class _TopicState() extends State<_Topic> {
  final _options = MenuController();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final error = scheme.error;
    final topic = widget.topic;
    // Looked at as a suggestion, a topic is opened and folded alone: what
    // would study it or change it waits until it is decided (Halkyon's ADR
    // 0065, D17).
    final suggestion = SuggestionMode.maybeOf(context) != null;
    return MenuAnchor(
      controller: _options,
      // Every studyset's options, as its card and its screen have them.
      menuChildren: [
        for (final entry in studysetOptions(l10n, topic))
          MenuItemButton(
            leadingIcon: Icon(entry.icon, color: entry.destroys ? error : null),
            onPressed: () => widget.onOption(entry.option),
            child: Text(
              entry.label,
              style: TextStyle(color: entry.destroys ? error : null),
            ),
          ),
      ],
      builder: (context, menu, _) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        // A long press or a right click lifts it with its options, as the
        // Library's cards (the developer's feedback of 18 Dec 2026).
        child: LiftableItem(
          surface: false,
          actions: [
            if (!suggestion)
              for (final entry in studysetOptions(l10n, topic))
                (
                  icon: entry.icon,
                  label: entry.label,
                  onChosen: () => widget.onOption(entry.option),
                  destroys: entry.destroys,
                ),
          ],
          child: Material(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: widget.onOpen,
              borderRadius: BorderRadius.circular(12),
              child: Ink(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 64),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                    child: Row(
                      children: [
                        StudyActionIcon(
                          progress: widget.progress,
                          archived: topic.isArchived,
                          onStudy: widget.onStudy,
                          onAdd: widget.onOpen,
                          background: scheme.surfaceContainerHigh,
                          foreground: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TitleWithKicker(
                                title: topic.content.title,
                                kicker: topic.content.secondaryTitle,
                                titleMaxLines: 1,
                                tooltip: topic.content.title,
                              ),
                              const SizedBox(height: 2),
                              _Holds(
                                progress: widget.progress,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (widget.onToggle case final toggle?)
                          _UnfoldButton(
                            unfolded: widget.unfolded,
                            onPressed: toggle,
                          ),
                        // The menu opens below it.
                        if (!suggestion)
                          IconButton(
                            icon: const Icon(LucideIcons.ellipsis),
                            tooltip: l10n.studysetOptions,
                            onPressed: () {
                              final box =
                                  context.findRenderObject() as RenderBox?;
                              menu.isOpen
                                  ? menu.close()
                                  : menu.open(
                                      position: box == null
                                          ? null
                                          : Offset(box.size.width - 48, 64),
                                    );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A topic inside a topic, [depth] levels below the rail's own, indented
/// as deep: its title, opening it, and a chevron unfolding its own topics
/// where it has any ([onToggle]). Lighter than the rail's own topics: what
/// it holds and its options are on its screen.
class const _InnerTopic({
  required final Studyset topic,
  required final int depth,
  required final bool unfolded,
  required final VoidCallback? onToggle,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  /// How far each level is indented.
  static const indent = 20.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final toggle = onToggle;
    return Padding(
      padding: EdgeInsets.fromLTRB(12 + depth * indent, 0, 12, 0),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Icon(
                LucideIcons.cornerDownRight,
                size: 16,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TitleWithKicker(
                  title: topic.content.title,
                  kicker: topic.content.secondaryTitle,
                  titleMaxLines: 1,
                  tooltip: topic.content.title,
                ),
              ),
              if (toggle != null)
                _UnfoldButton(unfolded: unfolded, onPressed: toggle),
            ],
          ),
        ),
      ),
    );
  }
}

/// A chevron that unfolds a topic's own topics beneath it, and folds them
/// again.
class const _UnfoldButton({
  required final bool unfolded,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return IconButton(
      icon: Icon(
        unfolded ? LucideIcons.chevronUp : LucideIcons.chevronDown,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      tooltip: unfolded
          ? l10n.studysetHideInnerTopics
          : l10n.studysetShowInnerTopics,
      onPressed: onPressed,
    );
  }
}

/// The study a studyset invites, as a round icon on [background] in
/// [foreground]: a review when reviews are due, studying when only new
/// cards are, practising when no card but practice is left today, adding
/// content otherwise (where [onAdd] is given), and a pause
/// while it rests in the archive.
class const StudyActionIcon({
  required final StudyProgress? progress,
  required final bool archived,
  required final VoidCallback onStudy,
  required final VoidCallback? onAdd,
  required final Color background,
  required final Color foreground,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Within a suggestion, nothing is studied or added: a topic's sign.
    final suggestion = SuggestionMode.maybeOf(context) != null;
    final (icon, tooltip, onTap) = switch (progress) {
      _ when suggestion => (LucideIcons.layers, l10n.studysetTopics, null),
      _ when archived => (
        LucideIcons.circlePause,
        l10n.studysetArchived,
        null,
      ),
      StudyProgress(reviewsDue: > 0) => (
        LucideIcons.glasses,
        l10n.studysetActionReview,
        onStudy,
      ),
      StudyProgress(due: > 0) => (
        LucideIcons.play,
        l10n.studysetActionStudy,
        onStudy,
      ),
      StudyProgress(practice: > 0) => (
        LucideIcons.terminal,
        l10n.practiceStartShort,
        onStudy,
      ),
      _ => (LucideIcons.plus, l10n.studysetActionAdd, onAdd),
    };
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(
            dimension: 40,
            child: Icon(icon, size: 18, color: foreground),
          ),
        ),
      ),
    );
  }
}

/// No topics yet, and what they are for; New sub-studyset at the foot
/// creates the first.
class const _NoTopics() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.studysetSubStudysetsEmpty,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.studysetSubStudysetsEmptyHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
