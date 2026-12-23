import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_ui/l10n/halkyone_ui_localizations.dart';
import 'package:halkyone_ui/src/layout/window_size.dart';
import 'package:halkyone_ui/src/theme/readable_tone.dart';
import 'package:halkyone_ui/src/widget/cut_text.dart';
import 'package:halkyone_ui/src/widget/flush_navigation_bar.dart';
import 'package:halkyone_ui/src/widget/icon_image.dart';
import 'package:halkyone_ui/src/widget/screen_tint.dart';
import 'package:halkyone_ui/src/widget/sidebar_item.dart';
import 'package:halkyone_ui/src/widget/staggered_entrance.dart';
import 'package:halkyone_ui/src/widget/tab_top_scroll.dart';
import 'package:halkyone_ui/src/widget/tab_visibility.dart';
import 'package:halkyone_ui/src/widget/tinted_frame.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A tab of a [NavigationFrame]: its label and icons, built by the app (a
/// badge around one); its selected icon its icon where null.
typedef FrameDestination = ({
  String label,
  Widget icon,
  Widget? selectedIcon,
});

/// The frame around an app's tabs, every Halkyon app's (decided 2026-10-30,
/// from Halkyon Learn's): a navigation rail at the side from medium windows
/// on, the app's [icon] atop it leading to the first tab as a website's logo
/// does, and below that a bar flush with the window's foot, the screens
/// fading out above it into the background of the one in view
/// ([FlushNavigationBar], [ScreenTint]; decided 7 Nov 2026 by the developer,
/// in place of a bar floating above the foot).
///
/// From medium windows on, the window takes the colour of the screen in view
/// ([ScreenTint], as Vaia does): the rail sits on it, and the screen is a
/// rounded panel inset on it, with its own wash at the top. Below that, each
/// screen washes its top itself.
///
/// Every choice ticks before [onSelected]: the lightest haptic the platform
/// has (a clock tick on Android), where the device has a motor and the
/// system's touch feedback is on. Choosing the tab already selected is
/// passed on too, for the app to go back to its first screen, as Material
/// prescribes; where the app says the tab shows its first screen already
/// ([showsFirstScreen]), the frame scrolls that screen back to its top
/// instead, smoothly, and passes nothing on (the developer's, 17 Nov 2026:
/// [TabScrollTops], which a [TabsStack] of the frame's tabs gets).
///
/// On the bar (the developer's choice, 8 Nov 2026, after trying the
/// variants on a phone), a tap on another destination sends a wave over it
/// from that destination, unless animations are off, and the destination
/// chosen takes the colour of the screen in view ([ScreenTint.color],
/// [accent] until a screen claims one), legible on the bar, without
/// Material's ripple and with its indicator there at once; a tab changed
/// otherwise (a link, back) sends no wave, as the wave answers the finger.
///
/// From expanded windows on, where the app keeps the choice
/// ([onSidebarChanged]), the rail opens into a sidebar 256 wide
/// ([sidebarOpen]; decided by the developer, 9 and 10 Nov 2026, as Proton
/// Drive's): the app named beside its icon, each tab its label beside its
/// icon, the icons where the rail had them, then what the app lists there
/// ([sidebarSections], Myrmex's favourites and projects); its labels come
/// in one after another, top to bottom, all at once without animations.
/// As Mistral's (the developer's, 16 Nov 2026): the app's icon atop the
/// closed rail opens it, showing the toggle's icon in its place under a
/// mouse, a tap on touch; the open sidebar closes from the end of its head;
/// Ctrl+B opens and closes it wherever the focus isn't taken by a field
/// that answers Ctrl+B itself (a rich text's bold). Medium windows keep the
/// rail alone, open or not, its icon leading to the first tab.
///
/// Below its tabs, about 24 apart, the rail lists [railItems] (the app's
/// favourites, 36 high; the developer's, 16 Nov 2026), in medium windows
/// too, the one open highlighted ([RailItem.selected]).
///
/// From expanded windows on, [railFoot] stands at the foot of the rail and
/// of the open sidebar, or [sidebarFoot] there, as wide as the sidebar,
/// and [sidePane] at the window's end, [paneWidth] wide, the screen
/// narrowing beside it (Halkyon's assistant's button and its pane; the
/// developer's, 16 Nov 2026), its border dragged where the app keeps its
/// width ([onPaneWidthChanged], [TintFrame]; 17 Nov 2026).
///
/// Only what is listed below the tabs scrolls, the rail's items and the
/// open sidebar's sections alike: the head, the tabs and the foot stay
/// where they are (the developer's, 17 Nov 2026), unless the window is too
/// short for the tabs, which then scroll too. The open sidebar's rows are
/// [SidebarItem]s, the one open outlined as the rail's ([RailItem]; the
/// developer's, 17 Nov 2026), and its sections fold (`SidebarSection`).
class const NavigationFrame({
  /// The tabs, in order.
  required final List<FrameDestination> destinations,

  /// The tab showing.
  required final int selectedIndex,

  /// Called with the tab chosen, after the tick; the tab shown chosen
  /// again too, unless [showsFirstScreen] says it shows its first screen.
  required final ValueChanged<int> onSelected,

  /// The app's name, as its icon atop the rail is read out.
  required final String appName,

  /// The app's icon, square, atop the rail.
  required final ImageProvider icon,

  /// The app's colour, its icon's last and its screens' wash (Learn's
  /// purple, Todo's strawberry, Taygete's carrot, Enhydra's fern): the bar's
  /// until a screen claims a colour of its own ([ScreenTint.color]), which
  /// the bar takes from then on.
  required final Color accent,

  /// The tab's screens.
  required final Widget child,

  /// Whether the bar below medium windows steps aside, for a screen with a
  /// bar of its own at the bottom: Material 3 puts the navigation bar on the
  /// top-level screens and the actions of those below in a toolbar, never
  /// both at once (as Vaia does). The rail of wider windows stays.
  final bool hidesNavigationBar = false,

  /// What stands above the bar on every tab while it matters (Taygete's
  /// recording under way, as Strava's): right above the bar below medium
  /// windows, at the foot of the screen's panel from there on; none
  /// while null.
  final Widget? status,

  /// What stands above every tab while it matters (halkyone_app's banner on
  /// mobile data, Halkyon's ADR 0042): its screens below it without the
  /// system's top inset, which the banner keeps clear of itself (a
  /// `SafeArea` without its bottom); none while null.
  final Widget? banner,

  /// Whether the rail is open into the sidebar, from expanded windows on.
  final bool sidebarOpen = false,

  /// Called with whether the sidebar is to be open, once its toggle is
  /// chosen, for the app to keep (halkyone_app's `Look`); no toggle where
  /// null.
  final ValueChanged<bool>? onSidebarChanged,

  /// What the open sidebar lists below the tabs; nothing where null.
  final Widget? sidebarSections,

  /// What the closed rail lists below its tabs (the app's favourites).
  final List<Widget> railItems = const [],

  /// What stands at the foot of the rail and the open sidebar, from
  /// expanded windows on; nothing where null.
  final Widget? railFoot,

  /// What stands at the foot of the open sidebar instead of [railFoot], as
  /// wide as the sidebar but for 12 on either side; [railFoot] where null.
  final Widget? sidebarFoot,

  /// A pane at the window's end, from expanded windows on; none where null.
  final Widget? sidePane,

  /// How wide [sidePane] is, as the app keeps it.
  final double paneWidth = sidePaneWidth,

  /// Whether [sidePane] stands at the window's start, after the rail
  /// ([TintFrame.paneAtStart]).
  final bool paneAtStart = false,

  /// Called with the width [sidePane]'s border was dragged to, for the app
  /// to keep; the border stays put where null.
  final ValueChanged<double>? onPaneWidthChanged,

  /// Whether tab `index` shows its first screen, asked as the tab shown is
  /// chosen again: that screen then scrolls back to its top, and
  /// [onSelected] isn't called (the developer's, 17 Nov 2026). Never asked
  /// where null, the tab's choice always the app's.
  final bool Function(int index)? showsFirstScreen,

  /// Which of the [TabsStack]'s children tab `index` shows, where the two
  /// count differently (Taygete's Record left out of the tabs, its branch
  /// kept); the same where null.
  final int Function(int index)? stackIndexOf,
  super.key,
}) extends StatefulWidget {
  /// The key of the side pane's panel.
  static const sidePaneKey = Key('navigationSidePane');

  /// How wide the side pane is (the developer's choice, 16 Nov 2026), as
  /// [TintFrame] has it.
  static const sidePaneWidth = TintFrame.paneDefaultWidth;

  /// The key of the open sidebar.
  static const sidebarKey = Key('navigationSidebar');

  /// The key of the closed rail, its tabs and the items below them.
  static const railKey = Key('navigationRail');

  /// How wide the open sidebar is (the developer's choice, 10 Nov 2026).
  static const sidebarWidth = 256.0;

  @override
  State<NavigationFrame> createState() => _NavigationFrameState();
}

