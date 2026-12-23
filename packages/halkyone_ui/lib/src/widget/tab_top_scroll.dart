import 'dart:async';

import 'package:halkyone_ui/src/widget/navigation_frame.dart'
    show NavigationFrame;
import 'package:halkyone_ui/src/widget/tab_visibility.dart' show TabsStack;
import 'package:material_ui/material_ui.dart';

/// What scrolls a tab's first screen back to its top when the tab already
/// shown is chosen again (the developer's, 17 Nov 2026, as a phone's apps
/// do): a [NavigationFrame] keeps one and hands it to the [TabTopScroll]
/// around each of its tabs, which a [TabsStack] puts there.
///
/// No screen needs to know: a tab's [TabTopScroll] keeps the vertical
/// scrolling views that scrolled in it, and scrolls back to their top those
/// still on the screen in view.
final class TabScrollTops() {
  /// Each tab's scroller, by the tab's index.
  final _tabs = <int, _TabTopScrollState>{};

  /// Scrolls tab [index]'s screen in view to its top, over 300 ms easing
  /// out, at once without animations; nothing where it is there already.
  /// Tells the [TabChosenAgain]s on that screen too.
  void scrollToTop(int index) => _tabs[index]?._scrollToTop();

  /// The scrollers of the frame around [context]; none outside one.
  static TabScrollTops? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<TabScrollTopsScope>()?.tops;
}

/// Hands [tops] to the tabs below it.
class const TabScrollTopsScope({
  /// The frame's scrollers.
  required final TabScrollTops tops,
  required super.child,
  super.key,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(TabScrollTopsScope oldWidget) =>
      tops != oldWidget.tops;
}

/// Around tab [index]: keeps the vertical scrolling views that scrolled in
/// it, for [TabScrollTops] to scroll back to their top.
class const TabTopScroll({
  /// Which tab it is.
  required final int index,

  /// The tab.
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  /// How long scrolling back to the top takes.
  static const duration = Duration(milliseconds: 300);

  @override
  State<TabTopScroll> createState() => _TabTopScrollState();
}

class _TabTopScrollState() extends State<TabTopScroll> {
  /// The frame's scrollers this tab is known to.
  TabScrollTops? _tops;

  /// The vertical scrolling views that scrolled in this tab, the latest
  /// last.
  final _scrolled = <ScrollableState>[];

  /// The screens in this tab listening for it to be chosen again.
  final _listening = <_TabChosenAgainState>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _register(TabScrollTops.maybeOf(context), widget.index);
  }

  @override
  void didUpdateWidget(TabTopScroll oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _unregister(oldWidget.index);
      _register(_tops, widget.index);
    }
  }

  @override
  void dispose() {
    _unregister(widget.index);
    super.dispose();
  }

  void _register(TabScrollTops? tops, int index) {
    if (!identical(tops, _tops)) {
      _unregister(index);
      _tops = tops;
    }
    tops?._tabs[index] = this;
  }

  void _unregister(int index) {
    if (identical(_tops?._tabs[index], this)) {
      _tops!._tabs.remove(index);
    }
  }

  /// Keeps the view a vertical scroll started or moved in, the latest last.
  bool _scrolledIn(ScrollNotification notification) {
    final at = notification.context;
    if (notification.metrics.axis == Axis.vertical &&
        at != null &&
        at.findAncestorWidgetOfExactType<TabScrollKept>() == null &&
        (notification is ScrollStartNotification ||
            notification is ScrollUpdateNotification)) {
      final scrollable = Scrollable.maybeOf(at);
      if (scrollable != null &&
          (_scrolled.isEmpty || !identical(_scrolled.last, scrollable))) {
        _scrolled
          ..remove(scrollable)
          ..add(scrollable);
      }
    }
    return false;
  }

  /// Scrolls every view kept that is still on the screen in view back to
  /// its top, those inside others first: a list inside a header folding
  /// away (a `NestedScrollView`) goes back with its header, which the outer
  /// view's scroll, last, brings along.
  void _scrollToTop() {
    for (final listener in [..._listening]) {
      if (listener.mounted &&
          (ModalRoute.of(listener.context)?.isCurrent ?? true)) {
        listener.widget.onChosenAgain();
      }
    }
    _scrolled.removeWhere((scrollable) => !scrollable.mounted);
    final shown = [
      for (final scrollable in _scrolled)
        if (ModalRoute.of(scrollable.context)?.isCurrent ?? true)
          (scrollable, depth: _depthOf(scrollable.context)),
    ]..sort((a, b) => b.depth.compareTo(a.depth));
    final still = MediaQuery.disableAnimationsOf(context);
    for (final (scrollable, depth: _) in shown) {
      final position = scrollable.position;
      final top = position.minScrollExtent;
      if (position.pixels <= top) {
        continue;
      }
      if (still) {
        position.jumpTo(top);
      } else {
        unawaited(
          position.animateTo(
            top,
            duration: TabTopScroll.duration,
            curve: Curves.easeOutCubic,
          ),
        );
      }
    }
  }

  /// How deep [context] stands in the tree.
  static int _depthOf(BuildContext context) {
    var depth = 0;
    context.visitAncestorElements((_) {
      depth++;
      return true;
    });
    return depth;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: _scrolledIn,
        child: widget.child,
      );
}

/// Keeps the scrolling views below it where they are when their tab is
/// chosen again: a view whose top isn't where it starts, as Myrmex's hour
/// grids, scrolled to the time now, whose 0:00 would be no use (17 Nov
/// 2026).
class const TabScrollKept({
  /// The views kept where they are.
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => child;
}

/// Calls [onChosenAgain] when the tab it is in, showing its first screen,
/// is chosen again, after or without scrolling it back to its top
/// ([TabScrollTops]), while no page lies over it: Explore puts the keys in
/// its search then (the developer's, 2 Dec 2026). Outside a tab of a
/// [NavigationFrame], it is never called.
class const TabChosenAgain({
  /// What the screen does.
  required final VoidCallback onChosenAgain,

  /// The screen.
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<TabChosenAgain> createState() => _TabChosenAgainState();
}

class _TabChosenAgainState() extends State<TabChosenAgain> {
  _TabTopScrollState? _tab;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tab = context.findAncestorStateOfType<_TabTopScrollState>();
    if (!identical(tab, _tab)) {
      _tab?._listening.remove(this);
      _tab = tab?.._listening.add(this);
    }
  }

  @override
  void dispose() {
    _tab?._listening.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
