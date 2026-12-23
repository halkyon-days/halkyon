import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/content_changes.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft_review.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/model/citation.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/widget/source_list.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/widget/source_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/widget/source_view.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/content_changes_view.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/suggestion_mode.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/studyset_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_panel_parts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_parts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What stands beside a studyset's material, one at a time.
enum StudysetSide() {
  /// Its topics.
  topics,

  /// Its description.
  introduction,

  /// The works it cites.
  bibliography,
}

/// Beside a studyset's material, a split of its topics, its introduction
/// and its bibliography, as Tomorrow University's challenges have it
/// (decided by the developer, 10 Nov 2026): in the side column from
/// expanded windows on, in the topics' sheet below. It opens on the topics;
/// a studyset without a description has no introduction to show. Every
/// level shows it, each its own introduction and bibliography.
class const StudysetSidePanel({
  /// The studyset.
  required final Studyset studyset,

  /// Its topics, as the rail lists them.
  required final Widget topics,
  super.key,
}) extends StatefulWidget {
  /// The key of the split's switch.
  static const switchKey = ValueKey('studyset-side-switch');

  @override
  State<StudysetSidePanel> createState() => _StudysetSidePanelState();
}

class _StudysetSidePanelState() extends State<StudysetSidePanel> {
  var _shown = StudysetSide.topics;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final studyset = widget.studyset;
    // In a suggestion, the studyset as it is now where it changes it, and
    // what of it changes, marked on its tab (Halkyon's ADR 0065, D17).
    final before = _beforeOf(context, studyset);
    final changed = {
      if (before != null &&
          hasChanges(
            now: before.description,
            proposed: studyset.content.description,
          ))
        StudysetSide.introduction,
      if (before != null &&
          !listEquals(before.bibliography, studyset.content.bibliography))
        StudysetSide.bibliography,
    };
    final sides = [
      StudysetSide.topics,
      if (!studyset.content.description.isBlank) StudysetSide.introduction,
      StudysetSide.bibliography,
    ];
    // One gone (its description emptied) shows the topics again.
    final shown = sides.contains(_shown) ? _shown : StudysetSide.topics;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: MaterialPart.tabsHeight + 1,
          child: _SideTabs(
            key: StudysetSidePanel.switchKey,
            sides: sides,
            current: shown,
            changed: changed,
            label: (side) => switch (side) {
              StudysetSide.topics => l10n.studysetTopics,
              StudysetSide.introduction => l10n.studysetSideIntroduction,
              StudysetSide.bibliography => l10n.studysetBibliography,
            },
            onChosen: (side) => setState(() => _shown = side),
          ),
        ),
        Expanded(
          child: switch (shown) {
            StudysetSide.topics => widget.topics,
            StudysetSide.introduction => _Introduction(
              studyset: studyset,
              before: changed.contains(StudysetSide.introduction)
                  ? before
                  : null,
            ),
            StudysetSide.bibliography =>
              changed.contains(StudysetSide.bibliography)
                  ? _ChangedBibliography(
                      before: before!.bibliography,
                      after: studyset.content.bibliography,
                    )
                  : _Bibliography(studyset: studyset),
          },
        ),
      ],
    );
  }
}

/// The split's switch: Material 3's secondary tabs, as Vaia's (the
/// developer's review, 17 Nov 2026, in place of the pill the parts keep):
/// plain labels from the panel's start, the [current] one in the primary
/// colour over a line as wide as its label, rounded at its top, the others
/// muted, a hairline under the row. A widget of its own rather than a
/// `TabBar`: there are no pages to swipe between, and the sides come and go
/// with the introduction, which a `TabController`'s length would follow.
/// Each is a tab for the keyboard and screen readers, read as chosen or not.
class const _SideTabs({
  required final List<StudysetSide> sides,
  required final StudysetSide current,
  required final String Function(StudysetSide side) label,

  /// The sides a suggestion changes, marked with a dot.
  final Set<StudysetSide> changed = const {},
  required final ValueChanged<StudysetSide> onChosen,
  super.key,
}) extends StatefulWidget {
  /// The key of the line under the current tab.
  static const indicatorKey = ValueKey('studyset-side-indicator');

  @override
  State<_SideTabs> createState() => _SideTabsState();
}

/// The line under the current tab slides to the one chosen and takes its
/// width, as the material's tabs' does (the developer's feedback of 18 Dec
/// 2026), measured from the labels once laid out.
class _SideTabsState() extends State<_SideTabs> {
  final _row = GlobalKey();
  final _labels = <StudysetSide, GlobalKey>{};

