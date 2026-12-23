import 'package:halkyone_ui/src/widget/navigation_frame.dart'
    show NavigationFrame;
import 'package:halkyone_ui/src/widget/tab_top_scroll.dart';
import 'package:material_ui/material_ui.dart';

/// Whether the tab a screen is in is the one showing. An app whose tabs stay
/// alive while hidden, each keeping its place, puts one around each tab; a
/// screen that should stop something once its tab is out of view depends on
/// this, and a `TopGradient` gives the frame its colour only while its tab
/// shows.
class const TabVisibility({
  /// Whether the tab shows.
  required final bool visible,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// Whether the tab of [context] shows; true outside the tabs, such as on a
  /// screen covering them.
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TabVisibility>()?.visible ??
      true;

  @override
  bool updateShouldNotify(TabVisibility oldWidget) =>
      visible != oldWidget.visible;
}

/// The tabs of a [NavigationFrame]'s app, as go_router's indexed stack builds
/// them for a `StatefulShellRoute`: every tab stays alive, the hidden ones
/// offstage with their animations paused, and each learns from
/// [TabVisibility] whether it shows; each keeps what scrolled in it, for
/// the frame to scroll its first screen back to the top when it is chosen
/// again ([TabTopScroll]; the developer's, 17 Nov 2026).
class const TabsStack({
  /// The tab showing.
  required final int index,

  /// The tabs, in order.
  required final List<Widget> children,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IndexedStack(
    index: index,
    children: [
      for (final (i, tab) in children.indexed)
        Offstage(
          offstage: i != index,
          child: TickerMode(
            enabled: i == index,
            child: TabVisibility(
              visible: i == index,
              child: TabTopScroll(index: i, child: tab),
            ),
          ),
        ),
    ],
  );
}
