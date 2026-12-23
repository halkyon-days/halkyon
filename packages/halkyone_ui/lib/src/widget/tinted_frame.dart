import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:halkyone_ui/src/layout/window_size.dart';
import 'package:halkyone_ui/src/theme/page_motion.dart';
import 'package:halkyone_ui/src/widget/navigation_frame.dart';
import 'package:halkyone_ui/src/widget/pane_reveal.dart';
import 'package:halkyone_ui/src/widget/screen_tint.dart';
import 'package:halkyone_ui/src/widget/top_gradient.dart';
import 'package:material_ui/material_ui.dart';

/// The frame around a screen from medium windows on, as Vaia lays it out:
/// the window takes [tint]'s colour, fading out down
/// the way ([TopGradient.frame]); [rail], if any, sits on it; and the screen
/// is a rounded panel inset beside it. A colour change fades in.
///
/// A [pane] stands at the window's end in a panel of its own. Where the app
/// keeps its width ([onPaneWidthChanged]), the gap between the screen and
/// the pane is its border, dragged to make it wider or narrower (the
/// developer's, 17 Nov 2026): between [paneMinWidth] and [paneMaxWidth],
/// never leaving the screen narrower than [bodyMinWidth], a resize cursor
/// under the mouse, a double click putting it back to [paneDefaultWidth].
/// The width is told once the drag ends, for the app to keep. Opened and
/// closed, the pane comes in and goes over a quarter second, the screen
/// narrowing and widening beside it ([PaneReveal], the developer's, 17 Nov
/// 2026).
///
/// The pane gives way before the screen does (the developer's review, 17 Nov
/// 2026, after a studyset overflowed beside it): as the window narrows, it
/// shows only what the screen's [bodyMinWidth] leaves, never less than
/// [paneMinWidth], its width kept as the app keeps it, so that it is back
/// once the window widens; where not even that fits, it is gone, as below
/// expanded windows, and [paneHasRoom] says so for what stands in its
/// place. Neither moves: only opening and closing it does.
class const TintFrame({
  /// The colour of the screen in view.
  required final ScreenTint tint,

  /// The screen.
  required final Widget child,

  /// The navigation rail, for the tabs; none for a screen over them.
  final Widget? rail,

  /// A pane at the window's end, [paneWidth] wide, in a panel of its own
  /// keyed [paneKey]; none where null.
  final Widget? pane,
  final Key? paneKey,
  final double paneWidth = paneDefaultWidth,

  /// Called with the pane's width once its border was dragged or double
  /// clicked; the border stays put where null.
  final ValueChanged<double>? onPaneWidthChanged,

  /// Whether the pane coming or going is animated: not where the window's
  /// size took it away or brought it back.
  final bool animatePane = true,

  /// Whether the pane stands at the window's start, after the rail and
  /// before the screen, rather than at its end (Halkyon's assistant, the
  /// developer's, 27 Nov 2026, as Vaia's opens).
  final bool paneAtStart = false,

  /// How far the screen's page has come, for a screen over the tabs that
  /// took its page's motion over ([FramedScreen]): the tint fades in where
  /// it is, and the panels alone rise from below, a sheet laid on top (the
  /// developer's, 19 Dec 2026). None for the tabs, whose pages move in
  /// the panel.
  final Animation<double>? come,

  super.key,
}) extends StatefulWidget {
  /// How wide a pane is unless dragged (the developer's, 16 Nov 2026).
  static const paneDefaultWidth = 400.0;

  /// How narrow and how wide a pane may be dragged (17 Nov 2026).
  static const paneMinWidth = 320.0;
  static const paneMaxWidth = 640.0;

  /// How narrow dragging a pane may leave the screen beside it.
  static const bodyMinWidth = 480.0;

  /// The key of the pane's border, where it is dragged.
  static const paneHandleKey = Key('tintFramePaneHandle');

  /// The key of the screen's panel.
  static const bodyKey = Key('tintFrameBody');

  /// Whether the frame around [context] has room for a pane beside the
  /// screen, [paneMinWidth] at least: an app's button opening the pane
  /// steps aside where it hasn't, as below expanded windows (Halkyon's
  /// assistant's). Told after the frame it changed in; true outside a
  /// frame.
  static bool paneHasRoom(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_PaneRoom>()
          ?.notifier
          ?.value ??
      true;

  @override
  State<TintFrame> createState() => _TintFrameState();
}

/// Whether a [TintFrame]'s pane has room, for [TintFrame.paneHasRoom].
class const _PaneRoom({
  required ValueNotifier<bool> super.notifier,
  required super.child,
}) extends InheritedNotifier<ValueNotifier<bool>>;

class _TintFrameState() extends State<TintFrame> {
  /// The pane's width while its border is dragged; null otherwise.
  double? _dragged;

  /// Where the drag started: the pane's width and the pointer's place.
  ({double width, double x})? _start;

  /// Whether the pane had room as last laid out; null before.
  bool? _fits;

  /// [_fits], told to those asking [TintFrame.paneHasRoom].
  final _room = ValueNotifier(true);

  @override
  void dispose() {
    _room.dispose();
    super.dispose();
  }

  /// Tells [_fits] after the frame: it is known as the frame is laid out,
  /// too late to build anew what depends on it in that frame.
  void _tellRoom() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) {
      _room.value = _fits ?? true;
    }
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rail = widget.rail;
    final resizable = widget.onPaneWidthChanged != null;
    final rightInset = MediaQuery.paddingOf(context).right;
    final come = widget.come;
    // The tint, on the panel's colour; where the page's motion was taken
    // over, fading in where it is.
    final tint = ListenableBuilder(
      listenable: widget.tint,
      builder: (context, _) => TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: widget.tint.color),
        duration: const Duration(milliseconds: 250),
        builder: (context, color, _) => DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surface,
            gradient: TopGradient.frame(scheme, color ?? widget.tint.color),
          ),
        ),
      ),
    );
    return _PaneRoom(
      notifier: _room,
      child: Scaffold(
        backgroundColor: come == null ? scheme.surface : Colors.transparent,
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (come == null)
              tint
            else
              FadeTransition(opacity: come, child: tint),
            _Sheet(
              come: come,
              child: Row(
                children: [
                  // Tab goes through the rail, the screen and the pane one after
                  // the other.
                  if (rail != null) FocusTraversalGroup(child: rail),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final atStart = widget.paneAtStart;
                        final body = _Panel(
                          alone: rail == null && !atStart,
                          removeLeft: rail == null,
                          panelKey: TintFrame.bodyKey,
                          // Beside the rail, the tabs' pages are cards of
                          // their own (StackedPageTransitionsBuilder).
                          pages: rail != null,
                          child: FocusTraversalGroup(child: widget.child),
                        );
                        // What the pane may take: the room beside the screen's
                        // narrowest, its gaps and the window's inset left out.
                        final bodyStart = rail == null
                            ? MediaQuery.paddingOf(context).left + _Panel._gap
                            : 0.0;
                        final room =
                            constraints.maxWidth -
                            bodyStart -
                            TintFrame.bodyMinWidth -
                            2 * _Panel._gap -
                            rightInset;
                        double fit(double width) => width
                            .clamp(
                              TintFrame.paneMinWidth,
                              math.max(
                                TintFrame.paneMinWidth,
                                math.min(TintFrame.paneMaxWidth, room),
                              ),
                            )
                            .toDouble();
                        // Too little room for the pane's narrowest beside the
                        // screen's: gone, as the window's size took it away.
                        final fits = room >= TintFrame.paneMinWidth;
                        final resized = fits != _fits;
                        if (resized) {
                          _fits = fits;
                          _tellRoom();
                        }
                        final pane = fits ? widget.pane : null;
                        // What the room leaves, the width kept as it is.
                        final width = resizable
                            ? fit(_dragged ?? widget.paneWidth)
                            : math.min(widget.paneWidth, room);
                        final handle = resizable
                            ? _PaneHandle(
                                dragging: _start != null,
                                onStart: (x) => setState(() {
                                  _start = (width: width, x: x);
                                }),
                                onMove: (x) => setState(() {
                                  // At the start, dragged outwards is rightwards.
                                  final moved = x - _start!.x;
                                  _dragged = fit(
                                    _start!.width + (atStart ? moved : -moved),
                                  );
                                }),
                                onEnd: () {
                                  final dragged = _dragged;
                                  setState(() {
                                    _start = null;
                                    _dragged = null;
                                  });
                                  if (dragged != null) {
                                    widget.onPaneWidthChanged!(dragged);
                                  }
                                },
                                onReset: () => widget.onPaneWidthChanged!(
                                  TintFrame.paneDefaultWidth,
                                ),
                              )
                            : const SizedBox(width: _Panel._gap);
                        final panel = pane == null
                            ? null
                            : SizedBox(
                                width: width,
                                child: _Panel(
                                  alone: false,
                                  removeLeft: rail == null && atStart,
                                  panelKey: widget.paneKey,
                                  child: FocusTraversalGroup(child: pane),
                                ),
                              );
                        // Coming in and going, the pane brings its border
                        // along; dragged, or come and gone with the window's
                        // size, it follows at once.
                        final revealed = PaneReveal(
                          width: _Panel._gap + width,
                          animate:
                              widget.animatePane && _start == null && !resized,
                          atStart: atStart,
                          child: panel == null
                              ? null
                              : Row(
                                  children: atStart
                                      ? [panel, handle]
                                      : [handle, panel],
                                ),
                        );
                        if (atStart) {
                          return Row(
                            children: [
                              // The window's gap before the pane or the screen,
                              // where no rail stands there.
                              SizedBox(width: bodyStart),
                              revealed,
                              Expanded(child: body),
                              SizedBox(width: _Panel._gap + rightInset),
                            ],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: body),
                            revealed,
                            // The gap at the window's end, the screen's or the
                            // pane's.
                            SizedBox(width: _Panel._gap + rightInset),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The screens' panels of a frame whose page's motion it took over
/// ([TintFrame.come]): rising from a quarter of their height below as the
/// page comes, decelerating, and going down again as it goes; as they are
/// without.
class const _Sheet({
  required final Animation<double>? come,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final come = this.come;
    if (come == null) {
      return child;
    }
    return AnimatedBuilder(
      animation: come,
      child: child,
      builder: (context, child) => FractionalTranslation(
        translation: Offset(0, pageRisesFrom * (1 - come.value)),
        child: FadeTransition(
          opacity: AlwaysStoppedAnimation(pageOpacity(come.value)),
          child: child,
        ),
      ),
    );
  }
}

/// The border between the screen and the pane: the gap between them, a
/// resize cursor over it, a grip showing under the pointer and while
/// dragged; [onReset] on a double click.
class const _PaneHandle({
  required final bool dragging,
  required final ValueChanged<double> onStart,
  required final ValueChanged<double> onMove,
  required final VoidCallback onEnd,
  required final VoidCallback onReset,
}) extends StatefulWidget {
  @override
  State<_PaneHandle> createState() => _PaneHandleState();
}

class _PaneHandleState() extends State<_PaneHandle> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = _hovered || widget.dragging;
    return MouseRegion(
      key: TintFrame.paneHandleKey,
      cursor: SystemMouseCursors.resizeColumn,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // From where it was pressed, so the border never trails the
        // pointer by the distance a drag needs to be told from a tap.
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragStart: (details) =>
            widget.onStart(details.globalPosition.dx),
        onHorizontalDragUpdate: (details) =>
            widget.onMove(details.globalPosition.dx),
        onHorizontalDragEnd: (_) => widget.onEnd(),
        onHorizontalDragCancel: widget.onEnd,
        onDoubleTap: widget.onReset,
        child: SizedBox(
          width: _Panel._gap,
          child: Center(
            child: AnimatedOpacity(
              opacity: active ? 1 : 0,
              duration: const Duration(milliseconds: 120),
              child: Container(
                width: 4,
                height: 40,
                decoration: BoxDecoration(
                  color: scheme.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A screen over the tabs (a session, an editor, settings), framed from
/// medium windows on as the tabs' screens are, without the rail; as it is
/// below that. From expanded windows on it may hold a [pane] at its end, as
/// the tabs' frame does ([TintFrame.pane]), its border dragged where the
/// app keeps its width ([onPaneWidthChanged]).
class const FramedScreen({
  required final Widget child,

  /// A pane at the window's end from expanded windows on; none where null.
  final Widget? pane,

  /// The pane's panel's key: the tabs' frame's own
  /// ([NavigationFrame.sidePaneKey]) unless given, so a pane moving between
  /// them keeps its state (Halkyon's assistant beside a study session).
  final Key? paneKey,
  final double paneWidth = TintFrame.paneDefaultWidth,
  final ValueChanged<double>? onPaneWidthChanged,

  /// Whether [pane] stands at the window's start ([TintFrame.paneAtStart]).
  final bool paneAtStart = false,
  super.key,
}) extends StatefulWidget {
  @override
  State<FramedScreen> createState() => _FramedScreenState();
}

class _FramedScreenState() extends State<FramedScreen> {
  final _tint = ScreenTint();

  /// The page's motion taken over, given back as the frame goes.
  PageMotionClaim? _claim;

  /// Keeps the screen, and what it holds, as the frame comes and goes with
  /// the window's size: without, the screen would be built anew at a
  /// different depth (a session started over).
  final _screen = GlobalKey();

  @override
  void dispose() {
    _claim?.claimed = false;
    _tint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = KeyedSubtree(key: _screen, child: widget.child);
    final framed = context.windowSize.isAtLeastMedium;
    // Framed, the frame's tint stays where it is as the page comes and
    // goes, and its panel alone moves (StackedPageTransitionsBuilder).
    final motion = PageMotion.maybeOf(context);
    _claim?.claimed = false;
    _claim = framed ? motion?.claim : null;
    _claim?.claimed = true;
    return framed
        ? ScreenTintScope(
            notifier: _tint,
            child: TintFrame(
              tint: _tint,
              pane: context.windowSize.isAtLeastExpanded ? widget.pane : null,
              animatePane: context.windowSize.isAtLeastExpanded,
              paneKey: widget.paneKey ?? NavigationFrame.sidePaneKey,
              paneAtStart: widget.paneAtStart,
              paneWidth: widget.paneWidth,
              onPaneWidthChanged: widget.onPaneWidthChanged,
              come: _claim == null ? null : motion?.come,
              child: screen,
            ),
          )
        : screen;
  }
}

/// The screen: a rounded panel inset on the frame, beside the rail or
/// [alone], with a faint edge; the gap after it is the frame's, as the
/// pane comes and goes beside it. The window's own insets (a
/// tablet's status bar) are outside it, so the screen inside has none.
class const _Panel({
  required final Widget child,
  required final bool alone,

  /// Whether the window's inset at the left is outside it: beside no rail.
  final bool? removeLeft,

  /// The panel's own key, its border included.
  final Key? panelKey,

  /// Whether it holds pages that are cards of their own, the tabs': it
  /// paints neither its colour nor its edge then, so that the frame's tint
  /// shows beside a page peeking out beneath another ([PanePages]).
  final bool pages = false,
}) extends StatelessWidget {
  /// The margin around it.
  static const _gap = 12.0;

  /// How round its corners are.
  static const _radius = 16.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final insets = MediaQuery.paddingOf(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(_radius),
      side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        alone ? insets.left + _gap : 0,
        insets.top + _gap,
        0,
        insets.bottom + _gap,
      ),
      child: Container(
        key: panelKey,
        clipBehavior: pages ? Clip.none : Clip.antiAlias,
        decoration: pages
            ? null
            : ShapeDecoration(color: scheme.surface, shape: shape),
        foregroundDecoration: pages ? null : ShapeDecoration(shape: shape),
        child: MediaQuery.removePadding(
          context: context,
          removeLeft: removeLeft ?? alone,
          removeTop: true,
          removeRight: true,
          removeBottom: true,
          child: pages ? PanePages(child: child) : child,
        ),
      ),
    );
  }
}
