import 'dart:async';

import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/home_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_topic.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/assistant_field.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/bloc/home_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/home_layout.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/study_activity.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/activity_heatmap.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/favourites_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/goal_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/pick_up_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/streak.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/week_overview.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/widget/reading_deadlines_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/widget/pomodoro_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/widget/todays_practice_card.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The home tab, where the app opens: a study dashboard. The streak sits in
/// the app bar; below it the study goal, the studysets to pick up learning
/// in, the favourites, the week and a year of activity,
/// in the order the person arranged them. Cobalt washes down from the top
/// ([TopGradient]). Where the person searches the web or asks an assistant
/// from the app, its button stands at the lower left ([AssistantButton]).
///
/// Long-pressing a widget arranges the dashboard: a handle to drag each
/// widget elsewhere, an eye to hide or show it, Done to finish; on a phone
/// in Edit Home's sheet, a row a widget (the developer's, 27 Nov 2026:
/// widgets taller than the screen were hard to drag into place there). On
/// wide screens the widgets stand in two columns, each in its own, in the
/// one order, dragged across them while arranging (ADR 0066). The
/// arrangement follows the person to every device.
class const HomeScreen({super.key}) extends StatelessWidget {
  /// From how wide the dashboard stands in two columns, each widget in its
  /// own ([HomeLayout.columnOf]); one above the other below, in the same
  /// order.
  static const twoColumnsFrom = 960.0;

  /// How wide the two columns are together at most.
  static const twoColumnsMaxWidth = 1200.0;

  @override
  Widget build(BuildContext context) {
    final person = PersonDependencies.of(context);
    return BlocProvider(
      create: (context) => HomeBloc(
        person.studysets,
        person.cards,
        person.reviews,
        person.settings,
        person.pathProgress,
      )..add(const HomeEventStarted()),
      child: const _Home(),
    );
  }
}