  /// Where the line is, from the row's start, and how wide; null until the
  /// labels are laid out.
  ({double left, double width})? _line;

  /// Whether the line moves to where it goes, rather than starting there.
  var _slides = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void didUpdateWidget(_SideTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  void _measure() {
    if (!mounted) {
      return;
    }
    final row = _row.currentContext?.findRenderObject();
    final label = _labels[widget.current]?.currentContext?.findRenderObject();
    if (row is! RenderBox || label is! RenderBox || !label.hasSize) {
      return;
    }
    final left = label.localToGlobal(Offset.zero, ancestor: row).dx;
    final line = (left: left, width: label.size.width);
    if (line != _line) {
      setState(() {
        _slides = _line != null;
        _line = line;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final line = _line;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Stack(
              key: _row,
              children: [
                Row(
                  // The labels sit on the line, their indicator on it.
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final side in widget.sides)
                      _sideTab(
                        side: side,
                        chosen: side == widget.current,
                        theme: theme,
                        colors: colors,
                      ),
                  ],
                ),
                if (line != null)
                  AnimatedPositioned(
                    duration: _slides && !reduced
                        ? const Duration(milliseconds: 250)
                        : Duration.zero,
                    curve: Curves.easeOutCubic,
                    left: line.left,
                    width: line.width,
                    bottom: 0,
                    height: 3,
                    child: DecoratedBox(
                      key: _SideTabs.indicatorKey,
                      decoration: BoxDecoration(
                        color: colors.primary,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(3),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Divider(height: 1, thickness: 1, color: colors.outlineVariant),
      ],
    );
  }

  Widget _sideTab({
    required StudysetSide side,
    required bool chosen,
    required ThemeData theme,
    required ColorScheme colors,
  }) => Semantics(
    button: true,
    selected: chosen,
    inMutuallyExclusiveGroup: true,
    child: InkWell(
      onTap: () => widget.onChosen(side),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Padding(
          // Room for the line beneath, drawn across the row.
          padding: const EdgeInsets.only(top: 12, bottom: 15),
          child: Row(
            key: _labels.putIfAbsent(side, GlobalKey.new),
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label(side),
                maxLines: 1,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: chosen ? colors.primary : colors.onSurfaceVariant,
                ),
              ),
              if (widget.changed.contains(side)) const _ChangedDot(),
            ],
          ),
        ),
      ),
    ),
  );
}

/// In a suggestion, the studyset [studyset] as it is now, where the
/// suggestion changes it; else none.
StudysetContent? _beforeOf(BuildContext context, Studyset studyset) =>
    switch (SuggestionMode.maybeOf(
      context,
    )?.entryOf(DraftItemKind.studyset, studyset.id)) {
      DraftEntry(
        mark: DraftMark.changed,
        :final StudysetContent current,
      ) =>
        current,
      _ => null,
    };

/// A tab's mark that a suggestion changes what it shows.
class const _ChangedDot() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    label: AppLocalizations.of(context).draftChanged,
    child: Container(
      width: 8,
      height: 8,
      margin: const EdgeInsetsDirectional.only(start: 6),
      decoration: BoxDecoration(
        color: suggestionColours(context).changed,
        shape: BoxShape.circle,
      ),
    ),
  );
}

/// The studyset's description, whole, scrolling; in a suggestion that
/// changes it, with what it changes in it as it is now ([before]) marked.
class const _Introduction({
  required final Studyset studyset,
  final StudysetContent? before,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    final description = studyset.content.description;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: switch (before) {
        final before? => ChangedRichText(
          now: before.description,
          proposed: description,
          textStyle: style,
        ),
        // Written out line by line as the tab opens (the developer's
        // feedback of 18 Dec 2026).
        null => LineReveal(
          lineHeight: (style?.fontSize ?? 14) * (style?.height ?? 1.5),
          child: HalkyonContentView(content: description, textStyle: style),
        ),
      },
    );
  }
}

/// [child] written out line by line as it first shows, each line of
/// [lineHeight] appearing [perLine] after the one above, the whole taking
/// at most [most]; at once without animations.
class const LineReveal({
  required final double lineHeight,
  required final Widget child,
  final Duration perLine = const Duration(milliseconds: 35),
  final Duration most = const Duration(milliseconds: 900),
  super.key,
}) extends StatefulWidget {
  @override
  State<LineReveal> createState() => _LineRevealState();
}