class _NavigationFrameState() extends State<NavigationFrame> {
  final _tint = ScreenTint();

  /// What scrolls a tab's first screen back to its top, for the tabs below.
  final _tops = TabScrollTops();

  /// The screens in view painting the fade themselves ([FrameFade]).
  final _fadeClaims = _FadeClaims();

  /// The screens' own messenger below medium windows: their snack bars
  /// show on the screens' own scaffolds, which lift them above their
  /// floating buttons, as Material places them; on the frame's they lay
  /// under the button, whose taps took the snack bar's Undo (found 9 Nov
  /// 2026). From medium windows on the frame's scaffold shows them, once:
  /// a messenger shows its snack bars on each of its scaffolds not inside
  /// another, as two panes side by side are.
  final _phoneMessenger = GlobalKey<ScaffoldMessengerState>();

  /// The latest wave sent by a tap; none before one.
  NavigationWave? _wave;

  /// Around the frame, holding the focus where the frame's screens do: a
  /// Ctrl+B a focused field leaves unanswered bubbles up to it.
  final _keys = FocusNode(
    debugLabel: 'NavigationFrame',
    canRequestFocus: false,
    skipTraversal: true,
  );

  /// Whether the sidebar may open here: the app keeps the choice and the
  /// window is expanded; as the frame last built.
  bool _toggles = false;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_unfocusedKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_unfocusedKey);
    _keys.dispose();
    _tint.dispose();
    _fadeClaims.dispose();
    super.dispose();
  }

  /// Whether [event] is Ctrl+B (⌘B on Apple's systems) going down.
  static bool _isToggleKey(KeyEvent event) {
    if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.keyB) {
      return false;
    }
    final keyboard = HardwareKeyboard.instance;
    final apple = switch (defaultTargetPlatform) {
      TargetPlatform.macOS || TargetPlatform.iOS => true,
      _ => false,
    };
    return (apple ? keyboard.isMetaPressed : keyboard.isControlPressed) &&
        !keyboard.isAltPressed &&
        !keyboard.isShiftPressed;
  }

  /// Toggles the sidebar on Ctrl+B, where it may open.
  bool _toggleOn(KeyEvent event) {
    if (!_toggles || !_isToggleKey(event)) {
      return false;
    }
    widget.onSidebarChanged!(!widget.sidebarOpen);
    return true;
  }

  /// Ctrl+B while nothing below the frame has the focus (none at all, or
  /// the route around it): no key reaches [_keys] then. With a screen's
  /// field focused it bubbles up there instead, after the field had it; a
  /// dialog's focus leaves it alone.
  bool _unfocusedKey(KeyEvent event) {
    if (!mounted || _keys.hasFocus) {
      return false;
    }
    final primary = FocusManager.instance.primaryFocus;
    if (primary != null && !_keys.ancestors.contains(primary)) {
      return false;
    }
    return _toggleOn(event);
  }

  void _select(int index) {
    HapticFeedback.selectionClick();
    if (index == widget.selectedIndex &&
        (widget.showsFirstScreen?.call(index) ?? false)) {
      _tops.scrollToTop(widget.stackIndexOf?.call(index) ?? index);
      return;
    }
    if (index != widget.selectedIndex &&
        !MediaQuery.disableAnimationsOf(context)) {
      setState(
        () => _wave = (index: index, serial: (_wave?.serial ?? 0) + 1),
      );
    }
    widget.onSelected(index);
  }

  @override
  Widget build(BuildContext context) {
    final destinations = widget.destinations;
    if (context.windowSize.isAtLeastMedium) {
      // The phone's messenger goes as the window grows, and a scaffold
      // whose messenger changes would keep the snack bar it showed for
      // good: they go first. Its scaffolds are below this frame, so they
      // may be marked to build again while it builds.
      _phoneMessenger.currentState
        ?..clearSnackBars()
        ..removeCurrentSnackBar();
      final toggles = _toggles =
          widget.onSidebarChanged != null &&
          context.windowSize.isAtLeastExpanded;
      final open = toggles && widget.sidebarOpen;
      final expanded = context.windowSize.isAtLeastExpanded;
      final wideFoot = open && widget.sidebarFoot != null;
      final foot = !expanded
          ? null
          : wideFoot
          ? widget.sidebarFoot
          : widget.railFoot;
      final still = MediaQuery.disableAnimationsOf(context);
      final l10n = HalkyonUiLocalizations.of(context);
      final railIcon = _RailIcon(
        icon: widget.icon,
        appName: widget.appName,
        tooltip: toggles && !open ? l10n.openSidebar : destinations.first.label,
        opens: toggles && !open,
        onTap: toggles && !open
            ? () => widget.onSidebarChanged!(true)
            : () => _select(0),
      );
      return _framed(
        ScreenTintScope(
          notifier: _tint,
          child: TintFrame(
            tint: _tint,
            pane: expanded ? widget.sidePane : null,
            animatePane: expanded,
            paneKey: NavigationFrame.sidePaneKey,
            paneAtStart: widget.paneAtStart,
            paneWidth: widget.paneWidth,
            onPaneWidthChanged: widget.onPaneWidthChanged,
            rail: AnimatedContainer(
              width: open ? NavigationFrame.sidebarWidth : _railWidth,
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              child: ClipRect(
                child: OverflowBox(
                  alignment: AlignmentDirectional.centerStart,
                  minWidth: 0,
                  maxWidth: open ? NavigationFrame.sidebarWidth : _railWidth,
                  child: _withFoot(
                    foot,
                    open: open,
                    wide: wideFoot,
                    rail: open
                        ? _Sidebar(
                            key: NavigationFrame.sidebarKey,
                            icon: railIcon,
                            appName: widget.appName,
                            destinations: destinations,
                            selectedIndex: widget.selectedIndex,
                            onSelected: _select,
                            sections: widget.sidebarSections,
                            toggle: _SidebarToggle(
                              onClose: () => widget.onSidebarChanged!(false),
                            ),
                          )
                        : KeyedSubtree(
                            key: NavigationFrame.railKey,
                            child: _rail(context, railIcon),
                          ),
                  ),
                ),
              ),
            ),
            child: _underBanner(
              context,
              switch (widget.status) {
                final status? => Column(
                  children: [
                    Expanded(child: _tabs),
                    Padding(padding: const EdgeInsets.all(12), child: status),
                  ],
                ),
                null => _tabs,
              },
            ),
          ),
        ),
      );
    }
    _toggles = false;
    final surface = Theme.of(context).colorScheme.surface;
    final still = MediaQuery.disableAnimationsOf(context);
    return _framed(
      ScreenTintScope(
        notifier: _tint,
        // Behind the screens and in the fade above the bar, the background of
        // the screen in view, changing as the frame's colour does; on the bar,
        // the colour of the screen in view (the app's until one claims its
        // own), changing over 300 ms.
        child: ListenableBuilder(
          listenable: Listenable.merge([_tint, _fadeClaims]),
          builder: (context, _) {
            final claimed = _tint.background != null;
            final target = claimed ? _tint.color : widget.accent;
            return TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: _tint.background ?? surface),
              duration: const Duration(milliseconds: 250),
              builder: (context, background, _) =>
                  TweenAnimationBuilder<Color?>(
                    tween: ColorTween(end: target),
                    duration: still
                        ? Duration.zero
                        : const Duration(milliseconds: 300),
                    builder: (context, colour, _) => _phone(
                      context,
                      background: background ?? surface,
                      colour: colour ?? target,
                    ),
                  ),
            );
          },
        ),
      ),
    );
  }

  /// The tabs' screens, which find [_tops] above them.
  Widget get _tabs => TabScrollTopsScope(tops: _tops, child: widget.child);

  /// The closed rail: the app's [icon] atop it, the tabs, and the app's
  /// items below them, which alone scroll.
  Widget _rail(BuildContext context, Widget icon) {
    final items = widget.railItems;
    final rail = NavigationRail(
      backgroundColor: Colors.transparent,
      selectedIndex: widget.selectedIndex,
      labelType: NavigationRailLabelType.all,
      onDestinationSelected: _select,
      leading: icon,
      // The tabs scroll only in a window too short for them.
      scrollable: true,
      destinations: [
        for (final destination in widget.destinations)
          NavigationRailDestination(
            icon: destination.icon,
            selectedIcon: destination.selectedIcon,
            label: Text(destination.label),
          ),
      ],
    );
    if (items.isEmpty) {
      return rail;
    }
    final bottom = MediaQuery.paddingOf(context).bottom;
    return _FixedThenScrolling(
      fixed: MediaQuery.removePadding(
        context: context,
        removeBottom: true,
        child: rail,
      ),
      scrolling: SingleChildScrollView(
        // The last tab keeps 12 below its label.
        padding: EdgeInsets.only(top: 12, bottom: 12 + bottom),
        child: Center(child: Column(children: items)),
      ),
    );
  }

  /// [rail] with [foot] below it, where there is one: at the rail's middle,
  /// or 20 from the start in the [open] sidebar, under the tabs' icons, or
  /// as wide as the sidebar but for 12 on either side where it is [wide];
  /// above the window's own inset at the bottom.
  Widget _withFoot(
    Widget? foot, {
    required bool open,
    required bool wide,
    required Widget rail,
  }) => switch (foot) {
    null => rail,
    final foot => Column(
      children: [
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: rail,
          ),
        ),
        SafeArea(
          top: false,
          right: false,
          child: wide
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                  child: SizedBox(width: double.infinity, child: foot),
                )
              : Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: open ? 20 : 0,
                    top: 8,
                    bottom: 16,
                  ),
                  child: Align(
                    alignment: open
                        ? AlignmentDirectional.centerStart
                        : Alignment.center,
                    heightFactor: 1,
                    child: foot,
                  ),
                ),
        ),
      ],
    ),
  };

  /// [frame] under the node Ctrl+B bubbles up to from a focused screen.
  Widget _framed(Widget frame) => Focus(
    focusNode: _keys,
    onKeyEvent: (_, event) =>
        _toggleOn(event) ? KeyEventResult.handled : KeyEventResult.ignored,
    child: frame,
  );

  /// [screens] below the banner, where there is one.
  Widget _underBanner(BuildContext context, Widget screens) =>
      switch (widget.banner) {
        final banner? => Column(
          children: [
            banner,
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: screens,
              ),
            ),
          ],
        ),
        null => screens,
      };

  /// The frame below medium windows, its bar in [colour], the screens on
  /// [background].
  Widget _phone(
    BuildContext context, {
    required Color background,
    required Color colour,
  }) {
    final destinations = widget.destinations;
    final indicator = colour.withValues(alpha: 0.22);
    final barSurface = FlushNavigationBar.surfaceOf(context);
    final Widget bar = NavigationBar(
      // The flush bar paints the bar's colour beneath the wave.
      backgroundColor: Colors.transparent,
      elevation: 0,
      selectedIndex: widget.selectedIndex,
      onDestinationSelected: _select,
      indicatorColor: indicator,
      // Without Material's fill: no ripple, the indicator there at once.
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      animationDuration: Duration.zero,
      destinations: [
        for (final destination in destinations)
          NavigationDestination(
            icon: destination.icon,
            selectedIcon: destination.selectedIcon,
            label: destination.label,
          ),
      ],
    );
    return Scaffold(
      backgroundColor: background,
      // The screens run on beneath the bar's fade and the bar, fading out
      // above it; their lists end with room for both (the body's bottom
      // padding says how much, FlushNavigationBar.coverOf).
      extendBody: !widget.hidesNavigationBar,
      // The keyboard is each screen's own to make way for, its own scaffold
      // resizing as it does by default: a screen with a field floating over
      // it keeps its size and lifts the field instead (Halkyon's ADR
      // 0021, D69).
      resizeToAvoidBottomInset: false,
      body: _FrameFoot(
        claims: _fadeClaims,
        showsBar: !widget.hidesNavigationBar,
        child: _FrameFadeColour(
          background: background,
          child: ScaffoldMessenger(
            key: _phoneMessenger,
            child: _underBanner(context, _tabs),
          ),
        ),
      ),
      // Without the bar, a strip as high as the system's own bar, in the
      // screen's background, keeps every screen inside clear of it.
      bottomNavigationBar: widget.hidesNavigationBar
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.status case final status?)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: status,
                  ),
                SizedBox(height: MediaQuery.paddingOf(context).bottom),
              ],
            )
          : FlushNavigationBar(
              background: background,
              accent: colour,
              destinationCount: destinations.length,
              wave: _wave,
              status: widget.status,
              fades: !_fadeClaims.any,
              bar: _Chosen(
                // The colour as text on the bar and on its indicator (WCAG
                // AA), a person's light colours darkened in light mode, dark
                // ones lightened in dark.
                accent: readableTone(
                  colour,
                  brightness: Theme.of(context).brightness,
                  on: [barSurface, Color.alphaBlend(indicator, barSurface)],
                ),
                child: bar,
              ),
            ),
    );
  }
}