class const _Home() extends StatefulWidget {
  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState() extends State<_Home> {
  DateTime? _selected;
  var _arranging = false;

  /// The list of widgets in one column, and the widget scrolled into,
  /// named small under the title (the developer's feedback of 18 Dec 2026,
  /// as the Library names its section).
  final _scroll = ScrollController();
  final _section = ValueNotifier<String?>(null);
  final _tiles = <HomeWidget, GlobalKey>{};

  /// The widgets in the list's order, as built last.
  var _order = const <HomeWidget>[];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_followSection);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _section.dispose();
    super.dispose();
  }

  /// Names the widget scrolled into: the last whose title has gone under
  /// the app bar, none before the first's has.
  void _followSection() {
    if (!mounted || !_scroll.hasClients) {
      return;
    }
    final pixels = _scroll.position.pixels;
    final l10n = AppLocalizations.of(context);
    String? current;
    for (final widget in _order) {
      final box = _tiles[widget]?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) {
        continue;
      }
      final viewport = RenderAbstractViewport.maybeOf(box);
      if (viewport == null) {
        continue;
      }
      final top = viewport.getOffsetToReveal(box, 0).offset;
      // Past the card's header, which names it itself while it shows.
      if (top + _headerHeight > pixels + 0.5) {
        break;
      }
      current = _labelOf(l10n, widget);
    }
    _section.value = current;
  }

  /// How far into a widget's card its title has gone under the app bar.
  static const _headerHeight = 48.0;

  /// Back to the top.
  void _toTop() {
    if (!_scroll.hasClients) {
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(0);
    } else {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _send(HomeEvent event) => context.read<HomeBloc>().add(event);

  /// Starts arranging the dashboard, with a tap the hand can feel: on a
  /// phone in Edit Home's sheet, wider in place.
  void _arrange() {
    if (_arranging) {
      return;
    }
    HapticFeedback.mediumImpact();
    if (context.windowSize.isAtLeastMedium) {
      setState(() => _arranging = true);
      return;
    }
    final state = context.read<HomeBloc>().state;
    if (state case HomeStateLoaded(:final layout)) {
      unawaited(
        showAdaptiveSheet<void>(
          context,
          builder: (context) => _EditHomeSheet(
            layout: layout,
            onChanged: (layout) => _send(HomeEventLayoutChanged(layout)),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, state) {
        final loaded = switch (state) {
          final HomeStateLoaded loaded => loaded,
          HomeStateLoading() => null,
        };
        final today = loaded == null ? null : localDay(loaded.now);
        return PopScope(
          canPop: !_arranging,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              setState(() => _arranging = false);
            }
          },
          child: TopGradient(
            color: Brand.primary,
            background: Theme.of(context).colorScheme.surface,
            extent: 360,
            child: _scaffold(context, l10n, loaded, today),
          ),
        );
      },
    );
  }

  Widget _scaffold(
    BuildContext context,
    AppLocalizations l10n,
    HomeStateLoaded? loaded,
    DateTime? today,
  ) => Scaffold(
    backgroundColor: Colors.transparent,
    // The keyboard covers the screen rather than shrinking it while the
    // assistant's field is open, which lifts itself above it (D69).
    resizeToAvoidBottomInset: !composerOpen(context),
    // The sections scroll on beneath the Ask field, the fade the screen
    // paints (FrameFade, in the bar's slot) and the navigation bar.
    extendBody: true,
    // Folded into its button at the lower left, as in the Library (decided
    // 2026-11-01), over the fade above the navigation bar, which the screen
    // paints beneath it.
    floatingActionButtonLocation: FrameFade.buttonLocation(
      context,
      FloatingActionButtonLocation.startFloat,
    ),
    floatingActionButton: _arranging || !assistantOn(context)
        ? null
        : const AssistantButton(topic: AssistantTopicLearning()),
    bottomNavigationBar: const FrameFade(),
    appBar: _arranging
        ? AppBar(
            backgroundColor: Colors.transparent,
            systemOverlayStyle: TopGradient.overlayStyle(context),
            leading: IconButton(
              tooltip: l10n.homeDone,
              icon: const Icon(LucideIcons.x),
              onPressed: () => setState(() => _arranging = false),
            ),
            title: Text(l10n.homeArrange),
            actions: [
              TextButton(
                onPressed: () => setState(() => _arranging = false),
                child: Text(l10n.homeDone),
              ),
              const SizedBox(width: 8),
            ],
          )
        : AppBar(
            backgroundColor: Colors.transparent,
            systemOverlayStyle: TopGradient.overlayStyle(context),
            title: ValueListenableBuilder(
              valueListenable: _section,
              builder: (context, section, _) => FoldingTitle(
                title: l10n.homeTitle,
                section: section,
                onTap: _toTop,
              ),
            ),
            actions: [
              if (loaded != null && today != null)
                StreakChip(
                  streak: loaded.streak,
                  week: weekOf(
                    today,
                    loaded.activity,
                    loaded.restDays,
                    loaded.now,
                  ),
                  today: today,
                ),
              IconButton(
                icon: const WaitingAccountsBadge(
                  child: SyncTroubleBadge(
                    child: Icon(LucideIcons.settings),
                  ),
                ),
                tooltip: l10n.settingsTitle,
                onPressed: ticked(() => context.push(RoutePaths.settings)),
              ),
              const SizedBox(width: 8),
            ],
          ),
    body: Column(
      children: [
        AppMismatchBanner(onMore: () => context.push(RoutePaths.settings)),
        Expanded(
          child: loaded == null || today == null
              ? const Center(child: AppLoadingIndicator())
              // Inside the body, which knows how much floats over its foot.
              : Builder(
                  builder: (context) => _dashboard(
                    loaded,
                    today,
                    bottom:
                        MediaQuery.paddingOf(context).bottom +
                        (assistantOn(context) ? 72 : 0),
                  ),
                ),
        ),
      ],
    ),
  );

  /// The dashboard, with [bottom] of room at the end of its list for what
  /// floats over the screen's foot.
  Widget _dashboard(
    HomeStateLoaded state,
    DateTime today, {
    required double bottom,
  }) {
    final l10n = AppLocalizations.of(context);
    final selected = _selected ?? today;
    Widget section(HomeWidget widget) => switch (widget) {
      HomeWidget.pomodoro => const PomodoroCard(),
      HomeWidget.goal => GoalCard(
        goal: state.goal,
        progress: state.goalProgress,
        onChanged: (goal) => _send(HomeEventGoalSet(goal)),
      ),
      HomeWidget.pickUp => PickUpCard(
        pickUp: state.pickUp,
        now: state.now,
        placeholder: _arranging,
      ),
      HomeWidget.favourites => FavouritesCard(placeholder: _arranging),
      HomeWidget.practice => TodaysPracticeCard(placeholder: _arranging),
      HomeWidget.deadlines => ReadingDeadlinesCard(placeholder: _arranging),
      HomeWidget.week => Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 12),
          child: WeekOverview(
            selected: selected,
            today: today,
            week: weekOf(selected, state.activity, state.restDays, state.now),
            due: state.due,
            restDays: state.restDays,
            onSelect: (day) => setState(() => _selected = day),
            onToggleRestDay: () => _send(HomeEventRestDayToggled(selected)),
          ),
        ),
      ),
      HomeWidget.activity => HomeCard(
        title: l10n.homeActivityTitle,
        child: ActivityHeatmap(activity: state.activity, today: today),
      ),
    };
    final layout = state.layout;
    Widget tile(HomeWidget widget) => GestureDetector(
      key: _tiles.putIfAbsent(widget, GlobalKey.new),
      // Taps still reach the widget's own controls.
      behavior: HitTestBehavior.translucent,
      onLongPress: _arrange,
      // The reading deadlines, Pick up learning, the favourites and today's
      // practice leave no gap while they show nothing: they keep their own.
      child:
          widget == HomeWidget.deadlines ||
              widget == HomeWidget.pickUp ||
              widget == HomeWidget.favourites ||
              widget == HomeWidget.practice
          ? section(widget)
          : Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: section(widget),
            ),
    );
    // Room at the end for what floats over the foot: the navigation bar,
    // and the assistant's button above it.
    final padding = EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Two columns where each has room for a widget's card (the
        // developer's, 27 Nov 2026), the start the wider.
        final wide = constraints.maxWidth >= HomeScreen.twoColumnsFrom;
        // In two columns no one widget is scrolled into: none is named.
        _order = wide || _arranging ? const [] : layout.shown;
        WidgetsBinding.instance.addPostFrameCallback((_) => _followSection());
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: wide
                  ? HomeScreen.twoColumnsMaxWidth
                  : readableContentMaxWidth,
            ),
            child: _arranging
                ? _Arranging(
                    layout: layout,
                    section: section,
                    columns: wide,
                    onChanged: (layout) =>
                        _send(HomeEventLayoutChanged(layout)),
                  )
                : layout.shown.isEmpty
                ? _AllHidden(onArrange: _arrange)
                : wide
                ? SingleChildScrollView(
                    padding: padding,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final column in HomeColumn.values) ...[
                          if (column != HomeColumn.start)
                            const SizedBox(width: 16),
                          Expanded(
                            flex: column == HomeColumn.start ? 3 : 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final widget in layout.inColumn(
                                  column,
                                  shownOnly: true,
                                ))
                                  tile(widget),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                : ListView(
                    controller: _scroll,
                    padding: padding,
                    children: [for (final widget in layout.shown) tile(widget)],
                  ),
          ),
        );
      },
    );
  }
}

