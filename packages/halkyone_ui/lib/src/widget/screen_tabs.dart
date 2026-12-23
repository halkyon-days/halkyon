import 'dart:async';

import 'package:halkyone_ui/src/widget/folding_title.dart';
import 'package:halkyone_ui/src/widget/top_gradient.dart';
import 'package:material_ui/material_ui.dart';

/// One of [ScreenTabs]' tabs: its [label] in the tab row and [body], a
/// scroll view taking the screen's primary scroll controller (as a
/// `ListView` without a controller of its own does).
class const ScreenTab({
  /// The tab's name.
  required final String label,

  /// The tab's content.
  required final Widget body,
});

/// A screen of tabs whose row folds into the title, as Strava's: at the
/// top the tabs show under the app bar's [title]; scrolled down, they go
/// with the content and the chosen tab's name shows small under the title
/// ([FoldingTitle]), which, tapped, scrolls back up to them. The row comes
/// back at the top alone, so the content never moves but with the finger
/// (the developer's list of 17 Dec 2026, bringing back 31 Oct's: from
/// 9 Nov the row slid back in on every turn of the scrolling, moving the
/// content by its height, and from 27 Nov it stayed under the title). The
/// app bar is transparent, for a [TopGradient] around the screen.
class const ScreenTabs({
  /// The screen's name, in the app bar.
  required final String title,

  /// The tabs, in order.
  required final List<ScreenTab> tabs,

  /// The app bar's actions.
  final List<Widget> actions = const [],
  super.key,
}) extends StatefulWidget {
  this : assert(tabs.length > 1, 'A row of tabs needs several');

  @override
  State<ScreenTabs> createState() => _ScreenTabsState();
}

class _ScreenTabsState() extends State<ScreenTabs> {
  final _outer = ScrollController();
  final _nested = GlobalKey<NestedScrollViewState>();

  /// Whether the tab row has scrolled away.
  var _folded = false;

  /// The tab row's height, as laid out last.
  var _rowHeight = kTextTabBarHeight;

  @override
  void initState() {
    super.initState();
    _outer.addListener(_scrolled);
  }

  void _scrolled() {
    // Folded once the row is all but gone: as long as some of it shows,
    // it names the tab itself.
    final folded = _outer.offset >= _rowHeight - 1;
    if (folded != _folded) {
      setState(() => _folded = folded);
    }
  }

  @override
  void dispose() {
    _outer.dispose();
    super.dispose();
  }

  /// Back to the top of the tab shown, the row with it.
  void _unfold(BuildContext context) {
    final inner = _nested.currentState?.innerController;
    final still = MediaQuery.disableAnimationsOf(context);
    for (final controller in [?inner, _outer]) {
      if (!controller.hasClients) {
        continue;
      }
      for (final position in controller.positions) {
        if (still) {
          position.jumpTo(0);
        } else {
          unawaited(
            position.animateTo(
              0,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final row = TabBar(
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      dividerColor: Colors.transparent,
      tabs: [for (final tab in widget.tabs) Tab(text: tab.label)],
    );
    _rowHeight = row.preferredSize.height;
    return DefaultTabController(
      length: widget.tabs.length,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          systemOverlayStyle: TopGradient.overlayStyle(context),
          title: Builder(
            builder: (context) {
              final tabs = DefaultTabController.of(context);
              return ListenableBuilder(
                listenable: tabs,
                builder: (context, _) => FoldingTitle(
                  title: widget.title,
                  section: _folded ? widget.tabs[tabs.index].label : null,
                  onTap: () => _unfold(context),
                ),
              );
            },
          ),
          actions: [...widget.actions, const SizedBox(width: 4)],
        ),
        // The row alone in the header, nothing pinned or floating there, so
        // the tabs' content needs no room kept for it: it starts right
        // under the row, and under the app bar once the row is gone.
        body: NestedScrollView(
          key: _nested,
          controller: _outer,
          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(child: row),
          ],
          body: TabBarView(children: [for (final tab in widget.tabs) tab.body]),
        ),
      ),
    );
  }
}