class _LineRevealState()
    extends State<LineReveal>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isDismissed) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        // Its length known once laid out: a line's time each.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }
          final height = context.size?.height ?? 0;
          final lines = (height / widget.lineHeight).ceil().clamp(1, 1000);
          final duration = widget.perLine * lines;
          _controller.duration = duration > widget.most
              ? widget.most
              : duration;
          _controller.forward();
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) {
      final shown = _controller.value;
      if (shown >= 1) {
        return child!;
      }
      return ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) {
          // Whole lines, the last of them fading in.
          final lines = (bounds.height / widget.lineHeight).ceil().clamp(
            1,
            1000,
          );
          final reached = shown * lines;
          final whole = reached.floor();
          final top = whole * widget.lineHeight / bounds.height;
          final bottom = (whole + 1) * widget.lineHeight / bounds.height;
          final fading = reached - whole;
          return LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white,
              Colors.white,
              Colors.white.withValues(alpha: fading),
              Colors.white.withValues(alpha: fading),
              Colors.transparent,
            ],
            stops: [
              0,
              top.clamp(0, 1),
              top.clamp(0, 1),
              bottom.clamp(0, 1),
              bottom.clamp(0, 1),
            ],
          ).createShader(bounds);
        },
        child: child,
      );
    },
  );
}

/// The works a suggestion would have the studyset cite ([after]), with
/// those it adds marked and those it removes from [before] struck through
/// after them, in the device's citation style; to be read, not changed.
class const _ChangedBibliography({
  required final List<Source> before,
  required final List<Source> after,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final style = citationStyleOf(context);
    final base = theme.textTheme.bodyMedium ?? const TextStyle();
    final rows = [
      for (final source in after)
        (source, before.contains(source) ? null : suggestionAdded),
      for (final source in before)
        if (!after.contains(source)) (source, suggestionRemoved),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudysetPanelHeading(
          icon: LucideIcons.quote,
          title: l10n.studysetBibliography,
          count: after.length,
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              for (final (source, kind) in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Semantics(
                    label: switch (kind) {
                      suggestionAdded => l10n.draftNew,
                      suggestionRemoved => l10n.draftRemoved,
                      _ => null,
                    },
                    child: Text.rich(
                      TextSpan(
                        children: [
                          for (final run in formatCitation(source, style))
                            TextSpan(
                              text: run.text,
                              style: run.italic
                                  ? const TextStyle(fontStyle: FontStyle.italic)
                                  : null,
                            ),
                        ],
                      ),
                      style: kind == null
                          ? base
                          : changeStyleOf(context, kind, base),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The works the studyset cites, laid out as its topics are: to be read and,
/// behind the edit button, changed, with Add a source at the foot (the
/// developer's, 25 Nov 2026); each change is kept as it happens, on top of
/// the studyset as it is by then. A Viewer reads them (Halkyon's ADR 0044,
/// D30).
class const _Bibliography({required final Studyset studyset})
    extends StatefulWidget {
  @override
  State<_Bibliography> createState() => _BibliographyState();
}

class _BibliographyState() extends State<_Bibliography> {
  var _editing = false;

  /// The studyset as it is now.
  Studyset get _current => switch (context.read<StudysetListBloc>().state) {
    StudysetListStateLoaded(:final studysets) => studysets.firstWhere(
      (each) => each.id == widget.studyset.id,
      orElse: () => widget.studyset,
    ),
    _ => widget.studyset,
  };

  void _save(List<Source> bibliography) => context.read<StudysetListBloc>().add(
    StudysetListEventContentChanged(
      widget.studyset.id,
      _current.content.withBibliography(bibliography),
    ),
  );

  Future<void> _add() async {
    if (await showSourceSheet(context) case final source? when mounted) {
      _save([..._current.content.bibliography, source]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sources = widget.studyset.content.bibliography;
    final viewOnly = widget.studyset.viewOnly;
    final editing = _editing && sources.isNotEmpty && !viewOnly;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudysetPanelHeading(
          icon: LucideIcons.quote,
          title: l10n.studysetBibliography,
          count: sources.length,
          trailing: sources.isEmpty || viewOnly
              ? null
              : IconButton(
                  tooltip: editing ? l10n.sourcesEditDone : l10n.sourcesEdit,
                  isSelected: editing,
                  icon: const Icon(LucideIcons.pencil),
                  selectedIcon: const Icon(LucideIcons.check),
                  onPressed: () => setState(() => _editing = !editing),
                ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              SourceList(
                sources: sources,
                onChanged: viewOnly ? null : _save,
                editing: editing,
                adds: false,
                // As the topics come (the developer's feedback of 18 Dec
                // 2026).
                entrance: true,
              ),
            ],
          ),
        ),
        if (!viewOnly)
          StudysetPanelFoot(
            label: l10n.sourceAdd,
            onPressed: () => unawaited(_add()),
          ),
      ],
    );
  }
}