/// With every widget hidden: what happened, and a way back to arranging.
class const _AllHidden({required final VoidCallback onArrange})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.layoutGrid,
              size: 40,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(l10n.homeAllHidden, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              l10n.homeAllHiddenBody,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              onPressed: onArrange,
              icon: const Icon(LucideIcons.eye, size: 18),
              label: Text(l10n.homeCustomise),
            ),
          ],
        ),
      ),
    );
  }
}

/// The dashboard being arranged: every widget, hidden ones greyed, each
/// with a handle beside it to drag it elsewhere and an eye on its corner to
/// hide or show it; the widgets themselves don't react meanwhile. A widget
/// picked up lifts a little, with a tap the hand can feel.
///
/// Each change shows at once and is saved behind it: the layout saved
/// comes back only once the dashboard's changes settle, and a drop showed
/// the old order until then (the developer's review of 4 Nov 2026).
class const _Arranging({
  required final HomeLayout layout,
  required final Widget Function(HomeWidget widget) section,
  required final ValueChanged<HomeLayout> onChanged,

  /// Whether in two columns, a widget's handle dragged onto one in either
  /// column putting it there, before it, or into a column's foot after its
  /// last ([HomeLayout.moved]).
  required final bool columns,
}) extends StatefulWidget {
  @override
  State<_Arranging> createState() => _ArrangingState();
}

class _ArrangingState() extends State<_Arranging> {
  /// The layout as arranged here, ahead of the one saved.
  late var _layout = widget.layout;

  /// The layouts changed here and not yet back from the settings.
  final _saving = <HomeLayout>[];

  @override
  void didUpdateWidget(_Arranging oldWidget) {
    super.didUpdateWidget(oldWidget);
    final saved = widget.layout;
    if (_saving.contains(saved)) {
      // One of ours, back: those before it are too.
      _saving.removeRange(0, _saving.indexOf(saved) + 1);
    } else if (_saving.isEmpty && saved != _layout) {
      // Changed elsewhere, as on another device.
      _layout = saved;
    }
  }