/// How wide the rail is, as Material 3 has it.
const _railWidth = 80.0;

/// The toggle at the end of the open sidebar's head, closing it.
class const _SidebarToggle({required final VoidCallback onClose})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: HalkyonUiLocalizations.of(context).closeSidebar,
    onPressed: onClose,
    icon: const Icon(LucideIcons.panelLeftClose),
  );
}

/// An item of the closed rail below its tabs (an app's favourite): its
/// [icon] in a row 36 high, named by its [label] as its tooltip; outlined
/// in a subtle grey while it is the one open ([selected]), neither filled
/// nor recoloured, as the open sidebar's rows are ([SidebarItem],
/// [OpenItemOutline]; the developer's, 17 Nov 2026). A right click or a
/// long press opens its menu ([onMenu]; the developer's, 19 Dec 2026, as
/// the open sidebar's rows have one).
class const RailItem({
  /// What it is named, its tooltip and what is read out.
  required final String label,

  /// Its icon, 20 large.
  required final Widget icon,

  /// Called when it is chosen.
  required final VoidCallback onTap,

  /// Whether it is what the screen in view shows.
  final bool selected = false,

  /// Opens its menu, on a right click or a long press; none without.
  final VoidCallback? onMenu,
  super.key,
}) extends StatelessWidget {
  /// How high each item is (the developer's, 16 Nov 2026).
  static const height = 36.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 56,
      height: height,
      child: Tooltip(
        message: label,
        child: Semantics(
          container: true,
          selected: selected,
          button: true,
          child: OpenItemOutline(
            open: selected,
            child: Material(
              type: MaterialType.transparency,
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                onLongPress: onMenu,
                onSecondaryTap: onMenu,
                child: Center(
                  child: IconTheme.merge(
                    data: IconThemeData(
                      size: 20,
                      color: scheme.onSurfaceVariant,
                    ),
                    child: icon,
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

/// [fixed] atop, as high as it needs, and [scrolling] in the room below
/// it; [fixed] alone, filling the room, where [scrolling] is null. A
/// [fixed] taller than the room gets the room, and scrolls itself.
class const _FixedThenScrolling({
  required final Widget fixed,
  required final Widget? scrolling,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (scrolling) {
    null => fixed,
    final scrolling => LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight),
            child: IntrinsicHeight(child: fixed),
          ),
          Expanded(child: scrolling),
        ],
      ),
    ),
  };
}

/// The rail opened: the app's [icon] and name, each destination its label
/// beside its icon in a row as wide as the sidebar, the icons where the
/// rail's stand (centred 40 from the start), then [sections], scrolling
/// together where they don't fit, and [toggle] at the end of its head. The
/// labels come
/// one after another as it opens, at once without animations.
class const _Sidebar({
  required final Widget icon,
  required final String appName,
  required final List<FrameDestination> destinations,
  required final int selectedIndex,
  required final ValueChanged<int> onSelected,
  required final Widget? sections,
  required final Widget toggle,
  super.key,
}) extends StatefulWidget {
  @override
  State<_Sidebar> createState() => _SidebarState();
}

class _SidebarState()
    extends State<_Sidebar>
    with SingleTickerProviderStateMixin {
  /// The labels, one after another ([Stagger]): the app's name, then each
  /// destination's.
  late final _labels = AnimationController(
    vsync: this,
    duration: Stagger.total(widget.destinations.length),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_labels.isDismissed) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _labels.value = 1;
      } else {
        _labels.forward();
      }
    }
  }

  @override
  void dispose() {
    _labels.dispose();
    super.dispose();
  }

  /// The label in row [index] coming in after those above it.
  Animation<double> _labelIn(int index) =>
      Stagger.row(_labels, index, total: _labels.duration!);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final destinations = widget.destinations;
    return SafeArea(
      right: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Row(
            children: [
              const SizedBox(width: 20),
              widget.icon,
              const SizedBox(width: 12),
              Expanded(
                child: StaggeredRowTransition(
                  animation: _labelIn(0),
                  child: CutText(
                    widget.appName,
                    style: theme.textTheme.titleMedium,
                    maxLines: 1,
                  ),
                ),
              ),
              widget.toggle,
              const SizedBox(width: 8),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _FixedThenScrolling(
              fixed: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, destination) in destinations.indexed)
                      _SidebarRow(
                        destination: destination,
                        selected: i == widget.selectedIndex,
                        label: _labelIn(i + 1),
                        onTap: () => widget.onSelected(i),
                        scheme: scheme,
                      ),
                  ],
                ),
              ),
              scrolling: switch (widget.sections) {
                final sections? => ListView(
                  padding: const EdgeInsets.only(bottom: 8),
                  children: [sections],
                ),
                null => null,
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// A destination of the open sidebar, its indicator as wide as the row
/// when [selected], as Material 3's expanded rail has it.
class const _SidebarRow({
  required final FrameDestination destination,
  required final bool selected,
  required final Animation<double> label,
  required final VoidCallback onTap,
  required final ColorScheme scheme,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(
      color: selected ? scheme.onSecondaryContainer : scheme.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? scheme.secondaryContainer : Colors.transparent,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 56,
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  IconTheme.merge(
                    data: IconThemeData(
                      color: selected
                          ? scheme.onSecondaryContainer
                          : scheme.onSurfaceVariant,
                      size: 24,
                    ),
                    child: selected
                        ? destination.selectedIcon ?? destination.icon
                        : destination.icon,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StaggeredRowTransition(
                      animation: label,
                      child: CutText(
                        destination.label,
                        style: style,
                        maxLines: 1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The bar's destination chosen in [accent], its icon and its label, the
/// others as the theme has them.
class const _Chosen({required final Color accent, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = NavigationBarTheme.of(context);
    return NavigationBarTheme(
      data: theme.copyWith(
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? IconThemeData(color: accent, size: 24)
              : theme.iconTheme?.resolve(states),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? (theme.labelTextStyle?.resolve(states) ??
                        Theme.of(context).textTheme.labelMedium)
                    ?.copyWith(color: accent)
              : theme.labelTextStyle?.resolve(states),
        ),
      ),
      child: child,
    );
  }
}

/// The app's icon atop the rail, leading to the first tab as a website's
/// logo does, or opening the sidebar where it [opens] ([onTap], named by
/// [tooltip]). In a rounded tile, so that an icon
/// with a background of its own reads on light and dark rails alike.
class const _RailIcon({
  required final ImageProvider icon,
  required final String appName,
  required final String tooltip,
  required final bool opens,
  required final VoidCallback onTap,
}) extends StatefulWidget {
  @override
  State<_RailIcon> createState() => _RailIconState();
}

/// Where the icon opens the sidebar, a mouse over it shows the toggle's
/// icon in its place (as Mistral's).
class _RailIconState() extends State<_RailIcon> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(9),
            child: SizedBox.square(
              dimension: 40,
              child: widget.opens && _hovered
                  ? Icon(
                      LucideIcons.panelLeftOpen,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: Image(
                        image: iconImage(widget.icon, 40),
                        width: 40,
                        height: 40,
                        semanticLabel: widget.appName,
                      ),
                    ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The fade above the frame's bar painted by the screen itself, beneath its
/// floating button, so that the button stands over the fade, 16 above the
/// bar, as Material places it above a bar (the developer's review, 9 Nov
/// 2026): the frame paints the fade over its screens, their buttons too, so
/// a button had to keep above it, 48 above the bar. A screen's Scaffold takes
/// it as its `bottomNavigationBar`, with `extendBody` and its button placed
/// by [buttonLocation]: as high as the foot the frame covers (the fade, the
/// bar and what stands above it, the system's bar), so the content keeps its
/// room, the fade at its top; nothing from medium windows on, or where the
/// bar steps aside. While its screen is in view (its tab showing, no page
/// over it; a menu or dialog leaves it in view) the frame paints no fade of
/// its own.
class const FrameFade({super.key}) extends StatefulWidget {
  /// Where a screen with a [FrameFade] places its floating button: [base],
  /// lowered over the fade to 16 above the bar where the frame's bar shows.
  static FloatingActionButtonLocation buttonLocation(
    BuildContext context, [
    FloatingActionButtonLocation base = FloatingActionButtonLocation.endFloat,
  ]) {
    final foot = context.dependOnInheritedWidgetOfExactType<_FrameFoot>();
    return foot != null && foot.showsBar
        ? _OverTheFade(base, foot.claims)
        : base;
  }

  @override
  State<FrameFade> createState() => _FrameFadeState();
}

/// [base] lowered by the fade's height, and kept where it stands while the
/// keyboard is up (the developer's review, 10 Nov 2026): the Scaffold lifts
/// a floating button above the keyboard, where it stood in the way of
/// what is typed, as a search's results; lowered by as much as the keyboard
/// rises above the foot ([_FadeClaims.footHeight]), it stays behind it.
final class const _OverTheFade(
  final FloatingActionButtonLocation base,
  final _FadeClaims foot,
) extends FloatingActionButtonLocation {
  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final raised = math.max(
      0,
      scaffoldGeometry.minInsets.bottom - foot.footHeight,
    );
    return base
        .getOffset(scaffoldGeometry)
        .translate(0, FlushNavigationBar.fadeHeight + raised);
  }

  // Equal for the same base, so that a screen built again doesn't move its
  // button as if to another place.
  @override
  bool operator ==(Object other) =>
      other is _OverTheFade && other.base == base && other.foot == foot;

  @override
  int get hashCode => Object.hash(_OverTheFade, base, foot);
}

class _FrameFadeState() extends State<FrameFade> {
  _FrameFoot? _foot;

  /// The foot's height as last seen without the keyboard, kept while it is
  /// up: beneath it the Scaffold gives this slot no padding, and the
  /// screen's button and content would move, behind a keyboard covering
  /// the foot anyway.
  double? _height;
  Animation<double>? _covering;
  bool _visible = true;

  /// The claims this told last that it paints the fade, if it does.
  _FadeClaims? _claimed;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final foot = context.dependOnInheritedWidgetOfExactType<_FrameFoot>();
    _foot = foot != null && foot.showsBar ? foot : null;
    // A page pushed over the route drives its secondary animation; a menu
    // or a dialog doesn't, leaving the screen in view.
    final covering = ModalRoute.of(context)?.secondaryAnimation;
    if (covering != _covering) {
      _covering?.removeStatusListener(_coveringChanged);
      _covering = covering?..addStatusListener(_coveringChanged);
    }
    _visible = TabVisibility.of(context);
    _claim();
  }

  void _coveringChanged(AnimationStatus _) => _claim();

  /// Tells the frame whether this paints the fade, after the frame, as the
  /// frame is built above it.
  void _claim() {
    final claims = _foot?.claims;
    final inView = _visible && !(_covering?.isCompleted ?? false);
    final before = _claimed;
    _claimed = inView ? claims : null;
    if (before == _claimed) {
      return;
    }
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        before?.set(this, claims: false);
        if (mounted && claims != null && _claimed == claims) {
          claims.set(this, claims: true);
        }
      })
      ..ensureVisualUpdate();
  }

  @override
  void dispose() {
    _covering?.removeStatusListener(_coveringChanged);
    if (_claimed case final claims?) {
      SchedulerBinding.instance
        ..addPostFrameCallback((_) => claims.set(this, claims: false))
        ..ensureVisualUpdate();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_foot == null) {
      return const SizedBox.shrink();
    }
    final background = context
        .dependOnInheritedWidgetOfExactType<_FrameFadeColour>()!
        .background;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final height = keyboard
        ? _height ?? MediaQuery.paddingOf(context).bottom
        : _height = MediaQuery.paddingOf(context).bottom;
    _foot!.claims.footHeight = height;
    return SizedBox(
      height: height,
      child: Align(
        alignment: Alignment.topCenter,
        child: FlushNavigationBar.fadeInto(background),
      ),
    );
  }
}

/// The screens in view that paint the fade above the bar themselves
/// ([FrameFade]); the frame paints its own while none does.
class _FadeClaims() extends ChangeNotifier {
  final _claims = <Object>{};

  /// The height of the foot a [FrameFade] keeps beneath its screen, as last
  /// built: what its button stands above.
  double footHeight = 0;
  bool _disposed = false;

  /// Whether a screen in view paints the fade.
  bool get any => _claims.isNotEmpty;

  /// Records whether [claimant] paints the fade; nothing once the frame has
  /// gone, as screens going with it tell it after.
  void set(Object claimant, {required bool claims}) {
    if (_disposed) {
      return;
    }
    if (claims ? _claims.add(claimant) : _claims.remove(claimant)) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// What a [FrameFade] below needs of the frame's bar: who paints the fade,
/// and whether the bar shows.
class const _FrameFoot({
  required final _FadeClaims claims,
  required final bool showsBar,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_FrameFoot oldWidget) =>
      claims != oldWidget.claims || showsBar != oldWidget.showsBar;
}

/// The background the fade ends in, apart from [_FrameFoot] as it changes
/// with every frame of a change of colour, which only the fade follows.
class const _FrameFadeColour({
  required final Color background,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_FrameFadeColour oldWidget) =>
      background != oldWidget.background;
}