  void _change(HomeLayout layout) {
    setState(() => _layout = layout);
    _saving.add(layout);
    widget.onChanged(layout);
  }

  /// The widget being arranged: the eye on its corner, faint while hidden;
  /// the widget itself takes no taps meanwhile.
  Widget _arranged(HomeLayout layout, HomeWidget widget) => Stack(
    children: [
      // Room at the top end for the eye on the corner.
      Padding(
        padding: const EdgeInsetsDirectional.only(top: 8, end: 8),
        child: IgnorePointer(
          child: Opacity(
            opacity: layout.hidden.contains(widget) ? 0.4 : 1,
            child: this.widget.section(widget),
          ),
        ),
      ),
      PositionedDirectional(
        top: 0,
        end: 0,
        child: _EyeBadge(
          hidden: layout.hidden.contains(widget),
          label: _labelOf(AppLocalizations.of(context), widget),
          onTap: () => _change(
            layout.withHidden(
              layout.hidden.contains(widget)
                  ? ({...layout.hidden}..remove(widget))
                  : {...layout.hidden, widget},
            ),
          ),
        ),
      ),
    ],
  );

  /// Both columns, every widget with its handle, hidden ones greyed; a
  /// handle dragged onto a widget puts its own before it, onto a column's
  /// foot after its last, with a tap the hand can feel as it lifts.
  Widget _columns(BuildContext context, HomeLayout layout) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    // Where a drop would put what is dragged: a line above.
    Widget target({
      required HomeColumn column,
      required HomeWidget? before,
      required Widget child,
    }) => DragTarget<HomeWidget>(
      onWillAcceptWithDetails: (details) => details.data != before,
      onAcceptWithDetails: (details) =>
          _change(layout.moved(details.data, column, before: before)),
      builder: (context, candidates, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            height: candidates.isEmpty ? 0 : 4,
            margin: EdgeInsets.only(bottom: candidates.isEmpty ? 0 : 8),
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          child,
        ],
      ),
    );
    Widget handle(HomeWidget widget) {
      final name = _labelOf(l10n, widget);
      final grip = MouseRegion(
        cursor: SystemMouseCursors.grab,
        child: Semantics(
          label: l10n.homeDragToReorder,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Icon(
              LucideIcons.gripVertical,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      );
      return Draggable<HomeWidget>(
        key: ValueKey('handle $name'),
        data: widget,
        onDragStarted: HapticFeedback.mediumImpact,
        // The widget's name lifted, as the widgets are too tall to carry.
        feedback: Material(
          elevation: 8,
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.gripVertical, color: scheme.onSurfaceVariant),
                const SizedBox(width: 8),
                Text(name),
              ],
            ),
          ),
        ),
        childWhenDragging: Opacity(opacity: 0.4, child: grip),
        child: grip,
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final column in HomeColumn.values) ...[
            if (column != HomeColumn.start) const SizedBox(width: 16),
            Expanded(
              flex: column == HomeColumn.start ? 3 : 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final widget in layout.inColumn(column))
                    target(
                      column: column,
                      before: widget,
                      child: Padding(
                        key: ValueKey('arranged $widget'),
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            handle(widget),
                            Expanded(child: _arranged(layout, widget)),
                          ],
                        ),
                      ),
                    ),
                  // The column's foot, to put a widget after its last.
                  target(
                    column: column,
                    before: null,
                    child: const SizedBox(height: 96),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final layout = _layout;
    final section = widget.section;
    String label(HomeWidget widget) => _labelOf(l10n, widget);
    if (widget.columns) {
      return _columns(context, layout);
    }
    return ReorderableListView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      buildDefaultDragHandles: false,
      onReorderStart: (_) => HapticFeedback.mediumImpact(),
      proxyDecorator: (child, index, animation) => AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) {
          final lift = Curves.easeInOut.transform(animation.value);
          return Transform.scale(
            scale: 1 + 0.03 * lift,
            child: Material(
              color: Colors.transparent,
              elevation: 8 * lift,
              shadowColor: theme.colorScheme.shadow,
              borderRadius: BorderRadius.circular(12),
              child: child,
            ),
          );
        },
      ),
      onReorderItem: (from, to) {
        final order = [...layout.order];
        final moved = order.removeAt(from);
        order.insert(to, moved);
        _change(layout.withOrder(order));
      },
      children: [
        for (final (i, widget) in layout.order.indexed)
          Padding(
            key: ValueKey(widget),
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                // A plain handle: a button's tap and a tooltip's long press
                // would compete with the drag, which then started late.
                ReorderableDragStartListener(
                  index: i,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.grab,
                    child: Semantics(
                      label: l10n.homeDragToReorder,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Icon(
                          LucideIcons.gripVertical,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      // Room at the top end for the eye on the corner.
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          top: 8,
                          end: 8,
                        ),
                        child: IgnorePointer(
                          child: Opacity(
                            opacity: layout.hidden.contains(widget) ? 0.4 : 1,
                            child: section(widget),
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        top: 0,
                        end: 0,
                        child: _EyeBadge(
                          hidden: layout.hidden.contains(widget),
                          label: label(widget),
                          onTap: () => _change(
                            layout.withHidden(
                              layout.hidden.contains(widget)
                                  ? ({...layout.hidden}..remove(widget))
                                  : {...layout.hidden, widget},
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// [widget]'s name, as arranging names it.
String _labelOf(AppLocalizations l10n, HomeWidget widget) => switch (widget) {
  HomeWidget.pomodoro => l10n.pomodoroTitle,
  HomeWidget.goal => l10n.homeWidgetGoal,
  HomeWidget.pickUp => l10n.homeWidgetPickUp,
  HomeWidget.favourites => l10n.favouritesTitle,
  HomeWidget.practice => l10n.homeWidgetPractice,
  HomeWidget.deadlines => l10n.homeWidgetDeadlines,
  HomeWidget.week => l10n.homeWidgetWeek,
  HomeWidget.activity => l10n.homeWidgetActivity,
};

/// Edit Home, on a phone: every widget a row by its name, top to bottom,
/// a grip to drag it elsewhere and an eye to hide or show it, each change
/// shown on the dashboard behind at once ([onChanged]).
class const _EditHomeSheet({
  required final HomeLayout layout,
  required final ValueChanged<HomeLayout> onChanged,
}) extends StatefulWidget {
  @override
  State<_EditHomeSheet> createState() => _EditHomeSheetState();
}

class _EditHomeSheetState() extends State<_EditHomeSheet> {
  late var _layout = widget.layout;

  void _change(HomeLayout layout) {
    setState(() => _layout = layout);
    widget.onChanged(layout);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final layout = _layout;
    return SheetScaffold(
      title: l10n.homeEditTitle,
      // Seven rows: built at once, in the sheet's own scrolling.
      body: ReorderableListView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        onReorderStart: (_) => HapticFeedback.mediumImpact(),
        onReorderItem: (from, to) {
          final order = [...layout.order];
          order.insert(to, order.removeAt(from));
          _change(layout.withOrder(order));
        },
        children: [
          for (final (index, widget) in layout.order.indexed)
            ListTile(
              key: ValueKey(widget),
              contentPadding: EdgeInsets.zero,
              leading: ReorderableDragStartListener(
                index: index,
                child: Semantics(
                  label: l10n.homeDragToReorder,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Icon(
                      LucideIcons.gripVertical,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              title: Text(
                _labelOf(l10n, widget),
                style: layout.hidden.contains(widget)
                    ? TextStyle(color: theme.colorScheme.onSurfaceVariant)
                    : null,
              ),
              trailing: IconButton(
                tooltip: layout.hidden.contains(widget)
                    ? l10n.homeShowWidget(_labelOf(l10n, widget))
                    : l10n.homeHideWidget(_labelOf(l10n, widget)),
                icon: Icon(
                  layout.hidden.contains(widget)
                      ? LucideIcons.eyeOff
                      : LucideIcons.eye,
                ),
                onPressed: () => _change(
                  layout.withHidden(
                    layout.hidden.contains(widget)
                        ? ({...layout.hidden}..remove(widget))
                        : {...layout.hidden, widget},
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The eye on a widget's corner while arranging: open while it shows,
/// crossed out while hidden; a tap turns it.
class const _EyeBadge({
  required final bool hidden,
  required final String label,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tooltip = hidden
        ? l10n.homeShowWidget(label)
        : l10n.homeHideWidget(label);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: theme.colorScheme.surface,
        shape: const CircleBorder(),
        elevation: 1,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(
              hidden ? LucideIcons.eyeOff : LucideIcons.eye,
              size: 16,
              color: theme.colorScheme.onSurfaceVariant,
              semanticLabel: tooltip,
            ),
          ),
        ),
      ),
    );
  }
}
